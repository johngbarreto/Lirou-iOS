import ComposableArchitecture
import Foundation

@Reducer
struct SetupFeature {
  @ObservableState
  struct State: Equatable {
    var mode: Mode
    var incomeText: String
    var incomeCents: Int64?
    var needsPercent: Int
    var wantsPercent: Int
    var savingsPercent: Int
    var currencyCode: String
    var errorMessage: String?
    var isSaving = false

    enum Mode: Equatable {
      case create(monthStart: Date)
      case reapply(id: UUID)
    }

    var title: String {
      switch mode {
      case .create:
        "Set up this month"
      case .reapply:
        "Edit this month"
      }
    }

    var explanation: String {
      switch mode {
      case .create:
        "This creates Essentials, Extras, and Savings for the month."
      case .reapply:
        "Expenses already logged stay. This only changes how much is set aside."
      }
    }

    var split: BudgetAllocation.Split {
      .init(
        needsPercent: needsPercent,
        wantsPercent: wantsPercent,
        savingsPercent: savingsPercent
      )
    }

    var previewAmounts: BudgetAllocation.Amounts? {
      guard let incomeCents, split.isValid else { return nil }
      return try? BudgetAllocation.allocate(incomeCents: incomeCents, split: split)
    }

    var canSave: Bool {
      previewAmounts != nil && !isSaving
    }

    init(monthStart: Date, currencyCode: String) {
      mode = .create(monthStart: monthStart)
      incomeText = ""
      needsPercent = BudgetAllocation.defaultSplit.needsPercent
      wantsPercent = BudgetAllocation.defaultSplit.wantsPercent
      savingsPercent = BudgetAllocation.defaultSplit.savingsPercent
      self.currencyCode = currencyCode
    }

    init(budget: MonthlyBudgetSummary, locale: Locale) {
      mode = .reapply(id: budget.id)
      incomeText = MoneyFormat.editString(cents: budget.incomeCents, locale: locale)
      incomeCents = budget.incomeCents
      needsPercent = budget.needsPercent
      wantsPercent = budget.wantsPercent
      savingsPercent = budget.savingsPercent
      currencyCode = budget.currencyCode
    }
  }

  enum Action: Equatable {
    case incomeTextChanged(String)
    case needsPercentChanged(Int)
    case wantsPercentChanged(Int)
    case savingsPercentChanged(Int)
    case saveTapped
    case cancelTapped
    case saveFailed(String)
    case delegate(Delegate)

    enum Delegate: Equatable {
      case saved
      case cancelled
    }
  }

  @Dependency(\.locale) var locale
  @Dependency(\.persistenceClient) var persistenceClient

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case let .incomeTextChanged(text):
        state.incomeText = text
        state.incomeCents = MoneyFormat.cents(from: text, locale: locale)
        state.errorMessage = nil
        return .none

      case let .needsPercentChanged(percent):
        state.needsPercent = Self.clampedPercent(percent)
        state.errorMessage = nil
        return .none

      case let .wantsPercentChanged(percent):
        state.wantsPercent = Self.clampedPercent(percent)
        state.errorMessage = nil
        return .none

      case let .savingsPercentChanged(percent):
        state.savingsPercent = Self.clampedPercent(percent)
        state.errorMessage = nil
        return .none

      case .saveTapped:
        let incomeCents = MoneyFormat.cents(from: state.incomeText, locale: locale)
        state.incomeCents = incomeCents
        guard let incomeCents else {
          state.errorMessage = "Enter an income greater than zero."
          return .none
        }
        guard state.split.isValid else {
          state.errorMessage = "These add up to \(state.split.total). They need to add up to 100."
          return .none
        }
        state.errorMessage = nil
        state.isSaving = true
        return Self.save(state: state, incomeCents: incomeCents, persistenceClient: persistenceClient)

      case .cancelTapped:
        return .send(.delegate(.cancelled))

      case let .saveFailed(message):
        state.isSaving = false
        state.errorMessage = message
        return .none

      case .delegate:
        return .none
      }
    }
  }

  private static func clampedPercent(_ percent: Int) -> Int {
    min(max(percent, 0), 100)
  }

  private static func save(
    state: State,
    incomeCents: Int64,
    persistenceClient: PersistenceClient
  ) -> Effect<Action> {
    switch state.mode {
    case let .create(monthStart):
      let request = CreateMonthlyBudgetRequest(
        monthStart: monthStart,
        incomeCents: incomeCents,
        needsPercent: state.needsPercent,
        wantsPercent: state.wantsPercent,
        savingsPercent: state.savingsPercent,
        currencyCode: state.currencyCode
      )
      return .run { [persistenceClient] send in
        do {
          _ = try await persistenceClient.createMonthlyBudget(request)
          await send(.delegate(.saved))
        } catch {
          await send(.saveFailed(error.localizedDescription))
        }
      }

    case let .reapply(id):
      let request = UpdateMonthlyBudgetRequest(
        id: id,
        incomeCents: incomeCents,
        needsPercent: state.needsPercent,
        wantsPercent: state.wantsPercent,
        savingsPercent: state.savingsPercent
      )
      return .run { [persistenceClient] send in
        do {
          _ = try await persistenceClient.updateMonthlyBudget(request)
          await send(.delegate(.saved))
        } catch {
          await send(.saveFailed(error.localizedDescription))
        }
      }
    }
  }
}

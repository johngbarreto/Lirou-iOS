import ComposableArchitecture
import Foundation

@Reducer
struct HomeFeature {
  @ObservableState
  struct State: Equatable {
    var phase: Phase = .loading
    var expenses: [ExpenseSummary] = []
    var expensesError: String?
    var chartCategoryIDs: Set<UUID> = []
    @Presents var budgetDetail: BudgetDetailFeature.State?
    @Presents var addExpense: AddExpenseFeature.State?
    @Presents var setup: SetupFeature.State?

    enum Phase: Equatable {
      case loading
      case empty
      case loaded(MonthlyBudgetSummary)
      case failed(String)
    }
  }

  enum Action: Equatable {
    case onAppear
    case setupButtonTapped
    case budgetLoaded(MonthlyBudgetSummary?)
    case budgetFailed(String)
    case expensesLoaded([ExpenseSummary])
    case expensesFailed(String)
    case chartToggled(UUID)
    case addExpenseButtonTapped(UUID?)
    case budgetTapped(BudgetCategorySummary)
    case budgetDetail(PresentationAction<BudgetDetailFeature.Action>)
    case addExpense(PresentationAction<AddExpenseFeature.Action>)
    case setup(PresentationAction<SetupFeature.Action>)
  }

  @Dependency(\.date) var date
  @Dependency(\.locale) var locale
  @Dependency(\.persistenceClient) var persistenceClient

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        return fetchMonth(now: date.now)

      case .setupButtonTapped:
        state.setup = SetupFeature.State(
          monthStart: date.now,
          currencyCode: BudgetAllocation.defaultCurrencyCode(locale: locale)
        )
        return .none

      case let .budgetLoaded(budget):
        guard let budget else {
          state.phase = .empty
          state.expenses = []
          state.expensesError = nil
          state.budgetDetail = nil
          state.addExpense = nil
          return .none
        }
        let sorted = Self.sortedCategories(budget)
        state.phase = .loaded(sorted)
        state.expensesError = nil
        syncDetail(&state, budget: sorted)
        return fetchExpenses(for: sorted)

      case let .budgetFailed(message):
        state.phase = .failed(message)
        state.expenses = []
        return .none

      case let .expensesLoaded(expenses):
        state.expenses = expenses
        state.expensesError = nil
        state.budgetDetail?.expensesError = nil
        if let categoryID = state.budgetDetail?.category.id {
          state.budgetDetail?.expenses = expenses.filter { $0.categoryID == categoryID }
        }
        return .none

      case let .expensesFailed(message):
        state.expensesError = message
        state.budgetDetail?.expensesError = message
        return .none

      case let .chartToggled(categoryID):
        if state.chartCategoryIDs.contains(categoryID) {
          state.chartCategoryIDs.remove(categoryID)
        } else {
          state.chartCategoryIDs.insert(categoryID)
        }
        return .none

      case let .addExpenseButtonTapped(categoryID):
        guard case let .loaded(budget) = state.phase else { return .none }
        let title = categoryID.flatMap { id in
          budget.categories.first { $0.id == id }.map {
            BudgetAllocation.presentation(for: $0.name).actionTitle
          }
        } ?? "Add expense"
        state.addExpense = AddExpenseFeature.State(
          budget: budget,
          now: date.now,
          categoryID: categoryID,
          title: title
        )
        return .none

      case let .budgetTapped(category):
        guard case let .loaded(budget) = state.phase,
          budget.categories.contains(where: { $0.id == category.id })
        else { return .none }
        state.budgetDetail = BudgetDetailFeature.State(
          budget: budget,
          category: category,
          expenses: state.expenses.filter { $0.categoryID == category.id }
        )
        return .none

      case .budgetDetail(.presented(.delegate(.expensesChanged))):
        return fetchMonth(now: date.now)

      case .budgetDetail:
        return .none

      case .addExpense(.presented(.delegate(.saved))):
        state.addExpense = nil
        return fetchMonth(now: date.now)

      case .addExpense(.presented(.delegate(.cancelled))):
        state.addExpense = nil
        return .none

      case .addExpense:
        return .none

      case .setup(.presented(.delegate(.saved))):
        state.setup = nil
        return fetchMonth(now: date.now)

      case .setup(.presented(.delegate(.cancelled))):
        state.setup = nil
        return .none

      case .setup:
        return .none
      }
    }
    .ifLet(\.$budgetDetail, action: \.budgetDetail) {
      BudgetDetailFeature()
    }
    .ifLet(\.$addExpense, action: \.addExpense) {
      AddExpenseFeature()
    }
    .ifLet(\.$setup, action: \.setup) {
      SetupFeature()
    }
  }

  private func syncDetail(_ state: inout State, budget: MonthlyBudgetSummary) {
    guard let categoryID = state.budgetDetail?.category.id else { return }
    guard let category = budget.categories.first(where: { $0.id == categoryID }) else {
      state.budgetDetail = nil
      return
    }
    state.budgetDetail?.budget = budget
    state.budgetDetail?.category = category
  }

  private func fetchMonth(now: Date) -> Effect<Action> {
    .run { [persistenceClient] send in
      do {
        let budget = try await persistenceClient.fetchBudgetForMonth(now)
        await send(.budgetLoaded(budget))
      } catch {
        await send(.budgetFailed(error.localizedDescription))
      }
    }
  }

  private func fetchExpenses(for budget: MonthlyBudgetSummary) -> Effect<Action> {
    .run { [persistenceClient] send in
      do {
        var rows: [ExpenseSummary] = []
        for category in budget.categories {
          let expenses = try await persistenceClient.fetchExpenses(category.id)
          rows.append(contentsOf: expenses)
        }
        rows.sort { lhs, rhs in
          if lhs.date != rhs.date { return lhs.date > rhs.date }
          return lhs.createdAt > rhs.createdAt
        }
        await send(.expensesLoaded(rows))
      } catch {
        await send(.expensesFailed(error.localizedDescription))
      }
    }
  }

  private static func sortedCategories(_ budget: MonthlyBudgetSummary) -> MonthlyBudgetSummary {
    MonthlyBudgetSummary(
      id: budget.id,
      monthStart: budget.monthStart,
      incomeCents: budget.incomeCents,
      needsPercent: budget.needsPercent,
      wantsPercent: budget.wantsPercent,
      savingsPercent: budget.savingsPercent,
      currencyCode: budget.currencyCode,
      categories: budget.categories.sorted { $0.sortOrder < $1.sortOrder }
    )
  }
}

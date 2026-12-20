import ComposableArchitecture
import Foundation

@Reducer
struct SettingsFeature {
  @ObservableState
  struct State: Equatable {
    var budget: MonthlyBudgetSummary?
    var isLoading = true
    var errorMessage: String?
    var isResetConfirmationPresented = false
    @Presents var setup: SetupFeature.State?
  }

  enum Action: Equatable {
    case onAppear
    case budgetLoaded(MonthlyBudgetSummary?)
    case budgetFailed(String)
    case editTapped
    case resetTapped
    case resetConfirmationDismissed
    case resetConfirmed
    case resetFailed(String)
    case setup(PresentationAction<SetupFeature.Action>)
    case delegate(Delegate)

    enum Delegate: Equatable {
      case monthChanged
    }
  }

  @Dependency(\.date) var date
  @Dependency(\.locale) var locale
  @Dependency(\.persistenceClient) var persistenceClient

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        return fetchMonth(now: date.now)

      case let .budgetLoaded(budget):
        state.isLoading = false
        state.budget = budget
        state.errorMessage = nil
        return .none

      case let .budgetFailed(message):
        state.isLoading = false
        state.errorMessage = message
        return .none

      case .editTapped:
        if let budget = state.budget {
          state.setup = SetupFeature.State(budget: budget, locale: locale)
        } else {
          state.setup = SetupFeature.State(
            monthStart: date.now,
            currencyCode: BudgetAllocation.defaultCurrencyCode(locale: locale)
          )
        }
        return .none

      case .resetTapped:
        guard state.budget != nil else { return .none }
        state.isResetConfirmationPresented = true
        return .none

      case .resetConfirmationDismissed:
        state.isResetConfirmationPresented = false
        return .none

      case .resetConfirmed:
        state.isResetConfirmationPresented = false
        guard let id = state.budget?.id else { return .none }
        return .run { [persistenceClient] send in
          do {
            try await persistenceClient.deleteMonthlyBudget(id)
            await send(.budgetLoaded(nil))
            await send(.delegate(.monthChanged))
          } catch {
            await send(.resetFailed(error.localizedDescription))
          }
        }

      case let .resetFailed(message):
        state.errorMessage = message
        return .none

      case .setup(.presented(.delegate(.saved))):
        state.setup = nil
        return .merge(
          fetchMonth(now: date.now),
          .send(.delegate(.monthChanged))
        )

      case .setup(.presented(.delegate(.cancelled))):
        state.setup = nil
        return .none

      case .setup:
        return .none

      case .delegate:
        return .none
      }
    }
    .ifLet(\.$setup, action: \.setup) {
      SetupFeature()
    }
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
}

import ComposableArchitecture
import Foundation

@Reducer
struct BudgetDetailFeature {
  @ObservableState
  struct State: Equatable {
    var budget: MonthlyBudgetSummary
    var category: BudgetCategorySummary
    var expenses: [ExpenseSummary]
    var expensesError: String?
    @Presents var addExpense: AddExpenseFeature.State?

    var title: String {
      BudgetAllocation.presentation(for: category.name).title
    }
  }

  enum Action: Equatable {
    case addExpenseButtonTapped
    case expenseTapped(ExpenseSummary)
    case deleteExpenseTapped(UUID)
    case deleteFailed(String)
    case addExpense(PresentationAction<AddExpenseFeature.Action>)
    case delegate(Delegate)

    enum Delegate: Equatable {
      case expensesChanged
    }
  }

  @Dependency(\.date) var date
  @Dependency(\.locale) var locale
  @Dependency(\.persistenceClient) var persistenceClient

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .addExpenseButtonTapped:
        state.addExpense = AddExpenseFeature.State(
          budget: state.budget,
          now: date.now,
          categoryID: state.category.id,
          title: BudgetAllocation.presentation(for: state.category.name).actionTitle
        )
        return .none

      case let .expenseTapped(expense):
        state.addExpense = AddExpenseFeature.State(
          budget: state.budget,
          expense: expense,
          locale: locale
        )
        return .none

      case let .deleteExpenseTapped(id):
        return .run { [persistenceClient] send in
          do {
            try await persistenceClient.deleteExpense(id)
            await send(.delegate(.expensesChanged))
          } catch {
            await send(.deleteFailed(error.localizedDescription))
          }
        }

      case let .deleteFailed(message):
        state.expensesError = message
        return .none

      case .addExpense(.presented(.delegate(.saved))):
        state.addExpense = nil
        return .send(.delegate(.expensesChanged))

      case .addExpense(.presented(.delegate(.cancelled))):
        state.addExpense = nil
        return .none

      case .addExpense:
        return .none

      case .delegate:
        return .none
      }
    }
    .ifLet(\.$addExpense, action: \.addExpense) {
      AddExpenseFeature()
    }
  }
}

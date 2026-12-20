import ComposableArchitecture
import Foundation

@Reducer
struct AddExpenseFeature {
  @ObservableState
  struct State: Equatable {
    var budgets: [BudgetCategorySummary]
    var expenseCategories: [ExpenseCategorySummary] = []
    var cards: [ExpenseCardSummary] = []
    var didLoadCategories = false
    var didLoadCards = false
    var currencyCode: String
    var amountText = ""
    var selectedBudgetID: UUID
    var selectedExpenseCategoryID: UUID?
    var selectedCardID: UUID?
    var note = ""
    var date: Date
    var errorMessage: String?
    var isSaving = false
    var title: String
    var expenseID: UUID?

    var canSave: Bool {
      didLoadCategories && didLoadCards && !expenseCategories.isEmpty && !cards.isEmpty && !isSaving
    }

    init(budget: MonthlyBudgetSummary, now: Date, categoryID: UUID? = nil, title: String = "Add expense") {
      let budgets = budget.categories.sorted { $0.sortOrder < $1.sortOrder }
      self.budgets = budgets
      self.currencyCode = budget.currencyCode
      if let categoryID, budgets.contains(where: { $0.id == categoryID }) {
        self.selectedBudgetID = categoryID
      } else {
        self.selectedBudgetID = budgets.first?.id ?? UUID()
      }
      self.date = now
      self.title = title
      self.expenseID = nil
    }

    init(budget: MonthlyBudgetSummary, expense: ExpenseSummary, locale: Locale) {
      self.init(
        budget: budget,
        now: expense.date,
        categoryID: expense.categoryID,
        title: "Edit expense"
      )
      expenseID = expense.id
      amountText = MoneyFormat.editString(cents: expense.amountCents, locale: locale)
      selectedExpenseCategoryID = expense.expenseCategoryID
      selectedCardID = expense.cardID
      note = expense.note
    }
  }

  enum Action: Equatable {
    case onAppear
    case expenseCategoriesLoaded([ExpenseCategorySummary])
    case expenseCategoriesFailed(String)
    case cardsLoaded([ExpenseCardSummary])
    case cardsFailed(String)
    case amountTextChanged(String)
    case budgetSelected(UUID)
    case expenseCategorySelected(UUID)
    case cardSelected(UUID)
    case noteChanged(String)
    case dateChanged(Date)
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
      case .onAppear:
        return .merge(
          .run { [persistenceClient] send in
            do {
              let categories = try await persistenceClient.fetchExpenseCategories()
              await send(.expenseCategoriesLoaded(categories))
            } catch {
              await send(.expenseCategoriesFailed(error.localizedDescription))
            }
          },
          .run { [persistenceClient] send in
            do {
              let cards = try await persistenceClient.fetchExpenseCards()
              await send(.cardsLoaded(cards))
            } catch {
              await send(.cardsFailed(error.localizedDescription))
            }
          }
        )

      case let .expenseCategoriesLoaded(categories):
        state.expenseCategories = categories
        state.didLoadCategories = true
        if state.selectedExpenseCategoryID == nil {
          state.selectedExpenseCategoryID = categories.first?.id
        }
        return .none

      case let .expenseCategoriesFailed(message):
        state.didLoadCategories = true
        state.errorMessage = message
        return .none

      case let .cardsLoaded(cards):
        state.cards = cards
        state.didLoadCards = true
        if state.selectedCardID == nil {
          state.selectedCardID = cards.first?.id
        }
        return .none

      case let .cardsFailed(message):
        state.didLoadCards = true
        state.errorMessage = message
        return .none

      case let .amountTextChanged(text):
        state.amountText = text
        return .none

      case let .budgetSelected(id):
        state.selectedBudgetID = id
        return .none

      case let .expenseCategorySelected(id):
        state.selectedExpenseCategoryID = id
        return .none

      case let .cardSelected(id):
        state.selectedCardID = id
        return .none

      case let .noteChanged(note):
        state.note = note
        return .none

      case let .dateChanged(date):
        state.date = date
        return .none

      case .saveTapped:
        guard !state.isSaving else { return .none }
        guard state.didLoadCategories, !state.expenseCategories.isEmpty else {
          state.errorMessage = "Add a category in the Categories tab first."
          return .none
        }
        guard state.didLoadCards, !state.cards.isEmpty else {
          state.errorMessage = "Add a card in the Cards tab first."
          return .none
        }
        guard let cents = MoneyFormat.cents(from: state.amountText, locale: locale), cents > 0 else {
          state.errorMessage = "Enter an amount greater than zero."
          return .none
        }
        guard let expenseCategoryID = state.selectedExpenseCategoryID,
          state.expenseCategories.contains(where: { $0.id == expenseCategoryID })
        else {
          state.errorMessage = "Choose a category."
          return .none
        }
        guard let cardID = state.selectedCardID, state.cards.contains(where: { $0.id == cardID }) else {
          state.errorMessage = "Choose a card."
          return .none
        }
        guard state.budgets.contains(where: { $0.id == state.selectedBudgetID }) else {
          state.errorMessage = "Choose a budget."
          return .none
        }

        state.isSaving = true
        state.errorMessage = nil
        let note = state.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let date = state.date
        let budgetCategoryID = state.selectedBudgetID
        if let expenseID = state.expenseID {
          let request = UpdateExpenseRequest(
            id: expenseID,
            budgetCategoryID: budgetCategoryID,
            expenseCategoryID: expenseCategoryID,
            cardID: cardID,
            amountCents: cents,
            date: date,
            note: note
          )
          return .run { [persistenceClient] send in
            do {
              _ = try await persistenceClient.updateExpense(request)
              await send(.delegate(.saved))
            } catch {
              await send(.saveFailed(error.localizedDescription))
            }
          }
        }
        let request = AddExpenseRequest(
          budgetCategoryID: budgetCategoryID,
          expenseCategoryID: expenseCategoryID,
          cardID: cardID,
          amountCents: cents,
          date: date,
          note: note,
          source: .manual
        )
        return .run { [persistenceClient] send in
          do {
            _ = try await persistenceClient.addExpense(request)
            await send(.delegate(.saved))
          } catch {
            await send(.saveFailed(error.localizedDescription))
          }
        }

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
}

import ComposableArchitecture
import Foundation
import SwiftData

@DependencyClient
struct PersistenceClient: Sendable {
  var fetchBudgetForMonth: @Sendable (_ containing: Date) async throws -> MonthlyBudgetSummary?
  var createMonthlyBudget: @Sendable (CreateMonthlyBudgetRequest) async throws -> MonthlyBudgetSummary
  var updateMonthlyBudget: @Sendable (UpdateMonthlyBudgetRequest) async throws -> MonthlyBudgetSummary
  var deleteMonthlyBudget: @Sendable (_ id: UUID) async throws -> Void
  var fetchExpenses: @Sendable (_ categoryID: UUID) async throws -> [ExpenseSummary]
  var addExpense: @Sendable (AddExpenseRequest) async throws -> ExpenseSummary
  var updateExpense: @Sendable (UpdateExpenseRequest) async throws -> ExpenseSummary
  var deleteExpense: @Sendable (_ id: UUID) async throws -> Void
  var fetchExpenseCategories: @Sendable () async throws -> [ExpenseCategorySummary]
  var saveExpenseCategory: @Sendable (SaveExpenseCategoryRequest) async throws -> ExpenseCategorySummary
  var deleteExpenseCategory: @Sendable (_ id: UUID) async throws -> Void
  var fetchExpenseCards: @Sendable () async throws -> [ExpenseCardSummary]
  var saveExpenseCard: @Sendable (SaveExpenseCardRequest) async throws -> ExpenseCardSummary
  var deleteExpenseCard: @Sendable (_ id: UUID) async throws -> Void
}

extension PersistenceClient: DependencyKey {
  static let liveValue = PersistenceClient()
  static let testValue = PersistenceClient()
  static let previewValue = PersistenceClient()
}

extension PersistenceClient {
  static func live(container: ModelContainer) -> Self {
    PersistenceClient(
      fetchBudgetForMonth: { date in
        try await MainActor.run {
          let context = container.mainContext
          let monthStart = BudgetAllocation.startOfMonth(for: date)
          var descriptor = FetchDescriptor<MonthlyBudget>(
            predicate: #Predicate { $0.monthStart == monthStart }
          )
          descriptor.fetchLimit = 1
          guard let budget = try context.fetch(descriptor).first else { return nil }
          return MonthlyBudgetSummary(budget: budget)
        }
      },
      createMonthlyBudget: { request in
        try await MainActor.run {
          let context = container.mainContext
          let monthStart = BudgetAllocation.startOfMonth(for: request.monthStart)
          let split = request.split
          let amounts = try BudgetAllocation.allocate(
            incomeCents: request.incomeCents,
            split: split
          )

          var existingDescriptor = FetchDescriptor<MonthlyBudget>(
            predicate: #Predicate { $0.monthStart == monthStart }
          )
          existingDescriptor.fetchLimit = 1
          if try context.fetch(existingDescriptor).first != nil {
            throw PersistenceError.budgetAlreadyExists(monthStart)
          }

          let budget = MonthlyBudget(
            monthStart: monthStart,
            incomeCents: request.incomeCents,
            needsPercent: split.needsPercent,
            wantsPercent: split.wantsPercent,
            savingsPercent: split.savingsPercent,
            currencyCode: request.currencyCode
          )

          let needs = BudgetCategory(
            name: BudgetAllocation.needsName,
            allocatedCents: amounts.needsCents,
            sortOrder: 0,
            monthlyBudget: budget
          )
          let wants = BudgetCategory(
            name: BudgetAllocation.wantsName,
            allocatedCents: amounts.wantsCents,
            sortOrder: 1,
            monthlyBudget: budget
          )
          let savings = BudgetCategory(
            name: BudgetAllocation.savingsName,
            allocatedCents: amounts.savingsCents,
            sortOrder: 2,
            monthlyBudget: budget
          )

          context.insert(budget)
          context.insert(needs)
          context.insert(wants)
          context.insert(savings)
          try context.save()
          return MonthlyBudgetSummary(budget: budget)
        }
      },
      updateMonthlyBudget: { request in
        try await MainActor.run {
          let context = container.mainContext
          let budgetID = request.id
          let descriptor = FetchDescriptor<MonthlyBudget>(
            predicate: #Predicate { $0.id == budgetID }
          )
          guard let budget = try context.fetch(descriptor).first else {
            throw PersistenceError.budgetNotFound(request.id)
          }

          let amounts = try BudgetAllocation.allocate(
            incomeCents: request.incomeCents,
            split: request.split
          )
          guard
            let needs = budget.categories.first(where: { $0.sortOrder == 0 }),
            let wants = budget.categories.first(where: { $0.sortOrder == 1 }),
            let savings = budget.categories.first(where: { $0.sortOrder == 2 })
          else {
            throw PersistenceError.budgetCategoriesIncomplete
          }

          budget.incomeCents = request.incomeCents
          budget.needsPercent = request.split.needsPercent
          budget.wantsPercent = request.split.wantsPercent
          budget.savingsPercent = request.split.savingsPercent
          budget.updatedAt = .now
          needs.allocatedCents = amounts.needsCents
          wants.allocatedCents = amounts.wantsCents
          savings.allocatedCents = amounts.savingsCents
          try context.save()
          return MonthlyBudgetSummary(budget: budget)
        }
      },
      deleteMonthlyBudget: { id in
        try await MainActor.run {
          let context = container.mainContext
          let budgetID = id
          let descriptor = FetchDescriptor<MonthlyBudget>(
            predicate: #Predicate { $0.id == budgetID }
          )
          guard let budget = try context.fetch(descriptor).first else {
            throw PersistenceError.budgetNotFound(id)
          }
          context.delete(budget)
          try context.save()
        }
      },
      fetchExpenses: { categoryID in
        try await MainActor.run {
          let context = container.mainContext
          let targetCategoryID = categoryID
          let descriptor = FetchDescriptor<Expense>(
            predicate: #Predicate { expense in
              expense.category?.id == targetCategoryID
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
          )
          return try context.fetch(descriptor).compactMap(ExpenseSummary.init(expense:))
        }
      },
      addExpense: { request in
        try await MainActor.run {
          let context = container.mainContext
          guard request.amountCents > 0 else {
            throw PersistenceError.invalidExpenseAmount
          }

          let budgetCategoryID = request.budgetCategoryID
          let budgetDescriptor = FetchDescriptor<BudgetCategory>(
            predicate: #Predicate { $0.id == budgetCategoryID }
          )
          guard let category = try context.fetch(budgetDescriptor).first else {
            throw PersistenceError.categoryNotFound(request.budgetCategoryID)
          }

          let expenseCategoryID = request.expenseCategoryID
          let expenseCategoryDescriptor = FetchDescriptor<ExpenseCategory>(
            predicate: #Predicate { $0.id == expenseCategoryID }
          )
          guard let expenseCategory = try context.fetch(expenseCategoryDescriptor).first else {
            throw PersistenceError.expenseCategoryNotFound(request.expenseCategoryID)
          }

          let cardID = request.cardID
          let cardDescriptor = FetchDescriptor<ExpenseCard>(
            predicate: #Predicate { $0.id == cardID }
          )
          guard let card = try context.fetch(cardDescriptor).first else {
            throw PersistenceError.expenseCardNotFound(request.cardID)
          }

          let expense = Expense(
            amountCents: request.amountCents,
            date: request.date,
            note: request.note,
            source: request.source,
            transcript: request.transcript,
            category: category,
            expenseCategory: expenseCategory,
            card: card
          )
          context.insert(expense)
          try context.save()
          return ExpenseSummary(expense: expense)!
        }
      },
      updateExpense: { request in
        try await MainActor.run {
          let context = container.mainContext
          guard request.amountCents > 0 else {
            throw PersistenceError.invalidExpenseAmount
          }

          let expenseID = request.id
          let expenseDescriptor = FetchDescriptor<Expense>(
            predicate: #Predicate { $0.id == expenseID }
          )
          guard let expense = try context.fetch(expenseDescriptor).first else {
            throw PersistenceError.expenseNotFound(request.id)
          }

          let budgetCategoryID = request.budgetCategoryID
          let budgetDescriptor = FetchDescriptor<BudgetCategory>(
            predicate: #Predicate { $0.id == budgetCategoryID }
          )
          guard let category = try context.fetch(budgetDescriptor).first else {
            throw PersistenceError.categoryNotFound(request.budgetCategoryID)
          }

          let expenseCategoryID = request.expenseCategoryID
          let expenseCategoryDescriptor = FetchDescriptor<ExpenseCategory>(
            predicate: #Predicate { $0.id == expenseCategoryID }
          )
          guard let expenseCategory = try context.fetch(expenseCategoryDescriptor).first else {
            throw PersistenceError.expenseCategoryNotFound(request.expenseCategoryID)
          }

          let cardID = request.cardID
          let cardDescriptor = FetchDescriptor<ExpenseCard>(
            predicate: #Predicate { $0.id == cardID }
          )
          guard let card = try context.fetch(cardDescriptor).first else {
            throw PersistenceError.expenseCardNotFound(request.cardID)
          }

          expense.amountCents = request.amountCents
          expense.date = request.date
          expense.note = request.note
          expense.category = category
          expense.expenseCategory = expenseCategory
          expense.card = card
          try context.save()
          return ExpenseSummary(expense: expense)!
        }
      },
      deleteExpense: { id in
        try await MainActor.run {
          let context = container.mainContext
          let expenseID = id
          let descriptor = FetchDescriptor<Expense>(
            predicate: #Predicate { $0.id == expenseID }
          )
          guard let expense = try context.fetch(descriptor).first else {
            throw PersistenceError.expenseNotFound(id)
          }
          context.delete(expense)
          try context.save()
        }
      },
      fetchExpenseCategories: {
        try await MainActor.run {
          let context = container.mainContext
          let descriptor = FetchDescriptor<ExpenseCategory>(
            sortBy: [SortDescriptor(\.sortOrder)]
          )
          return try context.fetch(descriptor).map(ExpenseCategorySummary.init(category:))
        }
      },
      saveExpenseCategory: { request in
        try await MainActor.run {
          let context = container.mainContext
          let name = request.name.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !name.isEmpty else {
            throw PersistenceError.invalidExpenseCategoryName
          }

          if let id = request.id {
            let targetID = id
            let descriptor = FetchDescriptor<ExpenseCategory>(
              predicate: #Predicate { $0.id == targetID }
            )
            guard let category = try context.fetch(descriptor).first else {
              throw PersistenceError.expenseCategoryNotFound(id)
            }
            category.name = name
            category.colorHex = request.colorHex
            try context.save()
            return ExpenseCategorySummary(category: category)
          }

          let existing = try context.fetch(FetchDescriptor<ExpenseCategory>())
          let sortOrder = (existing.map(\.sortOrder).max() ?? -1) + 1
          let category = ExpenseCategory(
            name: name,
            colorHex: request.colorHex,
            sortOrder: sortOrder
          )
          context.insert(category)
          try context.save()
          return ExpenseCategorySummary(category: category)
        }
      },
      deleteExpenseCategory: { id in
        try await MainActor.run {
          let context = container.mainContext
          let targetID = id
          let descriptor = FetchDescriptor<ExpenseCategory>(
            predicate: #Predicate { $0.id == targetID }
          )
          guard let category = try context.fetch(descriptor).first else {
            throw PersistenceError.expenseCategoryNotFound(id)
          }
          guard category.expenses.isEmpty else {
            throw PersistenceError.expenseCategoryInUse(id)
          }
          context.delete(category)
          try context.save()
        }
      },
      fetchExpenseCards: {
        try await MainActor.run {
          let context = container.mainContext
          let descriptor = FetchDescriptor<ExpenseCard>(
            sortBy: [SortDescriptor(\.sortOrder)]
          )
          return try context.fetch(descriptor).map(ExpenseCardSummary.init(card:))
        }
      },
      saveExpenseCard: { request in
        try await MainActor.run {
          let context = container.mainContext
          let name = request.name.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !name.isEmpty else {
            throw PersistenceError.invalidExpenseCardName
          }

          if let id = request.id {
            let targetID = id
            let descriptor = FetchDescriptor<ExpenseCard>(
              predicate: #Predicate { $0.id == targetID }
            )
            guard let card = try context.fetch(descriptor).first else {
              throw PersistenceError.expenseCardNotFound(id)
            }
            card.name = name
            card.colorHex = request.colorHex
            try context.save()
            return ExpenseCardSummary(card: card)
          }

          let existing = try context.fetch(FetchDescriptor<ExpenseCard>())
          let sortOrder = (existing.map(\.sortOrder).max() ?? -1) + 1
          let card = ExpenseCard(name: name, colorHex: request.colorHex, sortOrder: sortOrder)
          context.insert(card)
          try context.save()
          return ExpenseCardSummary(card: card)
        }
      },
      deleteExpenseCard: { id in
        try await MainActor.run {
          let context = container.mainContext
          let targetID = id
          let descriptor = FetchDescriptor<ExpenseCard>(
            predicate: #Predicate { $0.id == targetID }
          )
          guard let card = try context.fetch(descriptor).first else {
            throw PersistenceError.expenseCardNotFound(id)
          }
          guard card.expenses.isEmpty else {
            throw PersistenceError.expenseCardInUse(id)
          }
          context.delete(card)
          try context.save()
        }
      }
    )
  }

  static func inMemory() throws -> (client: PersistenceClient, container: ModelContainer) {
    let schema = Schema([
      MonthlyBudget.self,
      BudgetCategory.self,
      ExpenseCategory.self,
      ExpenseCard.self,
      Expense.self,
    ])
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    return (live(container: container), container)
  }
}

enum PersistenceError: Error, Equatable, LocalizedError {
  case budgetAlreadyExists(Date)
  case budgetNotFound(UUID)
  case budgetCategoriesIncomplete
  case categoryNotFound(UUID)
  case expenseCategoryNotFound(UUID)
  case expenseCategoryInUse(UUID)
  case expenseCardNotFound(UUID)
  case expenseCardInUse(UUID)
  case expenseNotFound(UUID)
  case invalidExpenseAmount
  case invalidExpenseCategoryName
  case invalidExpenseCardName

  var errorDescription: String? {
    switch self {
    case .budgetAlreadyExists:
      "A budget for this month already exists."
    case .budgetNotFound:
      "Monthly budget not found."
    case .budgetCategoriesIncomplete:
      "This month is missing a budget."
    case .categoryNotFound:
      "Budget category not found."
    case .expenseCategoryNotFound:
      "Category not found."
    case .expenseCategoryInUse:
      "This category is still used by an expense."
    case .expenseNotFound:
      "Expense not found."
    case .invalidExpenseAmount:
      "Expense amount must be greater than zero."
    case .invalidExpenseCategoryName:
      "Enter a category name."
    case .expenseCardNotFound:
      "Card not found."
    case .expenseCardInUse:
      "This card is still used by an expense."
    case .invalidExpenseCardName:
      "Enter a card name."
    }
  }
}

extension MonthlyBudgetSummary {
  @MainActor
  init(budget: MonthlyBudget) {
    let sorted = budget.categories.sorted { $0.sortOrder < $1.sortOrder }
    self.init(
      id: budget.id,
      monthStart: budget.monthStart,
      incomeCents: budget.incomeCents,
      needsPercent: budget.needsPercent,
      wantsPercent: budget.wantsPercent,
      savingsPercent: budget.savingsPercent,
      currencyCode: budget.currencyCode,
      categories: sorted.map(BudgetCategorySummary.init(category:))
    )
  }
}

extension BudgetCategorySummary {
  @MainActor
  init(category: BudgetCategory) {
    self.init(
      id: category.id,
      name: category.name,
      allocatedCents: category.allocatedCents,
      sortOrder: category.sortOrder,
      spentCents: category.spentCents
    )
  }
}

extension ExpenseCategorySummary {
  @MainActor
  init(category: ExpenseCategory) {
    self.init(
      id: category.id,
      name: category.name,
      colorHex: category.colorHex,
      sortOrder: category.sortOrder
    )
  }
}

extension ExpenseCardSummary {
  @MainActor
  init(card: ExpenseCard) {
    self.init(
      id: card.id,
      name: card.name,
      colorHex: card.colorHex,
      sortOrder: card.sortOrder
    )
  }
}

extension ExpenseSummary {
  @MainActor
  init?(expense: Expense) {
    guard let categoryID = expense.category?.id else { return nil }
    self.init(
      id: expense.id,
      categoryID: categoryID,
      amountCents: expense.amountCents,
      date: expense.date,
      note: expense.note,
      source: expense.source,
      transcript: expense.transcript,
      createdAt: expense.createdAt,
      expenseCategoryID: expense.expenseCategory?.id,
      expenseCategoryName: expense.expenseCategory?.name,
      colorHex: expense.expenseCategory?.colorHex,
      cardID: expense.card?.id,
      cardName: expense.card?.name,
      cardColorHex: expense.card?.colorHex
    )
  }
}

extension DependencyValues {
  var persistenceClient: PersistenceClient {
    get { self[PersistenceClient.self] }
    set { self[PersistenceClient.self] = newValue }
  }
}

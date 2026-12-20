import Foundation

struct MonthlyBudgetSummary: Equatable, Identifiable, Sendable {
  let id: UUID
  let monthStart: Date
  let incomeCents: Int64
  let needsPercent: Int
  let wantsPercent: Int
  let savingsPercent: Int
  let currencyCode: String
  let categories: [BudgetCategorySummary]
}

struct BudgetCategorySummary: Equatable, Identifiable, Sendable {
  let id: UUID
  let name: String
  let allocatedCents: Int64
  let sortOrder: Int
  let spentCents: Int64

  var remainingCents: Int64 { allocatedCents - spentCents }
}

struct ExpenseCategorySummary: Equatable, Identifiable, Sendable {
  let id: UUID
  let name: String
  let colorHex: String
  let sortOrder: Int
}

struct ExpenseCardSummary: Equatable, Identifiable, Sendable {
  let id: UUID
  let name: String
  let colorHex: String
  let sortOrder: Int
}

struct ExpenseSummary: Equatable, Identifiable, Sendable {
  let id: UUID
  let categoryID: UUID
  let amountCents: Int64
  let date: Date
  let note: String
  let source: ExpenseSource
  let transcript: String?
  let createdAt: Date
  var expenseCategoryID: UUID? = nil
  var expenseCategoryName: String? = nil
  var colorHex: String? = nil
  var cardID: UUID? = nil
  var cardName: String? = nil
  var cardColorHex: String? = nil
}

struct CreateMonthlyBudgetRequest: Equatable, Sendable {
  var monthStart: Date
  var incomeCents: Int64
  var needsPercent: Int = BudgetAllocation.defaultSplit.needsPercent
  var wantsPercent: Int = BudgetAllocation.defaultSplit.wantsPercent
  var savingsPercent: Int = BudgetAllocation.defaultSplit.savingsPercent
  var currencyCode: String

  var split: BudgetAllocation.Split {
    .init(
      needsPercent: needsPercent,
      wantsPercent: wantsPercent,
      savingsPercent: savingsPercent
    )
  }
}

struct UpdateMonthlyBudgetRequest: Equatable, Sendable {
  var id: UUID
  var incomeCents: Int64
  var needsPercent: Int
  var wantsPercent: Int
  var savingsPercent: Int

  var split: BudgetAllocation.Split {
    .init(
      needsPercent: needsPercent,
      wantsPercent: wantsPercent,
      savingsPercent: savingsPercent
    )
  }
}

struct SaveExpenseCategoryRequest: Equatable, Sendable {
  var id: UUID? = nil
  var name: String
  var colorHex: String
}

struct SaveExpenseCardRequest: Equatable, Sendable {
  var id: UUID? = nil
  var name: String
  var colorHex: String
}

struct UpdateExpenseRequest: Equatable, Sendable {
  var id: UUID
  var budgetCategoryID: UUID
  var expenseCategoryID: UUID
  var cardID: UUID
  var amountCents: Int64
  var date: Date
  var note: String
}

struct AddExpenseRequest: Equatable, Sendable {
  var budgetCategoryID: UUID
  var expenseCategoryID: UUID
  var cardID: UUID
  var amountCents: Int64
  var date: Date = .now
  var note: String = ""
  var source: ExpenseSource = .manual
  var transcript: String? = nil
}

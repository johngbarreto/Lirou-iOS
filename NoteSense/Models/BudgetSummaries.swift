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

struct ExpenseSummary: Equatable, Identifiable, Sendable {
  let id: UUID
  let categoryID: UUID
  let amountCents: Int64
  let date: Date
  let note: String
  let source: ExpenseSource
  let transcript: String?
  let createdAt: Date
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

struct AddExpenseRequest: Equatable, Sendable {
  var categoryID: UUID
  var amountCents: Int64
  var date: Date = .now
  var note: String = ""
  var source: ExpenseSource = .manual
  var transcript: String? = nil
}

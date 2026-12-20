import Foundation
import XCTest

@testable import Lirou

final class PersistenceClientTests: XCTestCase {
  func testCreateMonthlyBudgetSeedsCategories() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let month = BudgetAllocation.startOfMonth(for: Date(timeIntervalSince1970: 1_786_348_800))

    let summary = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: month,
        incomeCents: 300_000,
        currencyCode: "BRL"
      )
    )

    XCTAssertEqual(summary.incomeCents, 300_000)
    XCTAssertEqual(summary.currencyCode, "BRL")
    XCTAssertEqual(summary.needsPercent, 50)
    XCTAssertEqual(summary.wantsPercent, 30)
    XCTAssertEqual(summary.savingsPercent, 20)
    XCTAssertEqual(summary.categories.count, 3)

    let byName = Dictionary(uniqueKeysWithValues: summary.categories.map { ($0.name, $0) })
    XCTAssertEqual(byName[BudgetAllocation.needsName]?.allocatedCents, 150_000)
    XCTAssertEqual(byName[BudgetAllocation.wantsName]?.allocatedCents, 90_000)
    XCTAssertEqual(byName[BudgetAllocation.savingsName]?.allocatedCents, 60_000)
    XCTAssertEqual(summary.categories.map(\.allocatedCents).reduce(0, +), 300_000)
  }

  func testFetchBudgetForMonth() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let month = BudgetAllocation.startOfMonth(for: .now)

    _ = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: month,
        incomeCents: 10_000,
        currencyCode: "USD"
      )
    )

    let fetched = try await client.fetchBudgetForMonth(month.addingTimeInterval(86_400 * 5))
    XCTAssertNotNil(fetched)
    XCTAssertEqual(fetched?.incomeCents, 10_000)
  }

  func testDuplicateMonthThrows() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let month = BudgetAllocation.startOfMonth(for: .now)
    let request = CreateMonthlyBudgetRequest(
      monthStart: month,
      incomeCents: 50_000,
      currencyCode: "USD"
    )

    _ = try await client.createMonthlyBudget(request)

    do {
      _ = try await client.createMonthlyBudget(request)
      XCTFail("Expected duplicate month to throw")
    } catch let error as PersistenceError {
      guard case .budgetAlreadyExists = error else {
        return XCTFail("Unexpected error \(error)")
      }
    }
  }

  func testAddExpenseUpdatesSpent() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let month = BudgetAllocation.startOfMonth(for: .now)
    let budget = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: month,
        incomeCents: 300_000,
        currencyCode: "USD"
      )
    )

    let needs = try XCTUnwrap(
      budget.categories.first { $0.name == BudgetAllocation.needsName }
    )
    let market = try await client.saveExpenseCategory(
      SaveExpenseCategoryRequest(name: "Market", colorHex: "#34C759")
    )
    let nubank = try await client.saveExpenseCard(
      SaveExpenseCardRequest(name: "Nubank", colorHex: "#820AD1")
    )

    _ = try await client.addExpense(
      AddExpenseRequest(
        budgetCategoryID: needs.id,
        expenseCategoryID: market.id,
        cardID: nubank.id,
        amountCents: 2_500,
        note: "Groceries"
      )
    )

    let refreshed = try await client.fetchBudgetForMonth(month)
    let refreshedNeeds = try XCTUnwrap(
      refreshed?.categories.first { $0.name == BudgetAllocation.needsName }
    )

    XCTAssertEqual(refreshedNeeds.spentCents, 2_500)
    XCTAssertEqual(refreshedNeeds.remainingCents, needs.allocatedCents - 2_500)

    let expenses = try await client.fetchExpenses(needs.id)
    XCTAssertEqual(expenses.count, 1)
    XCTAssertEqual(expenses.first?.note, "Groceries")
    XCTAssertEqual(expenses.first?.source, .manual)
    XCTAssertEqual(expenses.first?.categoryID, needs.id)
    XCTAssertEqual(expenses.first?.expenseCategoryID, market.id)
    XCTAssertEqual(expenses.first?.expenseCategoryName, "Market")
    XCTAssertEqual(expenses.first?.colorHex, "#34C759")
    XCTAssertEqual(expenses.first?.cardID, nubank.id)
    XCTAssertEqual(expenses.first?.cardName, "Nubank")
    XCTAssertEqual(expenses.first?.cardColorHex, "#820AD1")
  }

  func testSaveExpenseCardStoresNameAndColor() async throws {
    let (client, _) = try PersistenceClient.inMemory()

    let saved = try await client.saveExpenseCard(
      SaveExpenseCardRequest(name: "Nubank", colorHex: "#820AD1")
    )

    XCTAssertEqual(saved.name, "Nubank")
    XCTAssertEqual(saved.colorHex, "#820AD1")
    let fetched = try await client.fetchExpenseCards()
    XCTAssertEqual(fetched, [saved])
  }

  func testUpdateExpenseMovesBudget() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let month = BudgetAllocation.startOfMonth(for: .now)
    let budget = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: month,
        incomeCents: 300_000,
        currencyCode: "USD"
      )
    )
    let needs = try XCTUnwrap(
      budget.categories.first { $0.name == BudgetAllocation.needsName }
    )
    let wants = try XCTUnwrap(
      budget.categories.first { $0.name == BudgetAllocation.wantsName }
    )
    let market = try await client.saveExpenseCategory(
      SaveExpenseCategoryRequest(name: "Market", colorHex: "#34C759")
    )
    let nubank = try await client.saveExpenseCard(
      SaveExpenseCardRequest(name: "Nubank", colorHex: "#820AD1")
    )
    let created = try await client.addExpense(
      AddExpenseRequest(
        budgetCategoryID: needs.id,
        expenseCategoryID: market.id,
        cardID: nubank.id,
        amountCents: 2_500,
        note: "Groceries",
        source: .voice,
        transcript: "groceries"
      )
    )

    let updated = try await client.updateExpense(
      UpdateExpenseRequest(
        id: created.id,
        budgetCategoryID: wants.id,
        expenseCategoryID: market.id,
        cardID: nubank.id,
        amountCents: 4_000,
        date: created.date,
        note: "Dinner"
      )
    )

    XCTAssertEqual(updated.id, created.id)
    XCTAssertEqual(updated.amountCents, 4_000)
    XCTAssertEqual(updated.note, "Dinner")
    XCTAssertEqual(updated.categoryID, wants.id)
    XCTAssertEqual(updated.source, .voice)
    XCTAssertEqual(updated.transcript, "groceries")

    let refreshed = try await client.fetchBudgetForMonth(month)
    let refreshedNeeds = try XCTUnwrap(
      refreshed?.categories.first { $0.name == BudgetAllocation.needsName }
    )
    let refreshedWants = try XCTUnwrap(
      refreshed?.categories.first { $0.name == BudgetAllocation.wantsName }
    )
    XCTAssertEqual(refreshedNeeds.spentCents, 0)
    XCTAssertEqual(refreshedWants.spentCents, 4_000)
    let needsExpenses = try await client.fetchExpenses(needs.id)
    XCTAssertEqual(needsExpenses, [])
    let moved = try await client.fetchExpenses(wants.id)
    XCTAssertEqual(moved.map(\.id), [created.id])
  }

  func testSaveExpenseCategoryStoresNameAndColor() async throws {
    let (client, _) = try PersistenceClient.inMemory()

    let saved = try await client.saveExpenseCategory(
      SaveExpenseCategoryRequest(name: "Market", colorHex: "#34C759")
    )

    XCTAssertEqual(saved.name, "Market")
    XCTAssertEqual(saved.colorHex, "#34C759")
    let fetched = try await client.fetchExpenseCategories()
    XCTAssertEqual(fetched, [saved])
  }

  func testDeleteExpenseCategoryInUseFails() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let budget = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: .now,
        incomeCents: 100_000,
        currencyCode: "USD"
      )
    )
    let needs = try XCTUnwrap(
      budget.categories.first { $0.name == BudgetAllocation.needsName }
    )
    let market = try await client.saveExpenseCategory(
      SaveExpenseCategoryRequest(name: "Market", colorHex: "#FF9500")
    )
    let nubank = try await client.saveExpenseCard(
      SaveExpenseCardRequest(name: "Nubank", colorHex: "#820AD1")
    )
    _ = try await client.addExpense(
      AddExpenseRequest(
        budgetCategoryID: needs.id,
        expenseCategoryID: market.id,
        cardID: nubank.id,
        amountCents: 100
      )
    )

    do {
      try await client.deleteExpenseCategory(market.id)
      XCTFail("Expected the category to stay because an expense uses it.")
    } catch let error as PersistenceError {
      XCTAssertEqual(error, .expenseCategoryInUse(market.id))
    }

    let remaining = try await client.fetchExpenseCategories()
    XCTAssertEqual(remaining.map(\.id), [market.id])

    do {
      try await client.deleteExpenseCard(nubank.id)
      XCTFail("Expected the card to stay because an expense uses it.")
    } catch let error as PersistenceError {
      XCTAssertEqual(error, .expenseCardInUse(nubank.id))
    }
    let remainingCards = try await client.fetchExpenseCards()
    XCTAssertEqual(remainingCards.map(\.id), [nubank.id])
  }

  func testCustomSplitPersists() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let summary = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: .now,
        incomeCents: 100_000,
        needsPercent: 60,
        wantsPercent: 25,
        savingsPercent: 15,
        currencyCode: "EUR"
      )
    )

    XCTAssertEqual(summary.needsPercent, 60)
    XCTAssertEqual(summary.categories.map(\.allocatedCents).reduce(0, +), 100_000)
    let needs = try XCTUnwrap(summary.categories.first { $0.name == BudgetAllocation.needsName })
    XCTAssertEqual(needs.allocatedCents, 60_000)
  }

  func testUpdateMonthlyBudgetKeepsExpenses() async throws {
    let (client, _) = try PersistenceClient.inMemory()
    let month = BudgetAllocation.startOfMonth(for: .now)
    let budget = try await client.createMonthlyBudget(
      CreateMonthlyBudgetRequest(
        monthStart: month,
        incomeCents: 300_000,
        currencyCode: "USD"
      )
    )
    let needs = try XCTUnwrap(
      budget.categories.first { $0.name == BudgetAllocation.needsName }
    )
    let market = try await client.saveExpenseCategory(
      SaveExpenseCategoryRequest(name: "Market", colorHex: "#34C759")
    )
    let nubank = try await client.saveExpenseCard(
      SaveExpenseCardRequest(name: "Nubank", colorHex: "#820AD1")
    )
    _ = try await client.addExpense(
      AddExpenseRequest(
        budgetCategoryID: needs.id,
        expenseCategoryID: market.id,
        cardID: nubank.id,
        amountCents: 2_500,
        note: "Groceries"
      )
    )

    let updated = try await client.updateMonthlyBudget(
      UpdateMonthlyBudgetRequest(
        id: budget.id,
        incomeCents: 200_000,
        needsPercent: 40,
        wantsPercent: 40,
        savingsPercent: 20
      )
    )

    XCTAssertEqual(updated.incomeCents, 200_000)
    XCTAssertEqual(updated.needsPercent, 40)
    XCTAssertEqual(updated.wantsPercent, 40)
    XCTAssertEqual(updated.savingsPercent, 20)
    let needsAfter = try XCTUnwrap(updated.categories.first { $0.sortOrder == 0 })
    let wantsAfter = try XCTUnwrap(updated.categories.first { $0.sortOrder == 1 })
    let savingsAfter = try XCTUnwrap(updated.categories.first { $0.sortOrder == 2 })
    XCTAssertEqual(needsAfter.id, needs.id)
    XCTAssertEqual(needsAfter.allocatedCents, 80_000)
    XCTAssertEqual(needsAfter.spentCents, 2_500)
    XCTAssertEqual(wantsAfter.allocatedCents, 80_000)
    XCTAssertEqual(savingsAfter.allocatedCents, 40_000)
    let expenses = try await client.fetchExpenses(needs.id)
    XCTAssertEqual(expenses.map(\.note), ["Groceries"])
  }
}

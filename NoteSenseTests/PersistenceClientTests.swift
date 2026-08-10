import Foundation
import XCTest

@testable import NoteSense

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

    _ = try await client.addExpense(
      AddExpenseRequest(
        categoryID: needs.id,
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
}

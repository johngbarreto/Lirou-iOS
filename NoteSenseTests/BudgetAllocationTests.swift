import Foundation
import XCTest

@testable import NoteSense

final class BudgetAllocationTests: XCTestCase {
  func testDefaultSplitIsValid() {
    XCTAssertTrue(BudgetAllocation.defaultSplit.isValid)
    XCTAssertEqual(BudgetAllocation.defaultSplit.total, 100)
  }

  func testAllocateFiftyThirtyTwentyExact() throws {
    let amounts = try BudgetAllocation.allocate(
      incomeCents: 300_000,
      split: .init(needsPercent: 50, wantsPercent: 30, savingsPercent: 20)
    )

    XCTAssertEqual(amounts.needsCents, 150_000)
    XCTAssertEqual(amounts.wantsCents, 90_000)
    XCTAssertEqual(amounts.savingsCents, 60_000)
    XCTAssertEqual(amounts.totalCents, 300_000)
  }

  func testAllocatePutsRemainderInSavings() throws {
    // 100 cents * 50% = 50, * 30% = 30, remainder 20 — still exact.
    // Use income that does not divide evenly across all three via truncation.
    let amounts = try BudgetAllocation.allocate(
      incomeCents: 100,
      split: .init(needsPercent: 33, wantsPercent: 33, savingsPercent: 34)
    )

    XCTAssertEqual(amounts.needsCents, 33)
    XCTAssertEqual(amounts.wantsCents, 33)
    XCTAssertEqual(amounts.savingsCents, 34)
    XCTAssertEqual(amounts.totalCents, 100)
  }

  func testAllocateRemainderWhenTruncationWouldDrift() throws {
    // 1 cent income, 50/30/20 → needs 0, wants 0, savings 1
    let amounts = try BudgetAllocation.allocate(
      incomeCents: 1,
      split: BudgetAllocation.defaultSplit
    )

    XCTAssertEqual(amounts.needsCents, 0)
    XCTAssertEqual(amounts.wantsCents, 0)
    XCTAssertEqual(amounts.savingsCents, 1)
    XCTAssertEqual(amounts.totalCents, 1)
  }

  func testInvalidSplitThrows() {
    XCTAssertThrowsError(
      try BudgetAllocation.allocate(
        incomeCents: 10_000,
        split: .init(needsPercent: 50, wantsPercent: 30, savingsPercent: 10)
      )
    ) { error in
      XCTAssertEqual(
        error as? BudgetAllocation.Error,
        .invalidSplit(.init(needsPercent: 50, wantsPercent: 30, savingsPercent: 10))
      )
    }
  }

  func testNegativeIncomeThrows() {
    XCTAssertThrowsError(
      try BudgetAllocation.allocate(
        incomeCents: -1,
        split: BudgetAllocation.defaultSplit
      )
    ) { error in
      XCTAssertEqual(error as? BudgetAllocation.Error, .negativeIncome)
    }
  }

  func testZeroIncome() throws {
    let amounts = try BudgetAllocation.allocate(
      incomeCents: 0,
      split: BudgetAllocation.defaultSplit
    )
    XCTAssertEqual(amounts.totalCents, 0)
  }

  func testStartOfMonthNormalizes() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!

    let date = calendar.date(from: DateComponents(year: 2026, month: 8, day: 10, hour: 15))!
    let start = BudgetAllocation.startOfMonth(for: date, calendar: calendar)
    let components = calendar.dateComponents([.year, .month, .day, .hour], from: start)

    XCTAssertEqual(components.year, 2026)
    XCTAssertEqual(components.month, 8)
    XCTAssertEqual(components.day, 1)
    XCTAssertEqual(components.hour, 0)
  }
}

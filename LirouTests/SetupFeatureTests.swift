import ComposableArchitecture
import Foundation
import XCTest

@testable import Lirou

@MainActor
final class SetupFeatureTests: XCTestCase {
  func testIncomeShowsDefaultSplit() async {
    let store = TestStore(
      initialState: SetupFeature.State(monthStart: .now, currencyCode: "USD")
    ) {
      SetupFeature()
    } withDependencies: {
      $0.locale = Locale(identifier: "en_US")
    }

    await store.send(.incomeTextChanged("3000")) {
      $0.incomeText = "3000"
      $0.incomeCents = 300_000
    }

    XCTAssertEqual(
      store.state.previewAmounts,
      BudgetAllocation.Amounts(needsCents: 150_000, wantsCents: 90_000, savingsCents: 60_000)
    )
    XCTAssertTrue(store.state.canSave)
  }

  func testInvalidSplitBlocksSave() async {
    let store = TestStore(
      initialState: SetupFeature.State(monthStart: .now, currencyCode: "USD")
    ) {
      SetupFeature()
    } withDependencies: {
      $0.locale = Locale(identifier: "en_US")
    }

    await store.send(.incomeTextChanged("3000")) {
      $0.incomeText = "3000"
      $0.incomeCents = 300_000
    }
    await store.send(.needsPercentChanged(60)) {
      $0.needsPercent = 60
    }
    await store.send(.saveTapped) {
      $0.errorMessage = "These add up to 110. They need to add up to 100."
    }
    XCTAssertFalse(store.state.canSave)
  }

  func testEmptyIncomeIsRejected() async {
    let store = TestStore(
      initialState: SetupFeature.State(monthStart: .now, currencyCode: "USD")
    ) {
      SetupFeature()
    } withDependencies: {
      $0.locale = Locale(identifier: "en_US")
    }

    await store.send(.saveTapped) {
      $0.errorMessage = "Enter an income greater than zero."
    }
  }

  func testFailedCreateKeepsTheFormOpen() async {
    let store = TestStore(
      initialState: SetupFeature.State(monthStart: .now, currencyCode: "USD")
    ) {
      SetupFeature()
    } withDependencies: {
      $0.locale = Locale(identifier: "en_US")
      $0.persistenceClient.createMonthlyBudget = { _ in
        throw PersistenceError.budgetAlreadyExists(.now)
      }
    }

    await store.send(.incomeTextChanged("3000")) {
      $0.incomeText = "3000"
      $0.incomeCents = 300_000
    }
    await store.send(.saveTapped) {
      $0.isSaving = true
    }
    await store.receive(.saveFailed("A budget for this month already exists.")) {
      $0.isSaving = false
      $0.errorMessage = "A budget for this month already exists."
    }
  }

  func testReapplyUpdatesTheMonth() async {
    let budget = MonthlyBudgetSummary.preview
    var captured: UpdateMonthlyBudgetRequest?
    let store = TestStore(
      initialState: SetupFeature.State(budget: budget, locale: Locale(identifier: "en_US"))
    ) {
      SetupFeature()
    } withDependencies: {
      $0.locale = Locale(identifier: "en_US")
      $0.persistenceClient.updateMonthlyBudget = { request in
        captured = request
        return budget
      }
    }

    await store.send(.savingsPercentChanged(30)) {
      $0.savingsPercent = 30
    }
    await store.send(.wantsPercentChanged(20)) {
      $0.wantsPercent = 20
    }
    await store.send(.saveTapped) {
      $0.isSaving = true
    }
    await store.receive(.delegate(.saved))

    XCTAssertEqual(
      captured,
      UpdateMonthlyBudgetRequest(
        id: budget.id,
        incomeCents: budget.incomeCents,
        needsPercent: 50,
        wantsPercent: 20,
        savingsPercent: 30
      )
    )
  }
}

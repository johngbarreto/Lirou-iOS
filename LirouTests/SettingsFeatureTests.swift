import ComposableArchitecture
import Foundation
import XCTest

@testable import Lirou

@MainActor
final class SettingsFeatureTests: XCTestCase {
  func testLoadsCurrentMonth() async {
    let budget = MonthlyBudgetSummary.preview
    let store = TestStore(initialState: SettingsFeature.State()) {
      SettingsFeature()
    } withDependencies: {
      $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
      $0.persistenceClient.fetchBudgetForMonth = { _ in budget }
    }

    await store.send(.onAppear)
    await store.receive(.budgetLoaded(budget)) {
      $0.isLoading = false
      $0.budget = budget
    }
  }

  func testEditOpensTheCurrentSplit() async {
    let budget = MonthlyBudgetSummary.preview
    let locale = Locale(identifier: "en_US")
    var state = SettingsFeature.State()
    state.isLoading = false
    state.budget = budget
    let store = TestStore(initialState: state) {
      SettingsFeature()
    } withDependencies: {
      $0.locale = locale
    }

    await store.send(.editTapped) {
      $0.setup = SetupFeature.State(budget: budget, locale: locale)
    }
  }

  func testResetDeletesTheMonth() async {
    let budget = MonthlyBudgetSummary.preview
    var deletedID: UUID?
    var state = SettingsFeature.State()
    state.isLoading = false
    state.budget = budget
    let store = TestStore(initialState: state) {
      SettingsFeature()
    } withDependencies: {
      $0.persistenceClient.deleteMonthlyBudget = { id in
        deletedID = id
      }
    }

    await store.send(.resetTapped) {
      $0.isResetConfirmationPresented = true
    }
    await store.send(.resetConfirmed) {
      $0.isResetConfirmationPresented = false
    }
    await store.receive(.budgetLoaded(nil)) {
      $0.budget = nil
    }
    await store.receive(.delegate(.monthChanged))
    XCTAssertEqual(deletedID, budget.id)
  }
}

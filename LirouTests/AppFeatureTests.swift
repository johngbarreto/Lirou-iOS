import ComposableArchitecture
import Foundation
import XCTest

@testable import Lirou

@MainActor
final class AppFeatureTests: XCTestCase {
  func testDefaultTabIsHome() {
    XCTAssertEqual(AppFeature.State().selectedTab, .home)
  }

  func testTabSelectionSettingsIsNoOpWhenAlreadySelected() async {
    let store = TestStore(initialState: AppFeature.State(selectedTab: .settings)) {
      AppFeature()
    }

    await store.send(.tabSelected(.settings))
  }

  func testSettingsMonthChangeReloadsHome() async {
    let store = TestStore(initialState: AppFeature.State()) {
      AppFeature()
    } withDependencies: {
      $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
      $0.persistenceClient.fetchBudgetForMonth = { _ in nil }
    }

    await store.send(.settings(.delegate(.monthChanged)))
    await store.receive(.home(.onAppear))
    await store.receive(.home(.budgetLoaded(nil))) {
      $0.home.phase = .empty
    }
  }
}

import ComposableArchitecture
import XCTest

@testable import NoteSense

@MainActor
final class AppFeatureTests: XCTestCase {
  func testDefaultTabIsSettings() {
    XCTAssertEqual(AppFeature.State().selectedTab, .settings)
  }

  func testTabSelectionSettingsIsNoOpWhenAlreadySelected() async {
    let store = TestStore(initialState: AppFeature.State()) {
      AppFeature()
    }

    await store.send(.tabSelected(.settings))
  }
}

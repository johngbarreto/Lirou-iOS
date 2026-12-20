import ComposableArchitecture
import XCTest

@testable import Lirou

@MainActor
final class CategoriesFeatureTests: XCTestCase {
  func testEmptyNameIsRejected() async {
    var state = CategoriesFeature.State()
    state.editor = CategoriesFeature.Editor.State(name: "   ", colorHex: ColorHex.default)
    let store = TestStore(initialState: state) {
      CategoriesFeature()
    }

    await store.send(.editor(.presented(.saveTapped))) {
      $0.editor?.errorMessage = "Enter a category name."
    }
  }
}

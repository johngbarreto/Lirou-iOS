import ComposableArchitecture
import XCTest

@testable import Lirou

@MainActor
final class CardsFeatureTests: XCTestCase {
  func testEmptyNameIsRejected() async {
    var state = CardsFeature.State()
    state.editor = CardsFeature.Editor.State(name: "   ", colorHex: ColorHex.default)
    let store = TestStore(initialState: state) {
      CardsFeature()
    }

    await store.send(.editor(.presented(.saveTapped))) {
      $0.editor?.errorMessage = "Enter a card name."
    }
  }
}

import ComposableArchitecture

@Reducer
struct AppFeature {
  @ObservableState
  struct State: Equatable {
    var selectedTab: Tab = .settings
    var settings = SettingsFeature.State()
  }

  enum Action: Equatable {
    case tabSelected(Tab)
    case settings(SettingsFeature.Action)
  }

  var body: some ReducerOf<Self> {
    Scope(state: \.settings, action: \.settings) {
      SettingsFeature()
    }
    Reduce { state, action in
      guard case let .tabSelected(tab) = action else { return .none }
      state.selectedTab = tab
      return .none
    }
  }
}

enum Tab: String, CaseIterable, Hashable {
  case settings
}

import ComposableArchitecture

@Reducer
struct SettingsFeature {
  @ObservableState
  struct State: Equatable {
    var statusMessage = "Settings"
  }

  enum Action: Equatable {
    case viewLoaded
  }

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .viewLoaded:
        state.statusMessage = "Phase 1 domain ready — Home and Setup come next"
        return .none
      }
    }
  }
}

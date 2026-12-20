import ComposableArchitecture

@Reducer
struct AppFeature {
  @ObservableState
  struct State: Equatable {
    var selectedTab: Tab = .home
    var home = HomeFeature.State()
    var categories = CategoriesFeature.State()
    var cards = CardsFeature.State()
    var settings = SettingsFeature.State()
  }

  enum Action: Equatable {
    case tabSelected(Tab)
    case home(HomeFeature.Action)
    case categories(CategoriesFeature.Action)
    case cards(CardsFeature.Action)
    case settings(SettingsFeature.Action)
  }

  var body: some ReducerOf<Self> {
    Scope(state: \.home, action: \.home) {
      HomeFeature()
    }
    Scope(state: \.categories, action: \.categories) {
      CategoriesFeature()
    }
    Scope(state: \.cards, action: \.cards) {
      CardsFeature()
    }
    Scope(state: \.settings, action: \.settings) {
      SettingsFeature()
    }
    Reduce { state, action in
      switch action {
      case let .tabSelected(tab):
        state.selectedTab = tab
        return .none

      case .settings(.delegate(.monthChanged)):
        return .send(.home(.onAppear))

      case .home, .categories, .cards, .settings:
        return .none
      }
    }
  }
}

enum Tab: CaseIterable, Hashable {
  case home
  case categories
  case cards
  case settings
}

import ComposableArchitecture
import SwiftUI

struct AppView: View {
  @Bindable var store: StoreOf<AppFeature>

  var body: some View {
    ZStack {
      tab(.home) {
        HomeView(store: store.scope(state: \.home, action: \.home))
      }
      tab(.categories) {
        CategoriesView(store: store.scope(state: \.categories, action: \.categories))
      }
      tab(.cards) {
        CardsView(store: store.scope(state: \.cards, action: \.cards))
      }
      tab(.settings) {
        SettingsView(store: store.scope(state: \.settings, action: \.settings))
      }
    }
    .background(LirouColor.paper)
    .safeAreaInset(edge: .bottom, spacing: 0) {
      LirouTabBar(selection: store.selectedTab) { store.send(.tabSelected($0)) }
    }
    .preferredColorScheme(.light)
  }

  private func tab<Content: View>(_ tab: Tab, @ViewBuilder content: () -> Content) -> some View {
    NavigationStack {
      content()
    }
    .opacity(store.selectedTab == tab ? 1 : 0)
    .allowsHitTesting(store.selectedTab == tab)
    .accessibilityHidden(store.selectedTab != tab)
  }
}

#Preview {
  AppView(
    store: Store(initialState: AppFeature.State()) {
      AppFeature()
    } withDependencies: {
      $0.persistenceClient.fetchBudgetForMonth = { _ in .preview }
      $0.persistenceClient.fetchExpenses = { _ in [] }
      $0.persistenceClient.fetchExpenseCategories = { [] }
      $0.persistenceClient.fetchExpenseCards = { [] }
    }
  )
}

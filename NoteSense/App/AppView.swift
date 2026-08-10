import ComposableArchitecture
import SwiftUI

struct AppView: View {
  @Bindable var store: StoreOf<AppFeature>

  var body: some View {
    TabView(selection: $store.selectedTab.sending(\.tabSelected)) {
      NavigationStack {
        SettingsView(store: store.scope(state: \.settings, action: \.settings))
      }
      .tabItem {
        Label("Settings", systemImage: "gearshape.fill")
      }
      .tag(Tab.settings)
    }
  }
}

#Preview {
  AppView(
    store: Store(initialState: AppFeature.State()) {
      AppFeature()
    }
  )
}

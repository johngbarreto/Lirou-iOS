import ComposableArchitecture
import SwiftUI

struct SettingsView: View {
  let store: StoreOf<SettingsFeature>

  var body: some View {
    List {
      Section {
        Text(store.statusMessage)
          .foregroundStyle(.secondary)
      } header: {
        Text("BudgetSense")
      } footer: {
        Text("Local-first budget companion. Configure income and category splits, then track spending.")
      }
    }
    .onAppear { store.send(.viewLoaded) }
    .navigationTitle("Settings")
  }
}

#Preview {
  NavigationStack {
    SettingsView(
      store: Store(initialState: SettingsFeature.State()) {
        SettingsFeature()
      }
    )
  }
}

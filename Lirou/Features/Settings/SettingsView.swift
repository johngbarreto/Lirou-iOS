import ComposableArchitecture
import SwiftUI

struct SettingsView: View {
  @Bindable var store: StoreOf<SettingsFeature>

  var body: some View {
    LirouScreen(title: "Settings") {
      ScrollView {
        VStack(alignment: .leading, spacing: LirouSpace.lg) {
          monthSection
          actions
          VStack(alignment: .leading, spacing: LirouSpace.xs) {
            Text("Lirou")
              .font(LirouType.heading)
              .foregroundStyle(LirouColor.ink)
            Text("Local-first budget companion.")
              .font(LirouType.body)
              .foregroundStyle(LirouColor.inkSoft)
          }
        }
        .padding(.horizontal, LirouSpace.lg)
        .padding(.bottom, LirouSpace.lg)
      }
    }
    .onAppear { store.send(.onAppear) }
    .sheet(item: $store.scope(\.setup, action: \.setup)) { setupStore in
      NavigationStack {
        SetupView(store: setupStore)
      }
    }
    .overlay {
      if store.isResetConfirmationPresented {
        LirouConfirm(
          title: "Reset this month?",
          message: "This removes the month’s budgets and every expense logged in them.",
          confirmTitle: "Reset this month",
          onConfirm: { store.send(.resetConfirmed) },
          onCancel: { store.send(.resetConfirmationDismissed) }
        )
      }
    }
  }

  @ViewBuilder
  private var monthSection: some View {
    VStack(alignment: .leading, spacing: LirouSpace.sm) {
      Text("This month")
        .font(LirouType.heading)
        .foregroundStyle(LirouColor.ink)
      LirouCard {
        if store.isLoading {
          LirouProgress()
            .frame(height: 80)
        } else if let budget = store.budget {
          VStack(alignment: .leading, spacing: LirouSpace.sm) {
            LirouKeyValue(
              label: "Income",
              value: MoneyFormat.string(cents: budget.incomeCents, currencyCode: budget.currencyCode)
            )
            LirouKeyValue(label: "Essentials", value: "\(budget.needsPercent)%")
            LirouKeyValue(label: "Extras", value: "\(budget.wantsPercent)%")
            LirouKeyValue(label: "Savings", value: "\(budget.savingsPercent)%")
          }
        } else {
          Text("No budget for this month")
            .font(LirouType.body)
            .foregroundStyle(LirouColor.inkSoft)
        }
      }
      if let errorMessage = store.errorMessage {
        LirouInlineError(message: errorMessage)
      }
    }
  }

  private var actions: some View {
    VStack(alignment: .leading, spacing: LirouSpace.sm) {
      LirouButton(
        title: store.budget == nil ? "Set up this month" : "Edit this month",
        isDisabled: store.isLoading
      ) {
        store.send(.editTapped)
      }
      if store.budget != nil {
        LirouButton(title: "Reset this month", role: .destructive) {
          store.send(.resetTapped)
        }
      }
      Text("Editing changes how much is set aside. Expenses already logged stay. Reset removes this month’s budgets and expenses.")
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
    }
  }
}

#Preview {
  NavigationStack {
    SettingsView(
      store: Store(initialState: SettingsFeature.State()) {
        SettingsFeature()
      } withDependencies: {
        $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
        $0.persistenceClient.fetchBudgetForMonth = { _ in nil }
      }
    )
  }
}

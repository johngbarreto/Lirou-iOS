import ComposableArchitecture
import SwiftUI

struct SetupView: View {
  @Bindable var store: StoreOf<SetupFeature>

  var body: some View {
    LirouSheet(
      title: store.title,
      confirmDisabled: !store.canSave,
      isBusy: store.isSaving,
      onCancel: { store.send(.cancelTapped) },
      onConfirm: { store.send(.saveTapped) }
    ) {
      LirouTextField(
        label: "Monthly income",
        text: $store.incomeText.sending(\.incomeTextChanged),
        keyboard: .decimalPad
      )

      VStack(alignment: .leading, spacing: LirouSpace.sm) {
        Text("Split")
          .font(LirouType.heading)
          .foregroundStyle(LirouColor.ink)
        LirouCard {
          VStack(alignment: .leading, spacing: LirouSpace.md) {
            percentStepper(name: BudgetAllocation.needsName, percent: store.needsPercent) {
              store.send(.needsPercentChanged($0))
            }
            percentStepper(name: BudgetAllocation.wantsName, percent: store.wantsPercent) {
              store.send(.wantsPercentChanged($0))
            }
            percentStepper(name: BudgetAllocation.savingsName, percent: store.savingsPercent) {
              store.send(.savingsPercentChanged($0))
            }
          }
        }
        Text(splitFooter)
          .font(LirouType.caption)
          .foregroundStyle(store.split.total == 100 ? LirouColor.inkSoft : LirouColor.danger)
      }

      VStack(alignment: .leading, spacing: LirouSpace.sm) {
        Text("This month")
          .font(LirouType.heading)
          .foregroundStyle(LirouColor.ink)
        LirouCard {
          if let amounts = store.previewAmounts {
            VStack(alignment: .leading, spacing: LirouSpace.sm) {
              previewRow(name: BudgetAllocation.needsName, cents: amounts.needsCents)
              previewRow(name: BudgetAllocation.wantsName, cents: amounts.wantsCents)
              previewRow(name: BudgetAllocation.savingsName, cents: amounts.savingsCents)
            }
          } else {
            Text("Enter an income, and make the three percentages add up to 100.")
              .font(LirouType.body)
              .foregroundStyle(LirouColor.inkSoft)
          }
        }
        Text(store.explanation)
          .font(LirouType.caption)
          .foregroundStyle(LirouColor.inkSoft)
      }

      if let errorMessage = store.errorMessage {
        LirouInlineError(message: errorMessage)
      }
    }
  }

  private var splitFooter: String {
    let total = store.split.total
    if total == 100 {
      return "These add up to 100."
    }
    return "These add up to \(total). They need to add up to 100."
  }

  private func percentStepper(
    name: String,
    percent: Int,
    action: @escaping (Int) -> Void
  ) -> some View {
    let presentation = BudgetAllocation.presentation(for: name)
    return LirouPercentStepper(
      title: presentation.title,
      detail: presentation.detail,
      percent: percent,
      onChange: action
    )
  }

  private func previewRow(name: String, cents: Int64) -> some View {
    LirouKeyValue(
      label: BudgetAllocation.presentation(for: name).title,
      value: MoneyFormat.string(cents: cents, currencyCode: store.currencyCode)
    )
  }
}

#Preview {
  NavigationStack {
    SetupView(
      store: Store(
        initialState: SetupFeature.State(monthStart: .now, currencyCode: "USD")
      ) {
        SetupFeature()
      }
    )
  }
}

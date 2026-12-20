import ComposableArchitecture
import SwiftUI

struct AddExpenseView: View {
  @Bindable var store: StoreOf<AddExpenseFeature>

  var body: some View {
    LirouSheet(
      title: store.title,
      confirmDisabled: !store.canSave,
      isBusy: store.isSaving,
      onCancel: { store.send(.cancelTapped) },
      onConfirm: { store.send(.saveTapped) }
    ) {
      LirouTextField(
        label: "Amount",
        text: $store.amountText.sending(\.amountTextChanged),
        keyboard: .decimalPad
      )
      if store.expenseCategories.isEmpty {
        if store.didLoadCategories {
          Text("Add a category in the Categories tab first.")
            .font(LirouType.body)
            .foregroundStyle(LirouColor.inkSoft)
        }
      } else {
        LirouSelectField(
          label: "Category",
          placeholder: "Choose a category",
          options: store.expenseCategories.map(\.id),
          selection: store.selectedExpenseCategoryID ?? store.expenseCategories.first?.id,
          optionTitle: { id in
            store.expenseCategories.first { $0.id == id }?.name ?? ""
          },
          optionColor: { id in
            store.expenseCategories.first { $0.id == id }.map { ColorHex.color(from: $0.colorHex) }
          },
          onSelect: { store.send(.expenseCategorySelected($0)) }
        )
      }
      if store.cards.isEmpty {
        if store.didLoadCards {
          Text("Add a card in the Cards tab first.")
            .font(LirouType.body)
            .foregroundStyle(LirouColor.inkSoft)
        }
      } else {
        LirouSelectField(
          label: "Card",
          placeholder: "Choose a card",
          options: store.cards.map(\.id),
          selection: store.selectedCardID ?? store.cards.first?.id,
          optionTitle: { id in
            store.cards.first { $0.id == id }?.name ?? ""
          },
          optionColor: { id in
            store.cards.first { $0.id == id }.map { ColorHex.color(from: $0.colorHex) }
          },
          onSelect: { store.send(.cardSelected($0)) }
        )
      }
      LirouSelectField(
        label: "Budget",
        placeholder: "Choose a budget",
        options: store.budgets.map(\.id),
        selection: store.selectedBudgetID,
        optionTitle: { id in
          store.budgets.first { $0.id == id }.map { BudgetAllocation.presentation(for: $0.name).title } ?? ""
        },
        onSelect: { store.send(.budgetSelected($0)) }
      )
      LirouTextField(label: "Note", text: $store.note.sending(\.noteChanged))
      LirouDateField(label: "Date", date: $store.date.sending(\.dateChanged))
      if let errorMessage = store.errorMessage {
        LirouInlineError(message: errorMessage)
      }
    }
    .onAppear { store.send(.onAppear) }
  }
}

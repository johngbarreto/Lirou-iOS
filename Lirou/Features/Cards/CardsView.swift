import ComposableArchitecture
import SwiftUI

struct CardsView: View {
  @Bindable var store: StoreOf<CardsFeature>

  var body: some View {
    LirouScreen(title: "Cards", onAction: { store.send(.addTapped) }) {
      if store.cards.isEmpty {
        VStack(spacing: LirouSpace.sm) {
          if let errorMessage = store.errorMessage {
            LirouInlineError(message: errorMessage)
              .padding(.horizontal, LirouSpace.lg)
          }
          LirouEmptyState(
            icon: .card,
            title: "No cards",
            message: "Create a card such as Nubank, then choose it when you add an expense."
          )
        }
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: LirouSpace.sm) {
            if let errorMessage = store.errorMessage {
              LirouInlineError(message: errorMessage)
            }
            ForEach(store.cards) { card in
              LirouDeletableRow(
                onTap: { store.send(.editTapped(card)) },
                onDelete: { store.send(.deleteTapped(card.id)) }
              ) {
                HStack(spacing: LirouSpace.sm) {
                  Circle()
                    .fill(ColorHex.color(from: card.colorHex))
                    .frame(width: 14, height: 14)
                  Text(card.name)
                    .font(LirouType.label)
                    .foregroundStyle(LirouColor.ink)
                }
              }
            }
          }
          .padding(.horizontal, LirouSpace.lg)
          .padding(.bottom, LirouSpace.lg)
        }
      }
    }
    .sheet(item: $store.scope(\.editor, action: \.editor)) { editorStore in
      NavigationStack {
        CardEditorView(store: editorStore)
      }
    }
    .onAppear { store.send(.onAppear) }
  }
}

struct CardEditorView: View {
  @Bindable var store: StoreOf<CardsFeature.Editor>

  var body: some View {
    LirouSheet(
      title: store.title,
      isBusy: store.isSaving,
      onCancel: { store.send(.cancelTapped) },
      onConfirm: { store.send(.saveTapped) }
    ) {
      LirouTextField(label: "Bank", text: $store.name.sending(\.nameChanged))
      LirouColorField(
        label: "Color",
        color: Binding(
          get: { ColorHex.color(from: store.colorHex) },
          set: { store.send(.colorChanged(ColorHex.hex(from: $0))) }
        )
      )
      if let errorMessage = store.errorMessage {
        LirouInlineError(message: errorMessage)
      }
    }
  }
}

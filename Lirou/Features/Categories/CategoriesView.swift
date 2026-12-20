import ComposableArchitecture
import SwiftUI

struct CategoriesView: View {
  @Bindable var store: StoreOf<CategoriesFeature>

  var body: some View {
    LirouScreen(title: "Categories", onAction: { store.send(.addTapped) }) {
      if store.categories.isEmpty {
        VStack(spacing: LirouSpace.sm) {
          if let errorMessage = store.errorMessage {
            LirouInlineError(message: errorMessage)
              .padding(.horizontal, LirouSpace.lg)
          }
          LirouEmptyState(
            icon: .tag,
            title: "No categories",
            message: "Create a category such as Market, then use it when you add an expense."
          )
        }
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: LirouSpace.sm) {
            if let errorMessage = store.errorMessage {
              LirouInlineError(message: errorMessage)
            }
            ForEach(store.categories) { category in
              LirouDeletableRow(
                onTap: { store.send(.editTapped(category)) },
                onDelete: { store.send(.deleteTapped(category.id)) }
              ) {
                HStack(spacing: LirouSpace.sm) {
                  Circle()
                    .fill(ColorHex.color(from: category.colorHex))
                    .frame(width: 14, height: 14)
                  Text(category.name)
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
        CategoryEditorView(store: editorStore)
      }
    }
    .onAppear { store.send(.onAppear) }
  }
}

struct CategoryEditorView: View {
  @Bindable var store: StoreOf<CategoriesFeature.Editor>

  var body: some View {
    LirouSheet(
      title: store.title,
      isBusy: store.isSaving,
      onCancel: { store.send(.cancelTapped) },
      onConfirm: { store.send(.saveTapped) }
    ) {
      LirouTextField(label: "Name", text: $store.name.sending(\.nameChanged))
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

import ComposableArchitecture
import Foundation

@Reducer
struct CategoriesFeature {
  @ObservableState
  struct State: Equatable {
    var categories: [ExpenseCategorySummary] = []
    var errorMessage: String?
    @Presents var editor: Editor.State?
  }

  enum Action: Equatable {
    case onAppear
    case categoriesLoaded([ExpenseCategorySummary])
    case categoriesFailed(String)
    case addTapped
    case editTapped(ExpenseCategorySummary)
    case deleteTapped(UUID)
    case deleteFailed(String)
    case editor(PresentationAction<Editor.Action>)
  }

  @Dependency(\.persistenceClient) var persistenceClient

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        return loadCategories()

      case let .categoriesLoaded(categories):
        state.categories = categories
        state.errorMessage = nil
        return .none

      case let .categoriesFailed(message):
        state.errorMessage = message
        return .none

      case .addTapped:
        state.editor = Editor.State(name: "", colorHex: ColorHex.default)
        return .none

      case let .editTapped(category):
        state.editor = Editor.State(
          id: category.id,
          name: category.name,
          colorHex: category.colorHex
        )
        return .none

      case let .deleteTapped(id):
        return .run { [persistenceClient] send in
          do {
            try await persistenceClient.deleteExpenseCategory(id)
            let categories = try await persistenceClient.fetchExpenseCategories()
            await send(.categoriesLoaded(categories))
          } catch {
            await send(.deleteFailed(error.localizedDescription))
          }
        }

      case let .deleteFailed(message):
        state.errorMessage = message
        return .none

      case .editor(.presented(.delegate(.saved))):
        state.editor = nil
        return loadCategories()

      case .editor(.presented(.delegate(.cancelled))):
        state.editor = nil
        return .none

      case .editor:
        return .none
      }
    }
    .ifLet(\.$editor, action: \.editor) {
      Editor()
    }
  }

  private func loadCategories() -> Effect<Action> {
    .run { [persistenceClient] send in
      do {
        let categories = try await persistenceClient.fetchExpenseCategories()
        await send(.categoriesLoaded(categories))
      } catch {
        await send(.categoriesFailed(error.localizedDescription))
      }
    }
  }
}

extension CategoriesFeature {
  @Reducer
  struct Editor {
    @ObservableState
    struct State: Equatable {
      var id: UUID? = nil
      var name: String
      var colorHex: String
      var errorMessage: String?
      var isSaving = false

      var title: String { id == nil ? "New category" : "Edit category" }
    }

    enum Action: Equatable {
      case nameChanged(String)
      case colorChanged(String)
      case saveTapped
      case cancelTapped
      case saveFailed(String)
      case delegate(Delegate)

      enum Delegate: Equatable {
        case saved
        case cancelled
      }
    }

    @Dependency(\.persistenceClient) var persistenceClient

    var body: some ReducerOf<Self> {
      Reduce { state, action in
        switch action {
        case let .nameChanged(name):
          state.name = name
          return .none

        case let .colorChanged(colorHex):
          state.colorHex = colorHex
          return .none

        case .saveTapped:
          guard !state.isSaving else { return .none }
          let name = state.name.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !name.isEmpty else {
            state.errorMessage = "Enter a category name."
            return .none
          }
          state.isSaving = true
          state.errorMessage = nil
          let request = SaveExpenseCategoryRequest(
            id: state.id,
            name: name,
            colorHex: state.colorHex
          )
          return .run { [persistenceClient] send in
            do {
              _ = try await persistenceClient.saveExpenseCategory(request)
              await send(.delegate(.saved))
            } catch {
              await send(.saveFailed(error.localizedDescription))
            }
          }

        case .cancelTapped:
          return .send(.delegate(.cancelled))

        case let .saveFailed(message):
          state.isSaving = false
          state.errorMessage = message
          return .none

        case .delegate:
          return .none
        }
      }
    }
  }
}

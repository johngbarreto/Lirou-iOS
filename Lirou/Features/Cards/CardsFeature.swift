import ComposableArchitecture
import Foundation

@Reducer
struct CardsFeature {
  @ObservableState
  struct State: Equatable {
    var cards: [ExpenseCardSummary] = []
    var errorMessage: String?
    @Presents var editor: Editor.State?
  }

  enum Action: Equatable {
    case onAppear
    case cardsLoaded([ExpenseCardSummary])
    case cardsFailed(String)
    case addTapped
    case editTapped(ExpenseCardSummary)
    case deleteTapped(UUID)
    case deleteFailed(String)
    case editor(PresentationAction<Editor.Action>)
  }

  @Dependency(\.persistenceClient) var persistenceClient

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        return loadCards()

      case let .cardsLoaded(cards):
        state.cards = cards
        state.errorMessage = nil
        return .none

      case let .cardsFailed(message):
        state.errorMessage = message
        return .none

      case .addTapped:
        state.editor = Editor.State(name: "", colorHex: ColorHex.default)
        return .none

      case let .editTapped(card):
        state.editor = Editor.State(id: card.id, name: card.name, colorHex: card.colorHex)
        return .none

      case let .deleteTapped(id):
        return .run { [persistenceClient] send in
          do {
            try await persistenceClient.deleteExpenseCard(id)
            let cards = try await persistenceClient.fetchExpenseCards()
            await send(.cardsLoaded(cards))
          } catch {
            await send(.deleteFailed(error.localizedDescription))
          }
        }

      case let .deleteFailed(message):
        state.errorMessage = message
        return .none

      case .editor(.presented(.delegate(.saved))):
        state.editor = nil
        return loadCards()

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

  private func loadCards() -> Effect<Action> {
    .run { [persistenceClient] send in
      do {
        let cards = try await persistenceClient.fetchExpenseCards()
        await send(.cardsLoaded(cards))
      } catch {
        await send(.cardsFailed(error.localizedDescription))
      }
    }
  }
}

extension CardsFeature {
  @Reducer
  struct Editor {
    @ObservableState
    struct State: Equatable {
      var id: UUID? = nil
      var name: String
      var colorHex: String
      var errorMessage: String?
      var isSaving = false

      var title: String { id == nil ? "New card" : "Edit card" }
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
            state.errorMessage = "Enter a card name."
            return .none
          }
          state.isSaving = true
          state.errorMessage = nil
          let request = SaveExpenseCardRequest(id: state.id, name: name, colorHex: state.colorHex)
          return .run { [persistenceClient] send in
            do {
              _ = try await persistenceClient.saveExpenseCard(request)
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

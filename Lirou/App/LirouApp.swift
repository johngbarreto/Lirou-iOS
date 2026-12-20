import ComposableArchitecture
import SwiftData
import SwiftUI

@main
struct LirouApp: App {
  private let modelContainer: ModelContainer
  @State private var store: StoreOf<AppFeature>

  init() {
    LirouFonts.registerIfNeeded()
    let container = Self.makeModelContainer()
    self.modelContainer = container
    _store = State(
      initialValue: Store(initialState: AppFeature.State()) {
        AppFeature()
      } withDependencies: {
        $0.persistenceClient = .live(container: container)
        $0.audioRecorderClient = .live()
        $0.speechRecognizerClient = .live()
      }
    )
  }

  var body: some Scene {
    WindowGroup {
      AppView(store: store)
    }
    .modelContainer(modelContainer)
  }

  private static func makeModelContainer() -> ModelContainer {
    let schema = Schema([
      MonthlyBudget.self,
      BudgetCategory.self,
      ExpenseCategory.self,
      ExpenseCard.self,
      Expense.self,
    ])
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

    do {
      return try ModelContainer(for: schema, configurations: [configuration])
    } catch {
      // Greenfield learning app: wipe incompatible store and recreate.
      let url = configuration.url
      try? FileManager.default.removeItem(at: url)
      do {
        return try ModelContainer(for: schema, configurations: [configuration])
      } catch {
        fatalError("Could not create ModelContainer: \(error)")
      }
    }
  }
}

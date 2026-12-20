import ComposableArchitecture
import SwiftUI

struct HomeView: View {
  @Bindable var store: StoreOf<HomeFeature>

  var body: some View {
    LirouScreen(title: "Home", onAction: addAction) {
      switch store.phase {
      case .loading:
        LirouProgress()
      case .empty:
        LirouEmptyState(
          icon: .calendar,
          title: "No budget for this month",
          message: "Set your income and how it splits across Essentials, Extras, and Savings.",
          actionTitle: "Set up this month",
          action: { store.send(.setupButtonTapped) }
        )
      case let .loaded(budget):
        loadedState(budget)
      case let .failed(message):
        LirouEmptyState(
          icon: .warning,
          title: "Couldn't load budget",
          message: message
        )
      }
    }
    .sheet(item: $store.scope(\.addExpense, action: \.addExpense)) { addExpenseStore in
      NavigationStack {
        AddExpenseView(store: addExpenseStore)
      }
    }
    .sheet(item: $store.scope(\.setup, action: \.setup)) { setupStore in
      NavigationStack {
        SetupView(store: setupStore)
      }
    }
    .navigationDestination(item: $store.scope(state: \.budgetDetail, action: \.budgetDetail)) { detailStore in
      BudgetDetailView(store: detailStore)
    }
    .onAppear { store.send(.onAppear) }
  }

  private var addAction: (() -> Void)? {
    guard case .loaded = store.phase else { return nil }
    return { store.send(.addExpenseButtonTapped(nil)) }
  }

  private func loadedState(_ budget: MonthlyBudgetSummary) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: LirouSpace.sm) {
        Text("Budgets")
          .font(LirouType.heading)
          .foregroundStyle(LirouColor.ink)
        Text("Essentials, Extras, and Savings. This is how much is left.")
          .font(LirouType.body)
          .foregroundStyle(LirouColor.inkSoft)
        ForEach(budget.categories) { category in
          CategoryCardView(
            category: category,
            currencyCode: budget.currencyCode,
            expenses: store.expenses.filter { $0.categoryID == category.id },
            showsChart: store.chartCategoryIDs.contains(category.id),
            onToggleChart: { store.send(.chartToggled(category.id)) },
            onOpen: { store.send(.budgetTapped(category)) },
            onAdd: { store.send(.addExpenseButtonTapped(category.id)) }
          )
        }
        if let expensesError = store.expensesError {
          LirouInlineError(message: expensesError)
        }
      }
      .padding(.horizontal, LirouSpace.lg)
      .padding(.bottom, LirouSpace.lg)
    }
  }
}

extension MonthlyBudgetSummary {
  static let preview = MonthlyBudgetSummary(
    id: UUID(uuidString: "A1B2C3D4-E5F6-4789-A012-3456789ABCDE")!,
    monthStart: Date(timeIntervalSince1970: 1_786_348_800),
    incomeCents: 300_000,
    needsPercent: 50,
    wantsPercent: 30,
    savingsPercent: 20,
    currencyCode: "USD",
    categories: [
      BudgetCategorySummary(
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        name: BudgetAllocation.needsName,
        allocatedCents: 150_000,
        sortOrder: 0,
        spentCents: 40_000
      ),
      BudgetCategorySummary(
        id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
        name: BudgetAllocation.wantsName,
        allocatedCents: 90_000,
        sortOrder: 1,
        spentCents: 25_000
      ),
      BudgetCategorySummary(
        id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
        name: BudgetAllocation.savingsName,
        allocatedCents: 60_000,
        sortOrder: 2,
        spentCents: 10_000
      ),
    ]
  )
}

#Preview {
  NavigationStack {
    HomeView(
      store: Store(initialState: HomeFeature.State()) {
        HomeFeature()
      } withDependencies: {
        $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
        $0.persistenceClient.fetchBudgetForMonth = { _ in .preview }
        $0.persistenceClient.fetchExpenses = { _ in [] }
      }
    )
  }
}

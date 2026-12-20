import ComposableArchitecture
import Foundation
import XCTest

@testable import Lirou

@MainActor
final class HomeFeatureTests: XCTestCase {
  func testLoadSortsCategories() async {
    let unsorted = Self.summary(categories: [
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 10_000),
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 40_000),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 25_000),
    ])

    let store = TestStore(initialState: HomeFeature.State()) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
      $0.persistenceClient.fetchBudgetForMonth = { _ in unsorted }
      $0.persistenceClient.fetchExpenses = { _ in [] }
    }

    await store.send(.onAppear)
    await store.receive(.budgetLoaded(unsorted)) {
      $0.phase = .loaded(
        Self.summary(categories: [
          Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 40_000),
          Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 25_000),
          Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 10_000),
        ])
      )
    }
    await store.receive(.expensesLoaded([]))
  }

  func testCreateMonthStoresSummary() async {
    let now = Date(timeIntervalSince1970: 1_786_348_800)
    let created = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 0),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    var captured: CreateMonthlyBudgetRequest?
    let store = TestStore(initialState: HomeFeature.State(phase: .empty)) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = now
      $0.locale = Locale(identifier: "en_US")
      $0.persistenceClient.createMonthlyBudget = { request in
        captured = request
        return created
      }
      $0.persistenceClient.fetchBudgetForMonth = { _ in created }
      $0.persistenceClient.fetchExpenses = { _ in [] }
    }

    await store.send(.setupButtonTapped) {
      $0.setup = SetupFeature.State(monthStart: now, currencyCode: "USD")
    }
    await store.send(.setup(.presented(.incomeTextChanged("3000")))) {
      $0.setup?.incomeText = "3000"
      $0.setup?.incomeCents = 300_000
    }
    await store.send(.setup(.presented(.saveTapped))) {
      $0.setup?.isSaving = true
    }
    await store.receive(.setup(.presented(.delegate(.saved)))) {
      $0.setup = nil
    }
    await store.receive(.budgetLoaded(created)) {
      $0.phase = .loaded(created)
    }
    await store.receive(.expensesLoaded([]))

    XCTAssertEqual(
      captured,
      CreateMonthlyBudgetRequest(
        monthStart: now,
        incomeCents: 300_000,
        needsPercent: 50,
        wantsPercent: 30,
        savingsPercent: 20,
        currencyCode: "USD"
      )
    )
  }

  func testSavingExpenseReloadsList() async {
    let now = Date(timeIntervalSince1970: 1_786_348_800)
    let needsID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    let wantsID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    let budget = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 0),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let reloaded = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 1_250),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 4_000),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let older = Self.expense(
      categoryID: needsID,
      amountCents: 1_250,
      date: now,
      note: "Groceries"
    )
    let newer = Self.expense(
      categoryID: wantsID,
      amountCents: 4_000,
      date: now.addingTimeInterval(86_400),
      note: "Dinner"
    )
    let marketID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
    let cardID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!
    var captured: AddExpenseRequest?
    var state = HomeFeature.State(phase: .loaded(budget))
    state.addExpense = AddExpenseFeature.State(budget: budget, now: now)
    state.addExpense?.amountText = "12.50"
    state.addExpense?.note = "Groceries"
    state.addExpense?.didLoadCategories = true
    state.addExpense?.didLoadCards = true
    state.addExpense?.expenseCategories = [
      ExpenseCategorySummary(id: marketID, name: "Market", colorHex: "#34C759", sortOrder: 0)
    ]
    state.addExpense?.cards = [
      ExpenseCardSummary(id: cardID, name: "Nubank", colorHex: "#820AD1", sortOrder: 0)
    ]
    state.addExpense?.selectedExpenseCategoryID = marketID
    state.addExpense?.selectedCardID = cardID

    let store = TestStore(initialState: state) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = now
      $0.locale = Locale(identifier: "en_US")
      $0.persistenceClient.addExpense = { request in
        captured = request
        return older
      }
      $0.persistenceClient.fetchBudgetForMonth = { _ in reloaded }
      $0.persistenceClient.fetchExpenses = { categoryID in
        if categoryID == needsID { return [older] }
        if categoryID == wantsID { return [newer] }
        return []
      }
    }

    await store.send(.addExpense(.presented(.saveTapped))) {
      $0.addExpense?.isSaving = true
    }
    await store.receive(.addExpense(.presented(.delegate(.saved)))) {
      $0.addExpense = nil
    }
    await store.receive(.budgetLoaded(reloaded)) {
      $0.phase = .loaded(reloaded)
    }
    await store.receive(.expensesLoaded([newer, older])) {
      $0.expenses = [newer, older]
    }

    XCTAssertEqual(
      captured,
      AddExpenseRequest(
        budgetCategoryID: needsID,
        expenseCategoryID: marketID,
        cardID: cardID,
        amountCents: 1_250,
        date: now,
        note: "Groceries",
        source: .manual
      )
    )
  }

  func testEditingExpenseUpdatesAndReloads() async {
    let now = Date(timeIntervalSince1970: 1_786_348_800)
    let locale = Locale(identifier: "en_US")
    let needsID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    let wantsID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    let marketID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
    let cardID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!
    let expenseID = UUID(uuidString: "66666666-6666-6666-6666-666666666666")!
    let budget = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 1_250),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let reloaded = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 0),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 4_000),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let existing = ExpenseSummary(
      id: expenseID,
      categoryID: needsID,
      amountCents: 1_250,
      date: now,
      note: "Groceries",
      source: .manual,
      transcript: nil,
      createdAt: now,
      expenseCategoryID: marketID,
      expenseCategoryName: "Market",
      colorHex: "#34C759",
      cardID: cardID,
      cardName: "Nubank",
      cardColorHex: "#820AD1"
    )
    let updated = ExpenseSummary(
      id: expenseID,
      categoryID: wantsID,
      amountCents: 4_000,
      date: now,
      note: "Dinner",
      source: .manual,
      transcript: nil,
      createdAt: now,
      expenseCategoryID: marketID,
      expenseCategoryName: "Market",
      colorHex: "#34C759",
      cardID: cardID,
      cardName: "Nubank",
      cardColorHex: "#820AD1"
    )
    let needs = budget.categories[0]
    var state = HomeFeature.State(phase: .loaded(budget))
    state.expenses = [existing]
    var captured: UpdateExpenseRequest?
    let store = TestStore(initialState: state) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = now
      $0.locale = locale
      $0.persistenceClient.updateExpense = { request in
        captured = request
        return updated
      }
      $0.persistenceClient.fetchBudgetForMonth = { _ in reloaded }
      $0.persistenceClient.fetchExpenses = { categoryID in
        categoryID == wantsID ? [updated] : []
      }
    }

    await store.send(.budgetTapped(needs)) {
      $0.budgetDetail = BudgetDetailFeature.State(
        budget: budget,
        category: needs,
        expenses: [existing]
      )
    }
    await store.send(.budgetDetail(.presented(.expenseTapped(existing)))) {
      $0.budgetDetail?.addExpense = AddExpenseFeature.State(
        budget: budget,
        expense: existing,
        locale: locale
      )
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.expenseCategoriesLoaded([
      ExpenseCategorySummary(id: marketID, name: "Market", colorHex: "#34C759", sortOrder: 0)
    ])))))) {
      $0.budgetDetail?.addExpense?.expenseCategories = [
        ExpenseCategorySummary(id: marketID, name: "Market", colorHex: "#34C759", sortOrder: 0)
      ]
      $0.budgetDetail?.addExpense?.didLoadCategories = true
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.cardsLoaded([
      ExpenseCardSummary(id: cardID, name: "Nubank", colorHex: "#820AD1", sortOrder: 0)
    ])))))) {
      $0.budgetDetail?.addExpense?.cards = [
        ExpenseCardSummary(id: cardID, name: "Nubank", colorHex: "#820AD1", sortOrder: 0)
      ]
      $0.budgetDetail?.addExpense?.didLoadCards = true
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.amountTextChanged("40")))))) {
      $0.budgetDetail?.addExpense?.amountText = "40"
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.noteChanged("Dinner")))))) {
      $0.budgetDetail?.addExpense?.note = "Dinner"
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.budgetSelected(wantsID)))))) {
      $0.budgetDetail?.addExpense?.selectedBudgetID = wantsID
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.saveTapped))))) {
      $0.budgetDetail?.addExpense?.isSaving = true
    }
    await store.receive(.budgetDetail(.presented(.addExpense(.presented(.delegate(.saved)))))) {
      $0.budgetDetail?.addExpense = nil
    }
    await store.receive(.budgetDetail(.presented(.delegate(.expensesChanged))))
    await store.receive(.budgetLoaded(reloaded)) {
      $0.phase = .loaded(reloaded)
      $0.budgetDetail?.budget = reloaded
      $0.budgetDetail?.category = reloaded.categories[0]
    }
    await store.receive(.expensesLoaded([updated])) {
      $0.expenses = [updated]
      $0.budgetDetail?.expenses = []
    }

    XCTAssertEqual(
      captured,
      UpdateExpenseRequest(
        id: expenseID,
        budgetCategoryID: wantsID,
        expenseCategoryID: marketID,
        cardID: cardID,
        amountCents: 4_000,
        date: now,
        note: "Dinner"
      )
    )
  }

  func testFailedUpdateLeavesSheetOpen() async {
    let now = Date(timeIntervalSince1970: 1_786_348_800)
    let locale = Locale(identifier: "en_US")
    let needsID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    let marketID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
    let cardID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!
    let existing = ExpenseSummary(
      id: UUID(uuidString: "66666666-6666-6666-6666-666666666666")!,
      categoryID: needsID,
      amountCents: 1_250,
      date: now,
      note: "Groceries",
      source: .manual,
      transcript: nil,
      createdAt: now,
      expenseCategoryID: marketID,
      cardID: cardID
    )
    let budget = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 1_250),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let needs = budget.categories[0]
    var state = HomeFeature.State(phase: .loaded(budget))
    state.expenses = [existing]
    let store = TestStore(initialState: state) {
      HomeFeature()
    } withDependencies: {
      $0.locale = locale
      $0.persistenceClient.updateExpense = { _ in
        throw SaveFailure()
      }
    }

    await store.send(.budgetTapped(needs)) {
      $0.budgetDetail = BudgetDetailFeature.State(
        budget: budget,
        category: needs,
        expenses: [existing]
      )
    }
    await store.send(.budgetDetail(.presented(.expenseTapped(existing)))) {
      $0.budgetDetail?.addExpense = AddExpenseFeature.State(
        budget: budget,
        expense: existing,
        locale: locale
      )
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.expenseCategoriesLoaded([
      ExpenseCategorySummary(id: marketID, name: "Market", colorHex: "#34C759", sortOrder: 0)
    ])))))) {
      $0.budgetDetail?.addExpense?.expenseCategories = [
        ExpenseCategorySummary(id: marketID, name: "Market", colorHex: "#34C759", sortOrder: 0)
      ]
      $0.budgetDetail?.addExpense?.didLoadCategories = true
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.cardsLoaded([
      ExpenseCardSummary(id: cardID, name: "Nubank", colorHex: "#820AD1", sortOrder: 0)
    ])))))) {
      $0.budgetDetail?.addExpense?.cards = [
        ExpenseCardSummary(id: cardID, name: "Nubank", colorHex: "#820AD1", sortOrder: 0)
      ]
      $0.budgetDetail?.addExpense?.didLoadCards = true
    }
    await store.send(.budgetDetail(.presented(.addExpense(.presented(.saveTapped))))) {
      $0.budgetDetail?.addExpense?.isSaving = true
    }
    await store.receive(.budgetDetail(.presented(.addExpense(.presented(.saveFailed("Could not save the expense.")))))) {
      $0.budgetDetail?.addExpense?.isSaving = false
      $0.budgetDetail?.addExpense?.errorMessage = "Could not save the expense."
    }
    XCTAssertNotNil(store.state.budgetDetail?.addExpense)
  }

  func testFailedSaveLeavesSheetOpen() async {
    let now = Date(timeIntervalSince1970: 1_786_348_800)
    let marketID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
    let cardID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!
    let budget = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 0),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    var state = HomeFeature.State(phase: .loaded(budget))
    state.addExpense = AddExpenseFeature.State(budget: budget, now: now)
    state.addExpense?.amountText = "12.50"
    state.addExpense?.didLoadCategories = true
    state.addExpense?.didLoadCards = true
    state.addExpense?.expenseCategories = [
      ExpenseCategorySummary(id: marketID, name: "Market", colorHex: "#34C759", sortOrder: 0)
    ]
    state.addExpense?.cards = [
      ExpenseCardSummary(id: cardID, name: "Nubank", colorHex: "#820AD1", sortOrder: 0)
    ]
    state.addExpense?.selectedExpenseCategoryID = marketID
    state.addExpense?.selectedCardID = cardID

    let store = TestStore(initialState: state) {
      HomeFeature()
    } withDependencies: {
      $0.locale = Locale(identifier: "en_US")
      $0.persistenceClient.addExpense = { _ in
        throw SaveFailure()
      }
    }

    await store.send(.addExpense(.presented(.saveTapped))) {
      $0.addExpense?.isSaving = true
    }
    await store.receive(.addExpense(.presented(.saveFailed("Could not save the expense.")))) {
      $0.addExpense?.isSaving = false
      $0.addExpense?.errorMessage = "Could not save the expense."
    }
    XCTAssertNotNil(store.state.addExpense)
  }

  func testDeletingExpenseReloadsBudget() async {
    let now = Date(timeIntervalSince1970: 1_786_348_800)
    let expenseID = UUID(uuidString: "66666666-6666-6666-6666-666666666666")!
    let budget = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 1_250),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let reloaded = Self.summary(categories: [
      Self.category(name: "Needs", sortOrder: 0, allocatedCents: 150_000, spentCents: 0),
      Self.category(name: "Wants", sortOrder: 1, allocatedCents: 90_000, spentCents: 0),
      Self.category(name: "Savings", sortOrder: 2, allocatedCents: 60_000, spentCents: 0),
    ])
    let expense = ExpenseSummary(
      id: expenseID,
      categoryID: budget.categories[0].id,
      amountCents: 1_250,
      date: now,
      note: "Groceries",
      source: .manual,
      transcript: nil,
      createdAt: now
    )
    var deletedID: UUID?
    var state = HomeFeature.State(phase: .loaded(budget))
    state.expenses = [expense]
    let store = TestStore(initialState: state) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = now
      $0.persistenceClient.deleteExpense = { id in
        deletedID = id
      }
      $0.persistenceClient.fetchBudgetForMonth = { _ in reloaded }
      $0.persistenceClient.fetchExpenses = { _ in [] }
    }

    let needs = budget.categories[0]
    await store.send(.budgetTapped(needs)) {
      $0.budgetDetail = BudgetDetailFeature.State(
        budget: budget,
        category: needs,
        expenses: [expense]
      )
    }
    await store.send(.budgetDetail(.presented(.deleteExpenseTapped(expenseID))))
    await store.receive(.budgetDetail(.presented(.delegate(.expensesChanged))))
    await store.receive(.budgetLoaded(reloaded)) {
      $0.phase = .loaded(reloaded)
      $0.budgetDetail?.budget = reloaded
      $0.budgetDetail?.category = reloaded.categories[0]
    }
    await store.receive(.expensesLoaded([])) {
      $0.expenses = []
      $0.budgetDetail?.expenses = []
    }
    XCTAssertEqual(deletedID, expenseID)
  }

  func testMissingBudgetShowsEmpty() async {
    let store = TestStore(initialState: HomeFeature.State()) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
      $0.persistenceClient.fetchBudgetForMonth = { _ in nil }
    }

    await store.send(.onAppear)
    await store.receive(.budgetLoaded(nil)) {
      $0.phase = .empty
    }
  }

  func testFailedFetchShowsMessage() async {
    let store = TestStore(initialState: HomeFeature.State()) {
      HomeFeature()
    } withDependencies: {
      $0.date.now = Date(timeIntervalSince1970: 1_786_348_800)
      $0.persistenceClient.fetchBudgetForMonth = { _ in
        throw HomeLoadFailure()
      }
    }

    await store.send(.onAppear)
    await store.receive(.budgetFailed("Could not read the budget.")) {
      $0.phase = .failed("Could not read the budget.")
    }
  }

  private static func summary(categories: [BudgetCategorySummary]) -> MonthlyBudgetSummary {
    MonthlyBudgetSummary(
      id: UUID(uuidString: "A1B2C3D4-E5F6-4789-A012-3456789ABCDE")!,
      monthStart: Date(timeIntervalSince1970: 1_786_348_800),
      incomeCents: 300_000,
      needsPercent: 50,
      wantsPercent: 30,
      savingsPercent: 20,
      currencyCode: "USD",
      categories: categories
    )
  }

  func testChartToggleTracksCategory() async {
    let categoryID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    let store = TestStore(initialState: HomeFeature.State()) {
      HomeFeature()
    }

    await store.send(.chartToggled(categoryID)) {
      $0.chartCategoryIDs = [categoryID]
    }
    await store.send(.chartToggled(categoryID)) {
      $0.chartCategoryIDs = []
    }
  }

  private static func category(
    name: String,
    sortOrder: Int,
    allocatedCents: Int64,
    spentCents: Int64
  ) -> BudgetCategorySummary {
    let id =
      switch sortOrder {
      case 0: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
      case 1: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
      default: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
      }
    return BudgetCategorySummary(
      id: id,
      name: name,
      allocatedCents: allocatedCents,
      sortOrder: sortOrder,
      spentCents: spentCents
    )
  }

  private static func expense(
    categoryID: UUID,
    amountCents: Int64,
    date: Date,
    note: String
  ) -> ExpenseSummary {
    ExpenseSummary(
      id: UUID(),
      categoryID: categoryID,
      amountCents: amountCents,
      date: date,
      note: note,
      source: .manual,
      transcript: nil,
      createdAt: date
    )
  }
}

private struct SaveFailure: Error, LocalizedError {
  var errorDescription: String? { "Could not save the expense." }
}

private struct HomeLoadFailure: Error, LocalizedError {
  var errorDescription: String? { "Could not read the budget." }
}

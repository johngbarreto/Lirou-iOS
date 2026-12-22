import ComposableArchitecture
import SwiftUI

struct BudgetDetailView: View {
  @Bindable var store: StoreOf<BudgetDetailFeature>
  @Environment(\.dismiss) private var dismiss
  @Environment(\.lirouTabBarHeight) private var tabBarHeight

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        LirouIconButton(icon: .back, action: { dismiss() })
        Spacer()
        LirouIconButton(icon: .plus) { store.send(.addExpenseButtonTapped) }
      }
      .padding(.horizontal, LirouSpace.lg)
      .padding(.top, LirouSpace.sm)
      ScrollView {
        VStack(alignment: .leading, spacing: LirouSpace.lg) {
          VStack(alignment: .leading, spacing: LirouSpace.xs) {
            Text(store.title)
              .font(LirouType.title)
              .foregroundStyle(LirouColor.ink)
            LirouAmount(cents: store.category.remainingCents, currencyCode: store.budget.currencyCode)
            Text("Left this month")
              .font(LirouType.caption)
              .foregroundStyle(LirouColor.inkSoft)
            Text(spentOfAllocated)
              .font(LirouType.caption)
              .foregroundStyle(LirouColor.inkSoft)
          }
          VStack(alignment: .leading, spacing: LirouSpace.sm) {
            Text("Expenses")
              .font(LirouType.heading)
              .foregroundStyle(LirouColor.ink)
            Text("Purchases logged in this budget. Swipe a row to delete it.")
              .font(LirouType.caption)
              .foregroundStyle(LirouColor.inkSoft)
            if let expensesError = store.expensesError {
              LirouInlineError(message: expensesError)
            }
            if store.expenses.isEmpty {
              Text("No expenses yet")
                .font(LirouType.body)
                .foregroundStyle(LirouColor.inkSoft)
            }
            ForEach(store.expenses) { expense in
              LirouDeletableRow(
                onTap: { store.send(.expenseTapped(expense)) },
                onDelete: { store.send(.deleteExpenseTapped(expense.id)) }
              ) {
                expenseRow(expense)
              }
            }
          }
        }
        .padding(.horizontal, LirouSpace.lg)
        .padding(.bottom, LirouSpace.lg)
      }
      .padding(.bottom, tabBarHeight)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(LirouColor.paper)
    .toolbar(.hidden, for: .navigationBar)
    .sheet(item: $store.scope(\.addExpense, action: \.addExpense)) { addExpenseStore in
      NavigationStack {
        AddExpenseView(store: addExpenseStore)
      }
    }
  }

  private func expenseRow(_ expense: ExpenseSummary) -> some View {
    VStack(alignment: .leading, spacing: LirouSpace.xxs) {
      Text(MoneyFormat.string(cents: expense.amountCents, currencyCode: store.budget.currencyCode))
        .font(LirouType.heading)
        .foregroundStyle(LirouColor.ink)
      Text(expense.expenseCategoryName ?? "Uncategorized")
        .font(LirouType.body)
        .foregroundStyle(LirouColor.ink)
      if let cardName = expense.cardName {
        HStack(spacing: LirouSpace.xs) {
          if let cardColorHex = expense.cardColorHex {
            Circle()
              .fill(ColorHex.color(from: cardColorHex))
              .frame(width: 8, height: 8)
          }
          Text(cardName)
        }
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
      }
      if !expense.note.isEmpty {
        Text(expense.note)
          .font(LirouType.body)
          .foregroundStyle(LirouColor.ink)
      }
      Text(expense.date.formatted(date: .abbreviated, time: .omitted))
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
    }
  }

  private var spentOfAllocated: String {
    let spent = MoneyFormat.string(cents: store.category.spentCents, currencyCode: store.budget.currencyCode)
    let allocated = MoneyFormat.string(cents: store.category.allocatedCents, currencyCode: store.budget.currencyCode)
    return "Spent \(spent) of \(allocated)"
  }
}

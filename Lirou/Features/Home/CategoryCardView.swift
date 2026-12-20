import SwiftUI

struct CategoryCardView: View {
  let category: BudgetCategorySummary
  let currencyCode: String
  let expenses: [ExpenseSummary]
  let showsChart: Bool
  let onToggleChart: () -> Void
  let onOpen: () -> Void
  let onAdd: () -> Void

  private var presentation: BudgetAllocation.CategoryPresentation {
    BudgetAllocation.presentation(for: category.name)
  }

  var body: some View {
    LirouCard {
      VStack(alignment: .leading, spacing: LirouSpace.sm) {
        HStack(alignment: .top, spacing: LirouSpace.sm) {
          Button(action: onOpen) {
            VStack(alignment: .leading, spacing: LirouSpace.xs) {
              Text("Budget")
                .font(LirouType.micro)
                .foregroundStyle(LirouColor.leaf)
              Text(presentation.title)
                .font(LirouType.heading)
                .foregroundStyle(LirouColor.ink)
              if !presentation.detail.isEmpty {
                Text(presentation.detail)
                  .font(LirouType.caption)
                  .foregroundStyle(LirouColor.inkSoft)
              }
              LirouAmount(cents: category.remainingCents, currencyCode: currencyCode)
              Text("Left this month")
                .font(LirouType.caption)
                .foregroundStyle(LirouColor.inkSoft)
              Text(spentOfAllocated)
                .font(LirouType.caption)
                .foregroundStyle(LirouColor.inkSoft)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
          }
          .buttonStyle(.plain)
          LirouIconButton(icon: .chart, action: onToggleChart)
            .accessibilityLabel(showsChart ? "Hide chart" : "Show chart")
        }
        if showsChart {
          chart
        }
        LirouButton(title: presentation.actionTitle, role: .secondary, action: onAdd)
      }
    }
    .animation(.default, value: showsChart)
  }

  @ViewBuilder
  private var chart: some View {
    if slices.isEmpty {
      Text("No expenses to chart yet")
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
    } else {
      VStack(alignment: .leading, spacing: 8) {
        GlassPieChart(slices: laidOutSlices)
          .frame(height: 180)
          .accessibilityLabel(chartSummary)
        ForEach(slices) { slice in
          HStack(spacing: 8) {
            Circle()
              .fill(slice.legendColor)
              .frame(width: 8, height: 8)
            Text(slice.label)
            Spacer()
            Text(MoneyFormat.string(cents: slice.cents, currencyCode: currencyCode))
          }
          .font(LirouType.caption)
          .foregroundStyle(LirouColor.inkSoft)
        }
      }
    }
  }

  private struct PieSlice: Identifiable {
    let id: String
    let label: String
    let cents: Int64
    let colorHex: String?

    var legendColor: Color {
      guard let colorHex else { return Color(.systemGray4) }
      return ColorHex.color(from: colorHex)
    }
  }

  fileprivate struct LaidOutSlice: Identifiable {
    let id: String
    let startAngle: Angle
    let endAngle: Angle
    let colorHex: String?
  }

  private var slices: [PieSlice] {
    var slices = expenses.compactMap { expense -> PieSlice? in
      guard expense.amountCents > 0 else { return nil }
      return PieSlice(
        id: expense.id.uuidString,
        label: expense.expenseCategoryName ?? "Uncategorized",
        cents: expense.amountCents,
        colorHex: expense.colorHex
      )
    }
    if category.remainingCents > 0 {
      slices.append(PieSlice(id: "left", label: "Left", cents: category.remainingCents, colorHex: nil))
    }
    return slices
  }

  private var laidOutSlices: [LaidOutSlice] {
    let total = slices.reduce(Int64(0)) { $0 + $1.cents }
    guard total > 0 else { return [] }
    var cursor = -90.0
    return slices.map { slice in
      let sweep = Double(slice.cents) / Double(total) * 360
      let start = cursor
      cursor += sweep
      return LaidOutSlice(
        id: slice.id,
        startAngle: .degrees(start),
        endAngle: .degrees(cursor),
        colorHex: slice.colorHex
      )
    }
  }

  private var chartSummary: String {
    let total = expenses.reduce(Int64(0)) { $0 + $1.amountCents }
    let amount = MoneyFormat.string(cents: total, currencyCode: currencyCode)
    return "\(expenses.count) expenses totaling \(amount)"
  }

  private var spentOfAllocated: String {
    let spent = MoneyFormat.string(cents: category.spentCents, currencyCode: currencyCode)
    let allocated = MoneyFormat.string(cents: category.allocatedCents, currencyCode: currencyCode)
    return "Spent \(spent) of \(allocated)"
  }
}

private struct GlassPieChart: View {
  let slices: [CategoryCardView.LaidOutSlice]

  var body: some View {
    ZStack {
      ForEach(slices) { slice in
        let wedge = PieWedge(startAngle: slice.startAngle, endAngle: slice.endAngle)
        wedge
          .fill(.clear)
          .glassEffect(glass(for: slice), in: wedge)
      }
    }
    .aspectRatio(1, contentMode: .fit)
  }

  private func glass(for slice: CategoryCardView.LaidOutSlice) -> Glass {
    guard let colorHex = slice.colorHex else { return .regular }
    return .regular.tint(ColorHex.color(from: colorHex))
  }
}

private struct PieWedge: Shape {
  var startAngle: Angle
  var endAngle: Angle

  func path(in rect: CGRect) -> Path {
    let sweep = endAngle.degrees - startAngle.degrees
    if sweep >= 359.9 {
      return Circle().path(in: rect)
    }
    let center = CGPoint(x: rect.midX, y: rect.midY)
    let radius = min(rect.width, rect.height) / 2
    var path = Path()
    path.move(to: center)
    path.addArc(
      center: center,
      radius: radius,
      startAngle: startAngle,
      endAngle: endAngle,
      clockwise: false
    )
    path.closeSubpath()
    return path
  }
}

#Preview {
  let category = MonthlyBudgetSummary.preview.categories[0]
  CategoryCardView(
    category: category,
    currencyCode: MonthlyBudgetSummary.preview.currencyCode,
    expenses: [
      ExpenseSummary(
        id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!,
        categoryID: category.id,
        amountCents: 25_000,
        date: Date(timeIntervalSince1970: 1_786_348_800),
        note: "Groceries",
        source: .manual,
        transcript: nil,
        createdAt: Date(timeIntervalSince1970: 1_786_348_800),
        expenseCategoryName: "Market",
        colorHex: "#34C759"
      ),
      ExpenseSummary(
        id: UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!,
        categoryID: category.id,
        amountCents: 15_000,
        date: Date(timeIntervalSince1970: 1_787_212_800),
        note: "Rent",
        source: .manual,
        transcript: nil,
        createdAt: Date(timeIntervalSince1970: 1_787_212_800),
        expenseCategoryName: "Rent",
        colorHex: "#007AFF"
      ),
    ],
    showsChart: true,
    onToggleChart: {},
    onOpen: {},
    onAdd: {}
  )
  .padding()
}

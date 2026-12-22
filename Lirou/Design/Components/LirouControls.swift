import SwiftUI

struct LirouButton: View {
  enum Role {
    case primary
    case secondary
    case ghost
    case destructive
  }

  let title: String
  var role: Role = .primary
  var isDisabled = false
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Text(title)
        .font(LirouType.label)
        .foregroundStyle(foreground)
        .frame(maxWidth: role == .ghost ? nil : .infinity)
        .padding(.horizontal, LirouSpace.md)
        .frame(height: 48)
        .background(background, in: Capsule())
        .overlay {
          if role == .secondary || role == .ghost {
            Capsule().stroke(LirouColor.line, lineWidth: 1)
          }
        }
    }
    .buttonStyle(.plain)
    .disabled(isDisabled)
    .opacity(isDisabled ? 0.4 : 1)
  }

  private var foreground: Color {
    switch role {
    case .primary: LirouColor.paperRaised
    case .secondary, .ghost: LirouColor.ink
    case .destructive: LirouColor.danger
    }
  }

  private var background: Color {
    switch role {
    case .primary: LirouColor.leaf
    case .secondary: LirouColor.paperRaised
    case .ghost: .clear
    case .destructive: LirouColor.dangerSoft
    }
  }
}

struct LirouIconButton: View {
  var icon: LirouIcon
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      LirouIconView(icon: icon, size: 20)
        .foregroundStyle(LirouColor.ink)
        .frame(width: 40, height: 40)
        .background(LirouColor.paperRaised, in: Circle())
        .overlay { Circle().stroke(LirouColor.line, lineWidth: 1) }
    }
    .buttonStyle(.plain)
  }
}

struct LirouCard<Content: View>: View {
  @ViewBuilder var content: () -> Content

  var body: some View {
    content()
      .padding(LirouSpace.md)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(LirouColor.paperRaised, in: RoundedRectangle(cornerRadius: LirouSpace.radiusCard, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: LirouSpace.radiusCard, style: .continuous)
          .stroke(LirouColor.line, lineWidth: 1)
      }
  }
}

struct LirouScreen<Content: View>: View {
  let title: String
  var onAction: (() -> Void)? = nil
  @Environment(\.lirouTabBarHeight) private var measuredTabBarHeight
  @ViewBuilder var content: () -> Content

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center) {
        Text(title)
          .font(LirouType.title)
          .foregroundStyle(LirouColor.ink)
        Spacer()
        if let onAction {
          LirouIconButton(icon: .plus, action: onAction)
        }
      }
      .padding(.horizontal, LirouSpace.lg)
      .padding(.top, LirouSpace.sm)
      .padding(.bottom, LirouSpace.md)
      content()
        .padding(.bottom, measuredTabBarHeight)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(LirouColor.paper)
    .toolbar(.hidden, for: .navigationBar)
  }
}

struct LirouSheet<Content: View>: View {
  let title: String
  var confirmTitle = "Save"
  var confirmDisabled = false
  var isBusy = false
  let onCancel: () -> Void
  let onConfirm: () -> Void
  @ViewBuilder var content: () -> Content

  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        Text(title)
          .font(LirouType.heading)
          .foregroundStyle(LirouColor.ink)
        HStack {
          Button("Cancel", action: onCancel)
            .font(LirouType.label)
            .foregroundStyle(LirouColor.inkSoft)
            .disabled(isBusy)
          Spacer()
          Button(confirmTitle, action: onConfirm)
            .font(LirouType.label)
            .foregroundStyle(confirmDisabled ? LirouColor.inkSoft : LirouColor.leaf)
            .disabled(confirmDisabled || isBusy)
        }
      }
      .padding(.horizontal, LirouSpace.lg)
      .padding(.vertical, LirouSpace.md)
      ScrollView {
        VStack(alignment: .leading, spacing: LirouSpace.lg) {
          content()
        }
        .padding(.horizontal, LirouSpace.lg)
        .padding(.bottom, LirouSpace.xl)
      }
    }
    .background(LirouColor.paper)
    .toolbar(.hidden, for: .navigationBar)
  }
}

struct LirouTextField: View {
  let label: String
  @Binding var text: String
  var keyboard: UIKeyboardType = .default

  var body: some View {
    VStack(alignment: .leading, spacing: LirouSpace.xs) {
      Text(label)
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
      TextField("", text: $text)
        .font(LirouType.body)
        .foregroundStyle(LirouColor.ink)
        .keyboardType(keyboard)
        .padding(LirouSpace.md)
        .background(LirouColor.paperRaised, in: fieldShape)
        .overlay { fieldStroke }
    }
  }
}

struct LirouKeyValue: View {
  let label: String
  let value: String

  var body: some View {
    HStack(alignment: .firstTextBaseline) {
      Text(label)
        .font(LirouType.body)
        .foregroundStyle(LirouColor.ink)
      Spacer(minLength: LirouSpace.md)
      Text(value)
        .font(LirouType.label)
        .foregroundStyle(LirouColor.inkSoft)
    }
  }
}

struct LirouAmount: View {
  let cents: Int64
  let currencyCode: String

  var body: some View {
    Text(MoneyFormat.string(cents: cents, currencyCode: currencyCode))
      .font(LirouType.amount)
      .foregroundStyle(LirouColor.ink)
  }
}

struct LirouInlineError: View {
  let message: String

  var body: some View {
    Text(message)
      .font(LirouType.caption)
      .foregroundStyle(LirouColor.danger)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct LirouEmptyState: View {
  var icon: LirouIcon
  let title: String
  let message: String
  var actionTitle: String?
  var action: (() -> Void)?

  var body: some View {
    VStack(spacing: LirouSpace.md) {
      LirouIconView(icon: icon, size: 36)
        .foregroundStyle(LirouColor.inkSoft)
      Text(title)
        .font(LirouType.heading)
        .foregroundStyle(LirouColor.ink)
        .multilineTextAlignment(.center)
      Text(message)
        .font(LirouType.body)
        .foregroundStyle(LirouColor.inkSoft)
        .multilineTextAlignment(.center)
      if let actionTitle, let action {
        LirouButton(title: actionTitle, action: action)
          .padding(.top, LirouSpace.xs)
      }
    }
    .padding(LirouSpace.xl)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

struct LirouProgress: View {
  var body: some View {
    TimelineView(.animation) { context in
      let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1)
      Circle()
        .trim(from: 0.08, to: 0.72)
        .stroke(LirouColor.leaf, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        .frame(width: 28, height: 28)
        .rotationEffect(.degrees(turn * 360))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}

struct LirouPercentStepper: View {
  let title: String
  let detail: String
  let percent: Int
  let onChange: (Int) -> Void

  var body: some View {
    HStack(alignment: .center, spacing: LirouSpace.md) {
      VStack(alignment: .leading, spacing: LirouSpace.xxs) {
        Text(title)
          .font(LirouType.label)
          .foregroundStyle(LirouColor.ink)
        Text(detail)
          .font(LirouType.caption)
          .foregroundStyle(LirouColor.inkSoft)
      }
      Spacer(minLength: LirouSpace.sm)
      stepButton(icon: .minus, enabled: percent > 0) {
        onChange(percent - 1)
      }
      Text("\(percent)%")
        .font(LirouType.heading)
        .foregroundStyle(LirouColor.ink)
        .frame(minWidth: 52)
      stepButton(icon: .plus, enabled: percent < 100) {
        onChange(percent + 1)
      }
    }
  }

  private func stepButton(icon: LirouIcon, enabled: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      LirouIconView(icon: icon, size: 16)
        .foregroundStyle(LirouColor.ink)
        .frame(width: 36, height: 36)
        .background(LirouColor.paper, in: Circle())
    }
    .buttonStyle(.plain)
    .disabled(!enabled)
    .opacity(enabled ? 1 : 0.35)
  }
}

struct LirouSelectField<Option: Hashable>: View {
  let label: String
  let placeholder: String
  let options: [Option]
  let selection: Option?
  let optionTitle: (Option) -> String
  var optionColor: (Option) -> Color? = { _ in nil }
  let onSelect: (Option) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: LirouSpace.xs) {
      Text(label)
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
      Menu {
        ForEach(options, id: \.self) { option in
          Button {
            onSelect(option)
          } label: {
            if let color = optionColor(option) {
              Label {
                Text(optionTitle(option))
              } icon: {
                Circle().fill(color)
              }
            } else {
              Text(optionTitle(option))
            }
          }
        }
      } label: {
        HStack(spacing: LirouSpace.sm) {
          if let selection, let color = optionColor(selection) {
            Circle().fill(color).frame(width: 10, height: 10)
          }
          Text(selection.map(optionTitle) ?? placeholder)
            .font(LirouType.body)
            .foregroundStyle(selection == nil ? LirouColor.inkSoft : LirouColor.ink)
          Spacer()
          LirouIconView(icon: .back, size: 14)
            .rotationEffect(.degrees(90))
            .foregroundStyle(LirouColor.inkSoft)
        }
        .padding(LirouSpace.md)
        .background(LirouColor.paperRaised, in: fieldShape)
        .overlay { fieldStroke }
      }
    }
  }
}

struct LirouDateField: View {
  let label: String
  @Binding var date: Date

  var body: some View {
    VStack(alignment: .leading, spacing: LirouSpace.xs) {
      Text(label)
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
      DatePicker(label, selection: $date, displayedComponents: .date)
        .labelsHidden()
        .font(LirouType.body)
        .tint(LirouColor.leaf)
        .padding(LirouSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LirouColor.paperRaised, in: fieldShape)
        .overlay { fieldStroke }
    }
  }
}

struct LirouColorField: View {
  let label: String
  @Binding var color: Color

  var body: some View {
    VStack(alignment: .leading, spacing: LirouSpace.xs) {
      Text(label)
        .font(LirouType.caption)
        .foregroundStyle(LirouColor.inkSoft)
      HStack {
        Text("Color")
          .font(LirouType.body)
          .foregroundStyle(LirouColor.ink)
        Spacer()
        ColorPicker(label, selection: $color, supportsOpacity: false)
          .labelsHidden()
      }
      .padding(LirouSpace.md)
      .background(LirouColor.paperRaised, in: fieldShape)
      .overlay { fieldStroke }
    }
  }
}

struct LirouDeletableRow<Content: View>: View {
  var onTap: () -> Void
  var onDelete: () -> Void
  @ViewBuilder var content: () -> Content
  @State private var offset: CGFloat = 0

  var body: some View {
    ZStack(alignment: .trailing) {
      Button("Delete", action: onDelete)
        .font(LirouType.label)
        .foregroundStyle(LirouColor.paperRaised)
        .padding(.horizontal, LirouSpace.md)
        .frame(maxHeight: .infinity)
        .background(LirouColor.danger, in: RoundedRectangle(cornerRadius: LirouSpace.radiusCard, style: .continuous))
        .opacity(offset < -12 ? 1 : 0)
      content()
        .padding(LirouSpace.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LirouColor.paperRaised, in: RoundedRectangle(cornerRadius: LirouSpace.radiusCard, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: LirouSpace.radiusCard, style: .continuous)
            .stroke(LirouColor.line, lineWidth: 1)
        }
        .offset(x: offset)
        .contentShape(Rectangle())
        .gesture(drag)
        .onTapGesture {
          if offset != 0 {
            withAnimation(.snappy) { offset = 0 }
          } else {
            onTap()
          }
        }
    }
  }

  private var drag: some Gesture {
    DragGesture(minimumDistance: 18)
      .onChanged { value in
        offset = min(0, value.translation.width)
      }
      .onEnded { value in
        withAnimation(.snappy) {
          offset = value.translation.width < -72 ? -96 : 0
        }
      }
  }
}

struct LirouConfirm: View {
  let title: String
  let message: String
  let confirmTitle: String
  let onConfirm: () -> Void
  let onCancel: () -> Void

  var body: some View {
    ZStack {
      Color.black.opacity(0.28)
        .ignoresSafeArea()
        .onTapGesture(perform: onCancel)
      VStack(alignment: .leading, spacing: LirouSpace.md) {
        Text(title)
          .font(LirouType.heading)
          .foregroundStyle(LirouColor.ink)
        Text(message)
          .font(LirouType.body)
          .foregroundStyle(LirouColor.inkSoft)
        LirouButton(title: confirmTitle, role: .destructive, action: onConfirm)
        LirouButton(title: "Cancel", role: .secondary, action: onCancel)
      }
      .padding(LirouSpace.lg)
      .background(LirouColor.paperRaised, in: RoundedRectangle(cornerRadius: LirouSpace.radiusCard, style: .continuous))
      .padding(LirouSpace.lg)
    }
  }
}

private struct LirouTabBarHeightKey: EnvironmentKey {
  static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
  var lirouTabBarHeight: CGFloat {
    get { self[LirouTabBarHeightKey.self] }
    set { self[LirouTabBarHeightKey.self] = newValue }
  }
}

struct LirouTabBar: View {
  let selection: Tab
  let onSelect: (Tab) -> Void

  var body: some View {
    HStack(spacing: 0) {
      item(.home, icon: .home, title: "Home")
      item(.categories, icon: .tag, title: "Categories")
      item(.cards, icon: .card, title: "Cards")
      item(.settings, icon: .gear, title: "Settings")
    }
    .padding(.top, LirouSpace.xs)
    .padding(.bottom, LirouSpace.xs)
    .background(LirouColor.paperRaised.ignoresSafeArea(edges: .bottom))
    .overlay(alignment: .top) {
      Rectangle().fill(LirouColor.line).frame(height: 1)
    }
  }

  private func item(_ tab: Tab, icon: LirouIcon, title: String) -> some View {
    let selected = selection == tab
    return Button {
      onSelect(tab)
    } label: {
      VStack(spacing: LirouSpace.xxs) {
        LirouIconView(icon: icon, size: 22)
        Text(title)
          .font(LirouType.micro)
      }
      .foregroundStyle(selected ? LirouColor.leaf : LirouColor.inkSoft)
      .frame(maxWidth: .infinity)
    }
    .buttonStyle(.plain)
  }
}

private var fieldShape: some Shape {
  RoundedRectangle(cornerRadius: LirouSpace.radiusControl, style: .continuous)
}

private var fieldStroke: some View {
  RoundedRectangle(cornerRadius: LirouSpace.radiusControl, style: .continuous)
    .stroke(LirouColor.line, lineWidth: 1)
}

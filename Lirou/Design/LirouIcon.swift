import SwiftUI

enum LirouIcon {
  case home
  case tag
  case card
  case gear
  case plus
  case minus
  case calendar
  case chart
  case back
  case warning
}

struct LirouIconView: View {
  var icon: LirouIcon
  var size: CGFloat = 22

  var body: some View {
    LirouIconShape(icon: icon)
      .stroke(style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
      .frame(width: size, height: size)
  }
}

private struct LirouIconShape: Shape {
  var icon: LirouIcon

  func path(in rect: CGRect) -> Path {
    let side = min(rect.width, rect.height)
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
      CGPoint(x: rect.midX + (x - 0.5) * side, y: rect.midY + (y - 0.5) * side)
    }
    var path = Path()
    switch icon {
    case .home:
      path.move(to: point(0.18, 0.46))
      path.addLine(to: point(0.50, 0.18))
      path.addLine(to: point(0.82, 0.46))
      path.move(to: point(0.30, 0.42))
      path.addLine(to: point(0.30, 0.80))
      path.addLine(to: point(0.70, 0.80))
      path.addLine(to: point(0.70, 0.42))
    case .tag:
      path.move(to: point(0.22, 0.28))
      path.addLine(to: point(0.52, 0.28))
      path.addLine(to: point(0.80, 0.56))
      path.addLine(to: point(0.56, 0.80))
      path.addLine(to: point(0.22, 0.46))
      path.closeSubpath()
      path.move(to: point(0.40, 0.42))
      path.addLine(to: point(0.40, 0.421))
    case .card:
      path.addRoundedRect(
        in: CGRect(x: point(0.16, 0.28).x, y: point(0.16, 0.28).y, width: side * 0.68, height: side * 0.44),
        cornerRadii: RectangleCornerRadii(topLeading: side * 0.08, bottomLeading: side * 0.08, bottomTrailing: side * 0.08, topTrailing: side * 0.08)
      )
      path.move(to: point(0.16, 0.44))
      path.addLine(to: point(0.84, 0.44))
    case .gear:
      path.addEllipse(in: CGRect(x: point(0.34, 0.34).x, y: point(0.34, 0.34).y, width: side * 0.32, height: side * 0.32))
      for index in 0..<8 {
        let angle = Double(index) / 8 * .pi * 2
        let inner = 0.38 * side
        let outer = 0.46 * side
        path.move(to: CGPoint(x: rect.midX + CGFloat(cos(angle)) * inner, y: rect.midY + CGFloat(sin(angle)) * inner))
        path.addLine(to: CGPoint(x: rect.midX + CGFloat(cos(angle)) * outer, y: rect.midY + CGFloat(sin(angle)) * outer))
      }
    case .plus:
      path.move(to: point(0.50, 0.22))
      path.addLine(to: point(0.50, 0.78))
      path.move(to: point(0.22, 0.50))
      path.addLine(to: point(0.78, 0.50))
    case .minus:
      path.move(to: point(0.22, 0.50))
      path.addLine(to: point(0.78, 0.50))
    case .calendar:
      path.addRoundedRect(
        in: CGRect(x: point(0.18, 0.24).x, y: point(0.18, 0.24).y, width: side * 0.64, height: side * 0.58),
        cornerRadii: RectangleCornerRadii(topLeading: side * 0.08, bottomLeading: side * 0.08, bottomTrailing: side * 0.08, topTrailing: side * 0.08)
      )
      path.move(to: point(0.18, 0.40))
      path.addLine(to: point(0.82, 0.40))
      path.move(to: point(0.34, 0.18))
      path.addLine(to: point(0.34, 0.30))
      path.move(to: point(0.66, 0.18))
      path.addLine(to: point(0.66, 0.30))
    case .chart:
      path.move(to: point(0.22, 0.78))
      path.addLine(to: point(0.22, 0.48))
      path.move(to: point(0.50, 0.78))
      path.addLine(to: point(0.50, 0.28))
      path.move(to: point(0.78, 0.78))
      path.addLine(to: point(0.78, 0.42))
    case .back:
      path.move(to: point(0.62, 0.22))
      path.addLine(to: point(0.34, 0.50))
      path.addLine(to: point(0.62, 0.78))
    case .warning:
      path.move(to: point(0.50, 0.16))
      path.addLine(to: point(0.86, 0.80))
      path.addLine(to: point(0.14, 0.80))
      path.closeSubpath()
      path.move(to: point(0.50, 0.40))
      path.addLine(to: point(0.50, 0.58))
      path.move(to: point(0.50, 0.68))
      path.addLine(to: point(0.50, 0.681))
    }
    return path
  }
}

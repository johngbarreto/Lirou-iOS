import LirouShared
import SwiftUI

/// Light palette for Lirou. Values come from the shared KMP module.
enum LirouColor {
  static let paper = color(design.LirouColor.shared.paper)
  static let paperRaised = color(design.LirouColor.shared.paperRaised)
  static let ink = color(design.LirouColor.shared.ink)
  static let inkSoft = color(design.LirouColor.shared.inkSoft)
  static let line = color(design.LirouColor.shared.line)
  static let leaf = color(design.LirouColor.shared.leaf)
  static let leafDeep = color(design.LirouColor.shared.leafDeep)
  static let danger = color(design.LirouColor.shared.danger)
  static let dangerSoft = color(design.LirouColor.shared.dangerSoft)

  private static func color(_ argb: Int64) -> Color {
    let value = UInt64(bitPattern: argb)
    return Color(
      .sRGB,
      red: Double((value >> 16) & 0xFF) / 255,
      green: Double((value >> 8) & 0xFF) / 255,
      blue: Double(value & 0xFF) / 255,
      opacity: Double((value >> 24) & 0xFF) / 255
    )
  }
}

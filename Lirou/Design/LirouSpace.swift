import CoreGraphics
import LirouShared

enum LirouSpace {
  static var xxs: CGFloat { CGFloat(design.LirouSpace.shared.xxs) }
  static var xs: CGFloat { CGFloat(design.LirouSpace.shared.xs) }
  static var sm: CGFloat { CGFloat(design.LirouSpace.shared.sm) }
  static var md: CGFloat { CGFloat(design.LirouSpace.shared.md) }
  static var lg: CGFloat { CGFloat(design.LirouSpace.shared.lg) }
  static var xl: CGFloat { CGFloat(design.LirouSpace.shared.xl) }

  static var radiusControl: CGFloat { CGFloat(design.LirouSpace.shared.radiusControl) }
  static var radiusCard: CGFloat { CGFloat(design.LirouSpace.shared.radiusCard) }
}

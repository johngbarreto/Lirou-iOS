import CoreText
import SwiftUI
import UIKit

enum LirouFonts {
  private static var didRegister = false

  static func registerIfNeeded() {
    guard !didRegister else { return }
    didRegister = true
    for name in ["Outfit", "Fraunces"] {
      let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Design/Fonts")
        ?? Bundle.main.url(forResource: name, withExtension: "ttf")
      guard let url else { continue }
      CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
  }
}

enum LirouType {
  /// Money and other figures. Fraunces, optical size matched to the point size.
  static func display(_ size: CGFloat, weight: CGFloat = 560) -> Font {
    variable(
      "Fraunces",
      size: size,
      axes: [
        0x7767_6874: weight,
        0x6F70_737A: min(max(size, 9), 144),
        0x534F_4654: 30,
        0x574F_4E4B: 0,
      ]
    )
  }

  /// Interface text. Outfit.
  static func text(_ size: CGFloat, weight: CGFloat = 430) -> Font {
    variable("Outfit", size: size, axes: [0x7767_6874: weight])
  }

  static var amount: Font { display(36) }
  static var title: Font { text(28, weight: 620) }
  static var heading: Font { text(18, weight: 600) }
  static var body: Font { text(16, weight: 440) }
  static var label: Font { text(15, weight: 520) }
  static var caption: Font { text(13, weight: 460) }
  static var micro: Font { text(11, weight: 560) }

  private static func variable(_ name: String, size: CGFloat, axes: [UInt32: CGFloat]) -> Font {
    LirouFonts.registerIfNeeded()
    let variations = axes.reduce(into: [NSNumber: NSNumber]()) { result, pair in
      result[NSNumber(value: pair.key)] = NSNumber(value: Double(pair.value))
    }
    let descriptor = UIFontDescriptor(fontAttributes: [
      .name: name,
      UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variations,
    ])
    return Font(UIFont(descriptor: descriptor, size: size))
  }
}

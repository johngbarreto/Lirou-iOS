import CoreText
import LirouShared
import SwiftUI
import UIKit

enum LirouFonts {
  private static var didRegister = false

  static func registerIfNeeded() {
    guard !didRegister else { return }
    didRegister = true
    let files = [
      design.LirouFonts.shared.outfitFile,
      design.LirouFonts.shared.frauncesFile,
    ]
    for file in files {
      let name = (file as NSString).deletingPathExtension
      let ext = (file as NSString).pathExtension
      let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Design/Fonts")
        ?? Bundle.main.url(forResource: name, withExtension: ext)
      guard let url else { continue }
      CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
  }
}

enum LirouType {
  /// Money and other figures. Fraunces, optical size matched to the point size.
  static func display(_ size: CGFloat, weight: CGFloat? = nil) -> Font {
    let shared = design.LirouType.shared
    return variable(
      shared.frauncesFamily,
      size: size,
      axes: [
        0x7767_6874: weight ?? CGFloat(shared.amount.weight),
        0x6F70_737A: min(max(size, CGFloat(shared.frauncesOpticalMin)), CGFloat(shared.frauncesOpticalMax)),
        0x534F_4654: CGFloat(shared.frauncesSoft),
        0x574F_4E4B: CGFloat(shared.frauncesWonk),
      ]
    )
  }

  /// Interface text. Outfit.
  static func text(_ size: CGFloat, weight: CGFloat? = nil) -> Font {
    let shared = design.LirouType.shared
    return variable(
      shared.outfitFamily,
      size: size,
      axes: [0x7767_6874: weight ?? CGFloat(shared.body.weight)]
    )
  }

  static var amount: Font { font(design.LirouType.shared.amount) }
  static var title: Font { font(design.LirouType.shared.title) }
  static var heading: Font { font(design.LirouType.shared.heading) }
  static var body: Font { font(design.LirouType.shared.body) }
  static var label: Font { font(design.LirouType.shared.label) }
  static var caption: Font { font(design.LirouType.shared.caption) }
  static var micro: Font { font(design.LirouType.shared.micro) }

  private static func font(_ style: design.LirouTextStyle) -> Font {
    if style.fontFamily == design.LirouType.shared.frauncesFamily {
      return display(CGFloat(style.sizeSp), weight: CGFloat(style.weight))
    }
    return text(CGFloat(style.sizeSp), weight: CGFloat(style.weight))
  }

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

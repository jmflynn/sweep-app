import SwiftUI
import UIKit
import CoreText

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

// Dark Matter design system — dark-mode semantic tokens (resolved from Figma 2026-12-07).
enum Brand {
    static let bg = Color(hex: "#171D1A")            // bg/primary — app background
    static let bgSecondary = Color(hex: "#0E4143")   // bg/secondary — toggle tracks, tags
    static let surface = Color(hex: "#3A3335")       // bg/surface — cards, rows
    static let ember = Color(hex: "#D1604D")         // bg/accent + text/accent — done states, add affordance
    static let text = Color(hex: "#F2E9E4")          // text/primary — ivory
    static let textSecondary = Color(hex: "#C9ADA7") // text/secondary — clam
    static let textMuted = Color(hex: "#807176")     // text/muted — placeholders, disabled
    static let onAccent = Color(hex: "#171D1A")      // text/on-accent — text on ember fills
    static let border = Color(hex: "#4B4245")        // border/default — card borders
    static let borderStrong = Color(hex: "#C9ADA7")  // border/strong — emphasized borders
    static let teal = Color(hex: "#27B4B9")          // accent/teal — sparing highlight

    // Per-area accent ladder from the DMS primitives (KTD8) — do not invent colors outside these.
    static let accents = ["#1B7B7E", "#21989C", "#27B4B9", "#D1604D", "#D97B6A", "#C9ADA7", "#807176"]

    // DMS radius scale.
    enum Radius {
        static let sm: CGFloat = 4
        static let md: CGFloat = 8
        static let lg: CGFloat = 16
        static let xl: CGFloat = 32
    }

    // V1 bridging aliases — keep the V1 views compiling dark until U3–U5 rewrite them. Deleted then.
    static let pebble = bg
    static let ink = text
    static let sub = textSecondary
    static let clam = surface
}

// Brand typography. PostScript names read off the bundled files — registration failure
// falls back to system fonts per face (R12): UIFont(name:) is nil until registration succeeds.
enum Typo {
    static let headingFace = "Ratch-Black"      // page headers, BHAG hero
    static let titleFace = "Ratch-Bold"         // habit names
    static let bodyFace = "Ratch-Regular"       // prose
    static let labelFace = "Ratch-Medium"       // uppercase captions (wide tracking at call site)
    static let handFace = "Pakenu-Handwriting"  // per-day notes

    static let labelTracking: CGFloat = 1.5

    private static func custom(_ face: String, _ size: CGFloat, fallbackWeight: Font.Weight) -> Font {
        if UIFont(name: face, size: size) != nil {
            return .custom(face, size: size)
        }
        return .system(size: size, weight: fallbackWeight)
    }

    static func heading(_ size: CGFloat) -> Font { custom(headingFace, size, fallbackWeight: .heavy) }
    // V1 bridging alias — deleted once U3–U5 land.
    static func display(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font { custom(headingFace, size, fallbackWeight: weight) }
    static func title(_ size: CGFloat) -> Font { custom(titleFace, size, fallbackWeight: .bold) }
    static func body(_ size: CGFloat) -> Font { custom(bodyFace, size, fallbackWeight: .regular) }
    static func label(_ size: CGFloat) -> Font { custom(labelFace, size, fallbackWeight: .medium) }
    static func hand(_ size: CGFloat) -> Font { custom(handFace, size, fallbackWeight: .regular) }

    // Registers the bundled brand fonts at launch (KTD4). Failure logs and leaves system fonts.
    static func registerFonts() {
        let files = [
            ("Ratch-regular", "ttf"), ("Ratch-medium", "ttf"),
            ("Ratch-bold", "ttf"), ("Ratch-black", "ttf"),
            ("Pakenu-Handwriting", "otf"),
        ]
        for (name, ext) in files {
            guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
                print("Typo.registerFonts: missing \(name).\(ext) in bundle — system font fallback")
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                let message = (error?.takeRetainedValue()).map(String.init(describing:)) ?? "unknown error"
                print("Typo.registerFonts: failed for \(name).\(ext): \(message)")
            }
        }
    }
}

// Diagonal hatch — the signature texture (completed rows, off state), recolored low-alpha ivory.
struct Hatch: View {
    var lineColor: Color = Brand.text.opacity(0.14)
    var spacing: CGFloat = 7

    var body: some View {
        Canvas { context, size in
            var x = -size.height
            while x < size.width + size.height {
                var path = Path()
                path.move(to: CGPoint(x: x, y: size.height))
                path.addLine(to: CGPoint(x: x + size.height, y: 0))
                context.stroke(path, with: .color(lineColor), lineWidth: 1.5)
                x += spacing
            }
        }
        .allowsHitTesting(false)
    }
}

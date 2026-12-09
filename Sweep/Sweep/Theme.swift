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

// Dark Matter design system dark-mode semantic tokens; each comment is the DMS token name.
enum Brand {
    static let bg = Color(hex: "#171D1A")            // bg/primary
    static let bgSecondary = Color(hex: "#0E4143")   // bg/secondary
    static let surface = Color(hex: "#3A3335")       // bg/surface
    static let ember = Color(hex: "#D1604D")         // bg/accent + text/accent
    static let text = Color(hex: "#F2E9E4")          // text/primary
    static let textSecondary = Color(hex: "#C9ADA7") // text/secondary
    static let textMuted = Color(hex: "#807176")     // text/muted
    static let onAccent = Color(hex: "#171D1A")      // text/on-accent
    static let border = Color(hex: "#4B4245")        // border/default
    static let borderStrong = Color(hex: "#C9ADA7")  // border/strong
    static let teal = Color(hex: "#27B4B9")          // accent/teal

    // Per-area accent ladder from the DMS primitives — do not invent colors outside these.
    static let accents = ["#1B7B7E", "#21989C", "#27B4B9", "#D1604D", "#D97B6A", "#C9ADA7", "#807176"]

    enum Radius {
        static let sm: CGFloat = 4
        static let md: CGFloat = 8
        static let lg: CGFloat = 16
        static let xl: CGFloat = 32
    }
}

// PostScript names read off the bundled files — registration failure falls
// back to system fonts per face: UIFont(name:) is nil until registration succeeds.
enum Typo {
    static let headingFace = "Ratch-Black"
    static let titleFace = "Ratch-Bold"
    static let bodyFace = "Ratch-Regular"
    static let labelFace = "Ratch-Medium"
    static let handFace = "Pakenu-Handwriting"

    static let labelTracking: CGFloat = 1.5

    private static func custom(_ face: String, _ size: CGFloat, fallbackWeight: Font.Weight) -> Font {
        if UIFont(name: face, size: size) != nil {
            return .custom(face, size: size)
        }
        return .system(size: size, weight: fallbackWeight)
    }

    static func heading(_ size: CGFloat) -> Font { custom(headingFace, size, fallbackWeight: .heavy) }
    static func title(_ size: CGFloat) -> Font { custom(titleFace, size, fallbackWeight: .bold) }
    static func body(_ size: CGFloat) -> Font { custom(bodyFace, size, fallbackWeight: .regular) }
    static func label(_ size: CGFloat) -> Font { custom(labelFace, size, fallbackWeight: .medium) }
    static func hand(_ size: CGFloat) -> Font { custom(handFace, size, fallbackWeight: .regular) }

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

// Resigning first responder drops any focused note field; HabitRow's
// commit-on-focus-loss (and its dayKey flush) saves the draft.
func dismissKeyboard() {
    UIApplication.shared.sendAction(
        #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
    )
}

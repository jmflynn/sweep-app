import SwiftUI
import UIKit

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

enum Brand {
    static let pebble = Color(hex: "#EFEFEF")
    static let ink = Color(hex: "#161B19")
    static let sub = Color(hex: "#686C6B")
    static let clam = Color(hex: "#EFE6E5")
    static let ember = Color(hex: "#CB5543")

    // Area accent set from the Brand Book — do not invent colors outside these.
    static let accents = ["#0F393A", "#3B7376", "#6BA6A9", "#CB5543", "#D77D6E", "#C9ADA7", "#51484B"]
}

enum Typo {
    // Single swap point for the heading face (PRD §6: Archivo now, possibly Ratch later).
    static let headingFace = "Archivo"

    static func display(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        if UIFont(name: headingFace, size: size) != nil {
            return .custom(headingFace, size: size)
        }
        return .system(size: size, weight: weight)
    }
}

// Diagonal hatch — the signature texture (completed rows, off-today state).
struct Hatch: View {
    var lineColor: Color = Brand.ink.opacity(0.12)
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

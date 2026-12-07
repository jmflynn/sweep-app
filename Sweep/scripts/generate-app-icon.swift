// Regenerates Assets.xcassets/AppIcon.appiconset/AppIcon1024.png: run `swift` on this file.

import AppKit
import CoreGraphics

// Dark Matter palette (keep in sync with Theme.swift's Brand tokens).
func color(_ hex: UInt32) -> CGColor {
    CGColor(
        red: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

let midnight = color(0x171D1A)
let ivory = color(0xF2E9E4)
let ember = color(0xD1604D)
let black = CGColor(red: 0, green: 0, blue: 0, alpha: 1)

let size = 1024
guard let ctx = CGContext(
    data: nil, width: size, height: size,
    bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("could not create bitmap context")
}

ctx.setFillColor(midnight)
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

let tile = CGRect(x: 212, y: 232, width: 600, height: 600)
let shadowOffset: CGFloat = 40 // +x right, -y down (CG origin is bottom-left)
let corner: CGFloat = 96

let shadowRect = tile.offsetBy(dx: shadowOffset, dy: -shadowOffset)
ctx.setFillColor(black)
ctx.addPath(CGPath(roundedRect: shadowRect, cornerWidth: corner, cornerHeight: corner, transform: nil))
ctx.fillPath()

ctx.setFillColor(ivory)
ctx.addPath(CGPath(roundedRect: tile, cornerWidth: corner, cornerHeight: corner, transform: nil))
ctx.fillPath()

let check = CGMutablePath()
check.move(to: CGPoint(x: 362, y: 548))
check.addLine(to: CGPoint(x: 486, y: 424))
check.addLine(to: CGPoint(x: 680, y: 660))
ctx.setStrokeColor(ember)
ctx.setLineWidth(88)
ctx.setLineCap(.square)
ctx.setLineJoin(.miter)
ctx.addPath(check)
ctx.strokePath()

guard let image = ctx.makeImage() else { fatalError("could not render image") }
let rep = NSBitmapImageRep(cgImage: image)
guard let png = rep.representation(using: .png, properties: [:]) else {
    fatalError("could not encode PNG")
}

let out = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent() // scripts/
    .deletingLastPathComponent() // Sweep/ (the xcodeproj folder)
    .appendingPathComponent("Sweep/Assets.xcassets/AppIcon.appiconset/AppIcon1024.png")
try png.write(to: out)
print("wrote \(out.path) (\(png.count) bytes)")

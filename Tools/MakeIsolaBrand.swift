// SPDX-License-Identifier: GPL-3.0-or-later
// Draws Isola's own icon and mark over the two masters MakeIcon.swift reads.
// Run it only on a throwaway checkout, together with Tools/personalize.py.
import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/Brand")

func write(_ name: String, side: Int, draw: (CGFloat) -> Void) {
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                                        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { exit(1) }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    draw(CGFloat(side))
    NSGraphicsContext.restoreGraphicsState()
    guard let data = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
    do { try data.write(to: directory.appendingPathComponent(name)) } catch { exit(1) }
}

func pill(_ rect: NSRect) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
}

// The app icon: a screen at dusk with the island floating near its top.
write("AppIcon-Default.png", side: 1024) { side in
    let body = NSRect(x: side * 0.1, y: side * 0.1, width: side * 0.8, height: side * 0.8)
    let shape = NSBezierPath(roundedRect: body, xRadius: side * 0.18, yRadius: side * 0.18)
    NSGradient(colors: [NSColor(srgbRed: 0.98, green: 0.55, blue: 0.36, alpha: 1),
                        NSColor(srgbRed: 0.55, green: 0.27, blue: 0.75, alpha: 1),
                        NSColor(srgbRed: 0.09, green: 0.10, blue: 0.30, alpha: 1)])?
        .draw(in: shape, angle: 90)
    let island = NSRect(x: side * 0.25, y: side * 0.61, width: side * 0.5, height: side * 0.17)
    NSColor.black.setFill()
    pill(island).fill()
    NSColor(srgbRed: 0.16, green: 0.2, blue: 0.35, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: island.maxX - side * 0.12, y: island.midY - side * 0.032,
                                width: side * 0.064, height: side * 0.064)).fill()
}

// The menu bar glyph's master: only its shape counts. It must stay under
// twice as wide as it is tall, or the Keep Awake icon clips it.
write("logo.png", side: 1024) { side in
    NSColor.black.setFill()
    pill(NSRect(x: side * 0.18, y: side * 0.32, width: side * 0.64, height: side * 0.36)).fill()
}

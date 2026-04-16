#!/usr/bin/env swift
// Generates Morphix app icons (PNGs + .icns) by drawing the logo programmatically
// via Core Graphics. CG-based so the pipeline doesn't depend on a separate SVG
// rasterizer being installed. The source-of-truth design lives in
// assets/morphix-logo.svg; this script mirrors that design exactly.
//
// Usage:  swift scripts/make-icons.swift <out-dir>
// Output: <out-dir>/Morphix.iconset/*.png and <out-dir>/Morphix.icns
import Foundation
import AppKit
import CoreGraphics

let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write(Data("usage: make-icons.swift <out-dir>\n".utf8))
    exit(1)
}
let outDir = URL(fileURLWithPath: args[1])
let iconsetDir = outDir.appendingPathComponent("Morphix.iconset")
try? FileManager.default.createDirectory(at: iconsetDir, withIntermediateDirectories: true)

// Target sizes for the .iconset bundle (Apple-standard naming).
let targets: [(name: String, pixel: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

// MARK: - Drawing

/// Draw the icon into `ctx` assuming a canvas of 1024×1024 points.
/// Caller should scale the context beforehand if the bitmap is smaller.
func drawIcon(in ctx: CGContext) {
    let size: CGFloat = 1024
    let cornerRadius: CGFloat = 228

    // --- Background rounded rect w/ vertical gradient indigo -> purple -> magenta ---
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    let bgPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.addPath(bgPath)
    ctx.clip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 0.39, green: 0.40, blue: 0.95, alpha: 1.0), // #6366F1
        CGColor(red: 0.55, green: 0.36, blue: 0.97, alpha: 1.0), // #8B5CF6
        CGColor(red: 0.93, green: 0.28, blue: 0.60, alpha: 1.0)  // #EC4899
    ] as CFArray
    let bgStops: [CGFloat] = [0.0, 0.55, 1.0]
    let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: bgStops)!
    ctx.drawLinearGradient(
        bgGradient,
        start: CGPoint(x: 0, y: size),
        end: CGPoint(x: size, y: 0),
        options: []
    )

    // --- Inner soft radial glow (centered a bit above middle) ---
    let glowColors = [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.18),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
    ] as CFArray
    let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0])!
    ctx.drawRadialGradient(
        glowGradient,
        startCenter: CGPoint(x: size * 0.5, y: size * 0.58),
        startRadius: 0,
        endCenter: CGPoint(x: size * 0.5, y: size * 0.58),
        endRadius: size * 0.72,
        options: []
    )

    // --- Top gloss (upper third) ---
    let glossColors = [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.28),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
    ] as CFArray
    let glossGradient = CGGradient(colorsSpace: colorSpace, colors: glossColors, locations: [0.0, 1.0])!
    ctx.drawLinearGradient(
        glossGradient,
        start: CGPoint(x: 0, y: size),
        end: CGPoint(x: 0, y: size * 0.55),
        options: []
    )

    // --- The "M" mark ---
    // Our coordinate system has origin bottom-left (CG default).
    // The SVG design uses top-left origin. Convert Y: y' = size - y.
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: size - y) }

    ctx.saveGState()
    // Shadow under M
    ctx.setShadow(
        offset: CGSize(width: 0, height: -10),
        blur: 18,
        color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.28)
    )
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.setLineWidth(108)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    ctx.beginPath()
    ctx.move(to:    p(268, 764))
    ctx.addLine(to: p(354, 318))
    ctx.addLine(to: p(512, 584))
    ctx.addLine(to: p(670, 258))
    ctx.addLine(to: p(756, 764))
    ctx.strokePath()
    ctx.restoreGState()

    // --- Subtle inner border ---
    ctx.resetClip()
    let borderRect = rect.insetBy(dx: 6, dy: 6)
    let borderPath = CGPath(
        roundedRect: borderRect,
        cornerWidth: cornerRadius - 6,
        cornerHeight: cornerRadius - 6,
        transform: nil
    )
    ctx.addPath(borderPath)
    ctx.setStrokeColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.08))
    ctx.setLineWidth(2)
    ctx.strokePath()
}

func renderPNG(size: Int, to url: URL) throws {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    ) else {
        throw NSError(domain: "Icon", code: 1, userInfo: [NSLocalizedDescriptionKey: "cannot create bitmap"])
    }
    rep.size = NSSize(width: size, height: size)

    let gc = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = gc
    let ctx = gc.cgContext

    // Clear
    ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

    // Scale so that our drawing code can always pretend the canvas is 1024×1024.
    let scale = CGFloat(size) / 1024.0
    ctx.scaleBy(x: scale, y: scale)

    drawIcon(in: ctx)

    NSGraphicsContext.restoreGraphicsState()

    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "Icon", code: 2, userInfo: [NSLocalizedDescriptionKey: "cannot encode PNG"])
    }
    try data.write(to: url, options: .atomic)
}

// MARK: - Main

for (name, pixel) in targets {
    let out = iconsetDir.appendingPathComponent(name)
    try renderPNG(size: pixel, to: out)
    print("  ✓ \(name) (\(pixel)×\(pixel))")
}

// Compose .icns via iconutil.
let icnsOut = outDir.appendingPathComponent("Morphix.icns")
let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconsetDir.path, "-o", icnsOut.path]
let err = Pipe()
proc.standardError = err
try proc.run()
proc.waitUntilExit()
if proc.terminationStatus != 0 {
    let errOut = String(data: err.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    FileHandle.standardError.write(Data("iconutil failed: \(errOut)\n".utf8))
    exit(Int32(proc.terminationStatus))
}

print("✓ Morphix.icns at \(icnsOut.path)")

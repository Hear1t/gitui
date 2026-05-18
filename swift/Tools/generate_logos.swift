#!/usr/bin/env swift
import Cocoa

let size: CGFloat = 128
let basePath = "GitUI/Resources/Assets.xcassets"

func saveImage(_ image: NSImage, name: String) {
    let dir = "\(basePath)/\(name).imageset"
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        print("Failed: \(name)"); return
    }
    try! png.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    let contents = """
    {
      "images" : [{ "filename" : "\(name).png", "idiom" : "universal" }],
      "info" : { "author" : "xcode", "version" : 1 }
    }
    """
    try! contents.write(toFile: "\(dir)/Contents.json", atomically: true, encoding: .utf8)
    try! png.write(to: URL(fileURLWithPath: "\(name)_preview.png"))
    print("Generated \(name)")
}

// MARK: - Claude Logo (像素小章鱼)

func drawClaude() -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    let ctx = NSGraphicsContext.current!.cgContext
    let brand = NSColor(red: 0.91, green: 0.44, blue: 0.23, alpha: 1.0)
    let bg = NSColor(red: 0.12, green: 0.06, blue: 0.03, alpha: 1.0)

    // Dark circle background
    ctx.setFillColor(bg.cgColor)
    ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: size, height: size))
    ctx.setStrokeColor(brand.cgColor)
    ctx.setLineWidth(2)
    ctx.strokeEllipse(in: CGRect(x: 1, y: 1, width: size-2, height: size-2))

    let c = brand.cgColor
    let w = NSColor.white.cgColor
    let px: CGFloat = 6  // pixel size

    // Draw on a 14x12 grid centered in 128px circle
    // offset to center: (128 - 14*6) / 2 = 22, (128 - 12*6) / 2 = 28
    let ox: CGFloat = 22
    let oy: CGFloat = 20

    func fill(_ col: Int, _ row: Int, _ width: Int = 1, _ height: Int = 1, color: CGColor = c) {
        ctx.setFillColor(color)
        ctx.fill(CGRect(x: ox + CGFloat(col) * px, y: oy + CGFloat(12 - row - height) * px,
                        width: CGFloat(width) * px, height: CGFloat(height) * px))
    }

    // Head top (row 0-1): cols 2-11
    fill(2, 0, 10, 2)

    // Head sides + eyes (row 2-4): full width 0-13, eyes at (4,3) and (9,3)
    fill(0, 2, 14, 3)
    // Eyes (white)
    fill(4, 3, 1, 2, color: w)
    fill(9, 3, 1, 2, color: w)

    // Body (row 5-6): cols 1-12
    fill(1, 5, 12, 3)

    // Legs (row 8-11): 4 legs with gaps
    fill(2, 8, 2, 3)   // leg 1
    fill(5, 8, 1, 3)   // leg 2
    fill(8, 8, 1, 3)   // leg 3
    fill(10, 8, 2, 3)  // leg 4

    img.unlockFocus()
    return img
}

// MARK: - OpenAI Logo (花结)

func drawOpenAI() -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    let ctx = NSGraphicsContext.current!.cgContext
    let brand = NSColor(red: 0.063, green: 0.639, blue: 0.498, alpha: 1.0)
    let bg = NSColor(red: 0.02, green: 0.10, blue: 0.08, alpha: 1.0)

    ctx.setFillColor(bg.cgColor)
    ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: size, height: size))
    ctx.setStrokeColor(brand.cgColor)
    ctx.setLineWidth(2)
    ctx.strokeEllipse(in: CGRect(x: 1, y: 1, width: size-2, height: size-2))

    // OpenAI knot: 5 petals rotated 72° each
    let center = CGPoint(x: size/2, y: size/2)
    let R: CGFloat = 32       // outer radius of petal center
    let r: CGFloat = 14       // petal loop radius
    let lineW: CGFloat = 8.5  // stroke width

    ctx.setStrokeColor(brand.cgColor)
    ctx.setLineWidth(lineW)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    for i in 0..<5 {
        let angle = CGFloat(i) * (2 * .pi / 5) - .pi / 2

        // Each petal: arc from one point, curving around
        let petalCenter = CGPoint(
            x: center.x + R * cos(angle),
            y: center.y + R * sin(angle)
        )

        // Draw a rounded petal shape
        let startAngle = angle + .pi * 0.15
        let endAngle = angle + .pi * 1.85

        let path = CGMutablePath()
        path.addArc(center: petalCenter, radius: r,
                    startAngle: startAngle, endAngle: endAngle,
                    clockwise: false)

        ctx.addPath(path)
        ctx.strokePath()
    }

    // Inner highlight: small circle at center
    ctx.setFillColor(bg.cgColor)
    ctx.fillEllipse(in: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
    ctx.setStrokeColor(brand.withAlphaComponent(0.5).cgColor)
    ctx.setLineWidth(1.5)
    ctx.strokeEllipse(in: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))

    img.unlockFocus()
    return img
}

// MARK: - Kimi Logo

func drawKimi() -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()
    let ctx = NSGraphicsContext.current!.cgContext
    let brand = NSColor(red: 0.486, green: 0.361, blue: 0.988, alpha: 1.0)
    let bg = NSColor(red: 0.06, green: 0.04, blue: 0.15, alpha: 1.0)

    ctx.setFillColor(bg.cgColor)
    ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: size, height: size))
    ctx.setStrokeColor(brand.cgColor)
    ctx.setLineWidth(2)
    ctx.strokeEllipse(in: CGRect(x: 1, y: 1, width: size-2, height: size-2))

    // "K" letter drawn with thick strokes
    let cx = size / 2
    let cy = size / 2
    let h: CGFloat = 44  // letter height
    let w: CGFloat = 8   // stroke width

    ctx.setStrokeColor(brand.cgColor)
    ctx.setLineWidth(w)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Vertical bar of K
    let path1 = CGMutablePath()
    path1.move(to: CGPoint(x: cx - 14, y: cy - h/2))
    path1.addLine(to: CGPoint(x: cx - 14, y: cy + h/2))
    ctx.addPath(path1)
    ctx.strokePath()

    // Upper diagonal
    let path2 = CGMutablePath()
    path2.move(to: CGPoint(x: cx - 14, y: cy))
    path2.addLine(to: CGPoint(x: cx + 16, y: cy + h/2))
    ctx.addPath(path2)
    ctx.strokePath()

    // Lower diagonal
    let path3 = CGMutablePath()
    path3.move(to: CGPoint(x: cx - 14, y: cy))
    path3.addLine(to: CGPoint(x: cx + 16, y: cy - h/2))
    ctx.addPath(path3)
    ctx.strokePath()

    img.unlockFocus()
    return img
}

// Generate all
saveImage(drawClaude(), name: "ClaudeLogo")
saveImage(drawOpenAI(), name: "CodexLogo")
saveImage(drawKimi(), name: "KimiLogo")

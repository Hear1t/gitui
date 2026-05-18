#!/usr/bin/env swift
import Cocoa

struct LogoDef {
    let name: String
    let letter: String
    let color: NSColor
    let bgColor: NSColor
}

let logos: [LogoDef] = [
    LogoDef(name: "ClaudeLogo",
            letter: "C",
            color: NSColor(red: 0.91, green: 0.44, blue: 0.23, alpha: 1.0),
            bgColor: NSColor(red: 0.15, green: 0.08, blue: 0.05, alpha: 1.0)),
    LogoDef(name: "CodexLogo",
            letter: "G",
            color: NSColor(red: 0.063, green: 0.639, blue: 0.498, alpha: 1.0),
            bgColor: NSColor(red: 0.02, green: 0.12, blue: 0.09, alpha: 1.0)),
    LogoDef(name: "KimiLogo",
            letter: "K",
            color: NSColor(red: 0.486, green: 0.361, blue: 0.988, alpha: 1.0),
            bgColor: NSColor(red: 0.08, green: 0.05, blue: 0.18, alpha: 1.0)),
]

let size: CGFloat = 64

for logo in logos {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    let ctx = NSGraphicsContext.current!.cgContext

    // Circle background
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    ctx.setFillColor(logo.bgColor.cgColor)
    ctx.fillEllipse(in: rect)

    // Border ring
    ctx.setStrokeColor(logo.color.cgColor)
    ctx.setLineWidth(2)
    ctx.strokeEllipse(in: rect.insetBy(dx: 1, dy: 1))

    // Inner glow ring
    ctx.setStrokeColor(logo.color.withAlphaComponent(0.3).cgColor)
    ctx.setLineWidth(1)
    ctx.strokeEllipse(in: rect.insetBy(dx: 4, dy: 4))

    // Letter
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 32, weight: .bold),
        .foregroundColor: logo.color,
    ]
    let str = NSAttributedString(string: logo.letter, attributes: attrs)
    let strSize = str.size()
    let strRect = CGRect(
        x: (size - strSize.width) / 2,
        y: (size - strSize.height) / 2,
        width: strSize.width,
        height: strSize.height
    )
    str.draw(in: strRect)

    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        print("Failed to generate \(logo.name)")
        continue
    }

    let basePath = "GitUI/Resources/Assets.xcassets/\(logo.name).imageset"
    let filePath = "\(basePath)/\(logo.name).png"
    try! png.write(to: URL(fileURLWithPath: filePath))

    let contents = """
    {
      "images" : [
        {
          "filename" : "\(logo.name).png",
          "idiom" : "universal"
        }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    """
    try! contents.write(toFile: "\(basePath)/Contents.json", atomically: true, encoding: .utf8)
    print("Generated \(logo.name)")
}

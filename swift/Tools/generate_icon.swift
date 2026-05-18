#!/usr/bin/env swift
// 生成 Branch Fork 主图标 1024x1024 PNG。
// 用法：swift swift/Tools/generate_icon.swift <output_path>
// 设计：
//   - 圆角正方形（macOS Big Sur+ squircle，corner radius ≈ 224）
//   - 径向背景：深 void 黑 → 暗墨绿（赛博朋克氛围）
//   - 主分支：竖直霓虹绿粗线
//   - 分叉分支：从主线弯出去的青色二次贝塞尔
//   - 3 个发光节点（2 绿 + 1 青），带辉光晕染
//   - 顶部细微高光（玻璃质感）

import Foundation
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outputPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "icon-1024.png"

let size: CGFloat = 1024
let cs = CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(data: nil,
                          width: Int(size),
                          height: Int(size),
                          bitsPerComponent: 8,
                          bytesPerRow: 0,
                          space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("Failed to create CGContext")
}

// MARK: - 圆角矩形剪裁

let cornerRadius: CGFloat = 224 // macOS continuous corner radius for 1024
let rect = CGRect(x: 0, y: 0, width: size, height: size)
ctx.saveGState()
let bgPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
ctx.addPath(bgPath)
ctx.clip()

// MARK: - 径向背景

let bgColors = [
    CGColor(red: 0.020, green: 0.060, blue: 0.060, alpha: 1.0),
    CGColor(red: 0.005, green: 0.020, blue: 0.040, alpha: 1.0),
    CGColor(red: 0.002, green: 0.008, blue: 0.020, alpha: 1.0)
]
let bgGradient = CGGradient(colorsSpace: cs,
                            colors: bgColors as CFArray,
                            locations: [0.0, 0.6, 1.0])!
ctx.drawRadialGradient(bgGradient,
                       startCenter: CGPoint(x: size * 0.35, y: size * 0.4),
                       startRadius: 0,
                       endCenter: CGPoint(x: size * 0.5, y: size * 0.5),
                       endRadius: size * 0.85,
                       options: [])

// MARK: - 微妙的网格 hint

ctx.setStrokeColor(CGColor(red: 0, green: 1, blue: 0.53, alpha: 0.04))
ctx.setLineWidth(1)
let gridStep: CGFloat = 64
for i in 0...Int(size / gridStep) {
    let p = CGFloat(i) * gridStep
    ctx.move(to: CGPoint(x: p, y: 0));          ctx.addLine(to: CGPoint(x: p, y: size))
    ctx.move(to: CGPoint(x: 0, y: p));          ctx.addLine(to: CGPoint(x: size, y: p))
}
ctx.strokePath()

// MARK: - Branch Fork 主结构（节点坐标系：1024×1024）

let topNode    = CGPoint(x: 320, y: 230)   // 顶部绿节点
let mainMid    = CGPoint(x: 320, y: 545)   // 主分支中点（分叉起点）
let bottomNode = CGPoint(x: 320, y: 820)   // 底部绿节点
let rightNode  = CGPoint(x: 760, y: 720)   // 右侧青节点

let neonGreen = CGColor(red: 0.000, green: 1.000, blue: 0.533, alpha: 1.0)
let neonCyan  = CGColor(red: 0.000, green: 0.831, blue: 1.000, alpha: 1.0)

// 主竖线（绿）—— 外发光层
ctx.setStrokeColor(neonGreen.copy(alpha: 0.18)!)
ctx.setLineWidth(120)
ctx.setLineCap(.round)
ctx.move(to: topNode);     ctx.addLine(to: bottomNode);  ctx.strokePath()

// 主竖线 —— 实体
ctx.setStrokeColor(neonGreen)
ctx.setLineWidth(64)
ctx.move(to: topNode);     ctx.addLine(to: bottomNode);  ctx.strokePath()

// 主竖线 —— 内部高光
ctx.setStrokeColor(CGColor(red: 0.7, green: 1, blue: 0.85, alpha: 0.55))
ctx.setLineWidth(18)
ctx.move(to: CGPoint(x: 320, y: 250)); ctx.addLine(to: CGPoint(x: 320, y: 800))
ctx.strokePath()

// 分叉曲线（青）—— 外发光
ctx.setStrokeColor(neonCyan.copy(alpha: 0.18)!)
ctx.setLineWidth(120)
ctx.move(to: mainMid)
ctx.addQuadCurve(to: rightNode, control: CGPoint(x: 320, y: 720))
ctx.strokePath()

// 分叉曲线 —— 实体
ctx.setStrokeColor(neonCyan)
ctx.setLineWidth(64)
ctx.move(to: mainMid)
ctx.addQuadCurve(to: rightNode, control: CGPoint(x: 320, y: 720))
ctx.strokePath()

// 分叉曲线 —— 内部高光
ctx.setStrokeColor(CGColor(red: 0.55, green: 0.95, blue: 1.0, alpha: 0.5))
ctx.setLineWidth(18)
ctx.move(to: CGPoint(x: 350, y: 565))
ctx.addQuadCurve(to: CGPoint(x: 730, y: 720), control: CGPoint(x: 350, y: 710))
ctx.strokePath()

// MARK: - 节点（带外发光晕染）

func drawNode(at p: CGPoint, radius: CGFloat, color: CGColor) {
    // 外发光（径向渐变）
    ctx.saveGState()
    let glowColors = [color.copy(alpha: 0.45)!, color.copy(alpha: 0)!]
    let glow = CGGradient(colorsSpace: cs, colors: glowColors as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow,
                            startCenter: p, startRadius: radius * 0.4,
                            endCenter: p,   endRadius: radius * 2.2,
                            options: [])
    ctx.restoreGState()

    // 实心圆
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: p.x - radius, y: p.y - radius,
                                width: radius * 2, height: radius * 2))

    // 内部高光
    let highlightOffset: CGFloat = radius * 0.35
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.35))
    ctx.fillEllipse(in: CGRect(x: p.x - radius * 0.5,
                                y: p.y + highlightOffset - radius * 0.3,
                                width: radius * 0.6,
                                height: radius * 0.5))

    // 中心暗心
    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.25))
    ctx.fillEllipse(in: CGRect(x: p.x - radius * 0.20,
                                y: p.y - radius * 0.20,
                                width: radius * 0.4,
                                height: radius * 0.4))
}

drawNode(at: topNode,    radius: 78, color: neonGreen)
drawNode(at: bottomNode, radius: 78, color: neonGreen)
drawNode(at: rightNode,  radius: 78, color: neonCyan)

// MARK: - 顶部玻璃高光

ctx.saveGState()
ctx.setBlendMode(.screen)
let glassColors = [
    CGColor(red: 1, green: 1, blue: 1, alpha: 0.10),
    CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
]
let glass = CGGradient(colorsSpace: cs, colors: glassColors as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(glass,
                       start: CGPoint(x: 0, y: size),
                       end:   CGPoint(x: 0, y: size * 0.55),
                       options: [])
ctx.restoreGState()

// MARK: - 边缘细微描边

ctx.restoreGState()
ctx.saveGState()
ctx.addPath(bgPath)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.08))
ctx.setLineWidth(2)
ctx.strokePath()
ctx.restoreGState()

// MARK: - 导出 PNG

guard let cgImage = ctx.makeImage() else { fatalError("makeImage failed") }
let outURL = URL(fileURLWithPath: outputPath)
guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL,
                                                 UTType.png.identifier as CFString,
                                                 1, nil) else {
    fatalError("CGImageDestination failed")
}
CGImageDestinationAddImage(dest, cgImage, nil)
guard CGImageDestinationFinalize(dest) else {
    fatalError("PNG finalize failed")
}

print("✓ Wrote icon to \(outputPath)")

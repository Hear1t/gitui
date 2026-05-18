import SwiftUI

extension ShapeStyle where Self == Color {
    /// 深 Void 黑 - 窗口主背景
    static var bgVoid:     Color { Color(red: 0.008, green: 0.016, blue: 0.039) }
    /// 面板背景
    static var bgPanel:    Color { Color(red: 0.039, green: 0.055, blue: 0.094) }
    /// 卡片背景
    static var bgCard:     Color { Color(red: 0.059, green: 0.078, blue: 0.125) }
    /// 提升的背景层
    static var bgElevated: Color { Color(red: 0.075, green: 0.094, blue: 0.149) }

    /// 霓虹绿主强调色 #00ff88
    static var cyberGreen:  Color { Color(red: 0.000, green: 1.000, blue: 0.533) }
    /// 电青次强调色 #00d4ff
    static var cyberCyan:   Color { Color(red: 0.000, green: 0.831, blue: 1.000) }
    /// 琥珀黄强调点 #f5e642
    static var cyberYellow: Color { Color(red: 0.961, green: 0.902, blue: 0.259) }
    /// 警示红 #ff3b5c
    static var cyberRed:    Color { Color(red: 1.000, green: 0.231, blue: 0.361) }

    /// 主文本 — 提亮至接近纯白 #f0f4fa
    static var textPrimary:   Color { Color(red: 0.941, green: 0.957, blue: 0.980) }
    /// 次文本 — 提亮 #b8c0d0
    static var textSecondary: Color { Color(red: 0.722, green: 0.753, blue: 0.816) }
    /// 暗淡文本 — 提亮 #7a8498
    static var textDim:       Color { Color(red: 0.478, green: 0.518, blue: 0.596) }

    static var borderDim: Color { Color.white.opacity(0.08) }
    static var borderMid: Color { Color.white.opacity(0.15) }
}

/// 时间线三色：暗红 / 琥珀黄 / 霓虹绿
enum TimelineColor: CaseIterable {
    case crimson
    case amber
    case neon

    var color: Color {
        switch self {
        case .crimson: return Color(red: 0.85, green: 0.22, blue: 0.35)  // 暗红
        case .amber:   return Color(red: 0.92, green: 0.75, blue: 0.20)  // 琥珀黄
        case .neon:    return Color(red: 0.00, green: 0.88, blue: 0.50)  // 霓虹绿
        }
    }

    static func forIndex(_ i: Int) -> TimelineColor {
        allCases[i % allCases.count]
    }
}

extension Font {
    static func display(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func tech(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

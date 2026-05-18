import SwiftUI

extension ShapeStyle where Self == Color {
    /// 深 Void 黑 - 窗口主背景 #02040a
    static var bgVoid:     Color { Color(red: 0.008, green: 0.016, blue: 0.039) }
    /// 面板背景 #0a0e18
    static var bgPanel:    Color { Color(red: 0.039, green: 0.055, blue: 0.094) }
    /// 卡片背景 #0f1420
    static var bgCard:     Color { Color(red: 0.059, green: 0.078, blue: 0.125) }
    /// 提升的背景层 #131826
    static var bgElevated: Color { Color(red: 0.075, green: 0.094, blue: 0.149) }

    /// 霓虹绿主强调色 #00ff88
    static var cyberGreen:  Color { Color(red: 0.000, green: 1.000, blue: 0.533) }
    /// 电青次强调色 #00d4ff
    static var cyberCyan:   Color { Color(red: 0.000, green: 0.831, blue: 1.000) }
    /// 琥珀黄强调点 #f5e642
    static var cyberYellow: Color { Color(red: 0.961, green: 0.902, blue: 0.259) }
    /// 警示红 #ff3b5c
    static var cyberRed:    Color { Color(red: 1.000, green: 0.231, blue: 0.361) }

    /// 主文本 #e8edf5
    static var textPrimary:   Color { Color(red: 0.910, green: 0.929, blue: 0.961) }
    /// 次文本 #9aa4b8
    static var textSecondary: Color { Color(red: 0.604, green: 0.643, blue: 0.722) }
    /// 暗淡文本 #5a6478
    static var textDim:       Color { Color(red: 0.353, green: 0.392, blue: 0.471) }

    static var borderDim: Color { Color.white.opacity(0.06) }
    static var borderMid: Color { Color.white.opacity(0.12) }
}

extension Font {
    /// 标题字体（Rajdhani 后续接入，先用 system rounded 作为占位）
    static func display(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// 代码/技术字体（JetBrains Mono 后续接入，先用 monospaced）
    static func tech(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

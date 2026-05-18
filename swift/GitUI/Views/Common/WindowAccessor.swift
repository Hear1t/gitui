import SwiftUI
import AppKit

/// 抓取当前 SwiftUI Scene 所在的 NSWindow 引用，方便对窗口做底层定制
/// （title bar 隐藏、setFrame 动画、styleMask 调整等）。
struct WindowAccessor: NSViewRepresentable {
    let onWindow: @MainActor (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            MainActor.assumeIsolated {
                onWindow(window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

extension NSWindow {
    /// 隐藏 title bar 文本，让内容延伸到 traffic light 区域（fullSizeContentView 模式）
    func configureCyberpunkChrome() {
        styleMask.insert(.fullSizeContentView)
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = false
        backgroundColor = NSColor(red: 0.008, green: 0.016, blue: 0.039, alpha: 1)
    }

    /// 动画地把窗口右边缘移动 deltaX 像素（保持左边缘不动）
    @MainActor
    func animateWidthChange(by deltaX: CGFloat, duration: TimeInterval = 0.28) {
        let target = NSRect(
            x: frame.origin.x,
            y: frame.origin.y,
            width: max(frame.width + deltaX, 480),
            height: frame.height
        )
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = duration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            ctx.allowsImplicitAnimation = true
            self.animator().setFrame(target, display: true)
        }
    }
}

import SwiftUI

/// 赛博朋克扫描线效果——叠加在主内容区上方的细水平条纹
struct ScanlineOverlay: View {
    var lineSpacing: CGFloat = 3
    var lineHeight: CGFloat = 1
    var opacity: Double = 0.05

    var body: some View {
        Canvas { context, size in
            let count = Int(size.height / lineSpacing)
            for i in 0..<count {
                let y = CGFloat(i) * lineSpacing
                let rect = CGRect(x: 0, y: y, width: size.width, height: lineHeight)
                context.fill(Path(rect), with: .color(.cyberGreen.opacity(opacity)))
            }
        }
        .allowsHitTesting(false)
        .blendMode(.screen)
    }
}

#Preview {
    ZStack {
        Color.bgVoid
        ScanlineOverlay()
    }
    .frame(width: 400, height: 300)
}

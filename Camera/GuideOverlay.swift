import SwiftUI

struct GuideOverlay: View {
    let guide: ReferenceGuide

    var body: some View {
        Canvas { context, size in
            if let bitmap = guide.learnedGuide {
                context.draw(Image(decorative: bitmap, scale: 1), in: CGRect(origin: .zero, size: size))
            }
            let transform = CGAffineTransform(a: size.width, b: 0, c: 0, d: -size.height, tx: 0, ty: size.height)
            let path = Path(guide.outline).applying(transform)
            context.stroke(path, with: .color(.black.opacity(0.42)), lineWidth: 2.5)
            context.stroke(path, with: .color(Color(red: 1, green: 0.95, blue: 0.84).opacity(0.9)), lineWidth: 1.15)
            if let angle = guide.horizon {
                let delta = tan(angle) * size.width / 2
                var line = Path()
                line.move(to: CGPoint(x: 0, y: size.height / 2 + delta))
                line.addLine(to: CGPoint(x: size.width, y: size.height / 2 - delta))
                context.stroke(line, with: .color(.white.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
            }
        }
        .clipped()
        .aspectRatio(CGFloat(guide.image.width) / CGFloat(guide.image.height), contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

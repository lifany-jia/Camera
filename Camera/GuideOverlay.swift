import AVFoundation
import SwiftUI

/// 一条橡皮擦笔迹。坐标为线稿自身的归一化坐标（0–1，原点在左上），
/// 因此线稿在画布内移动时，擦除痕迹跟着线稿一起移动。
struct EraseStroke: Equatable {
    var points: [CGPoint]
    /// 笔宽，相对线稿宽度。
    var width: CGFloat
}

struct GuideOverlay: View {
    let guide: ReferenceGuide
    /// 取景框显示和共享给观看端的线稿都用这里渲染，擦除结果一致。
    var erased: [EraseStroke] = []

    static let ivory = Color(red: 1, green: 0.95, blue: 0.84)
    static let eraserWidth: CGFloat = 0.07

    var body: some View {
        Canvas { context, size in
            if let bitmap = guide.learnedGuide {
                context.draw(Image(decorative: bitmap, scale: 1), in: CGRect(origin: .zero, size: size))
            }
            let transform = CGAffineTransform(a: size.width, b: 0, c: 0, d: -size.height, tx: 0, ty: size.height)
            let path = Path(guide.outline).applying(transform)
            context.stroke(path, with: .color(.black.opacity(0.42)), lineWidth: 2.5)
            context.stroke(path, with: .color(Self.ivory.opacity(0.9)), lineWidth: 1.15)
            if let angle = guide.horizon {
                let delta = tan(angle) * size.width / 2
                var line = Path()
                line.move(to: CGPoint(x: 0, y: size.height / 2 + delta))
                line.addLine(to: CGPoint(x: size.width, y: size.height / 2 - delta))
                context.stroke(line, with: .color(.white.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
            }
            if !erased.isEmpty {
                context.blendMode = .clear
                for stroke in erased where !stroke.points.isEmpty {
                    let style = StrokeStyle(lineWidth: stroke.width * size.width, lineCap: .round, lineJoin: .round)
                    var p = Path()
                    p.move(to: CGPoint(x: stroke.points[0].x * size.width, y: stroke.points[0].y * size.height))
                    for q in stroke.points { p.addLine(to: CGPoint(x: q.x * size.width, y: q.y * size.height)) }
                    context.stroke(p, with: .color(.black), style: style)
                }
            }
        }
        .clipped()
        .aspectRatio(CGFloat(guide.image.width) / CGFloat(guide.image.height), contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 画布宽高比。自动：画布跟随参考图（线稿）比例；其余为竖屏下的固定比例。
enum CanvasMode: String, CaseIterable, Identifiable {
    case auto, r43, r169, r11
    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "自动"
        case .r43: return "4:3"
        case .r169: return "16:9"
        case .r11: return "1:1"
        }
    }
    /// 竖屏宽高比；横屏时取倒数。自动返回 nil。
    func ratio(landscape: Bool) -> CGFloat? {
        let portrait: CGFloat
        switch self {
        case .auto: return nil
        case .r43: portrait = 3.0 / 4
        case .r169: portrait = 9.0 / 16
        case .r11: portrait = 1
        }
        return landscape ? 1 / portrait : portrait
    }
}

/// 线稿在画布中的位置：按自身比例完整放入画布（等比缩放、居中），再按 offset 平移。
enum LinePlacement {
    static func rect(canvas: CGSize, guide: CGSize, offset: CGSize) -> CGRect {
        guard canvas.width > 0, canvas.height > 0, guide.width > 0, guide.height > 0 else {
            return CGRect(origin: .zero, size: canvas)
        }
        var fit = AVMakeRect(aspectRatio: guide, insideRect: CGRect(origin: .zero, size: canvas))
        let limit = CGSize(width: max(0, canvas.width - fit.width), height: max(0, canvas.height - fit.height))
        let dx = min(max(offset.width, -limit.width / 2), limit.width / 2)
        let dy = min(max(offset.height, -limit.height / 2), limit.height / 2)
        fit.origin.x += dx
        fit.origin.y += dy
        return fit
    }

    /// 把 offset 限制在线稿不移出画布的范围内。
    static func clamp(_ offset: CGSize, canvas: CGSize, guide: CGSize) -> CGSize {
        let base = rect(canvas: canvas, guide: guide, offset: .zero)
        let moved = rect(canvas: canvas, guide: guide, offset: offset)
        return CGSize(width: moved.minX - base.minX, height: moved.minY - base.minY)
    }
}


/// 线稿的自定义变换：相对“等比放入画布并居中”的基准位置，平移 offset（点）、缩放 scale、旋转 rotation（弧度，顺时针为正，与 SwiftUI 一致）。
struct LineTransform: Equatable {
    var offset: CGSize = .zero
    var scale: CGFloat = 1
    var rotation: CGFloat = 0
    static let identity = LineTransform()
    var isIdentity: Bool { self == .identity }
}

extension LinePlacement {
    static let minScale: CGFloat = 0.3
    static let maxScale: CGFloat = 3
    /// 变换后至少留在画布内的长度（点）。
    static let minVisible: CGFloat = 44

    /// 基准矩形（offset 为零的等比居中位置）中的点，经变换后在画布中的位置。
    static func apply(_ p: CGPoint, base: CGRect, _ t: LineTransform) -> CGPoint {
        let dx = (p.x - base.midX) * t.scale, dy = (p.y - base.midY) * t.scale
        let c = cos(t.rotation), s = sin(t.rotation)
        return CGPoint(x: base.midX + t.offset.width + dx * c - dy * s,
                       y: base.midY + t.offset.height + dx * s + dy * c)
    }

    /// 画布中的点还原到基准矩形坐标（逆变换）。
    static func invert(_ p: CGPoint, base: CGRect, _ t: LineTransform) -> CGPoint {
        let dx = p.x - base.midX - t.offset.width, dy = p.y - base.midY - t.offset.height
        let c = cos(t.rotation), s = sin(t.rotation)
        let scale = max(t.scale, 0.0001)
        return CGPoint(x: base.midX + (dx * c + dy * s) / scale,
                       y: base.midY + (-dx * s + dy * c) / scale)
    }

    /// 画布中的点换成线稿归一化坐标。
    static func normalized(_ p: CGPoint, base: CGRect, _ t: LineTransform) -> CGPoint {
        let q = invert(p, base: base, t)
        return CGPoint(x: (q.x - base.minX) / max(base.width, 1), y: (q.y - base.minY) / max(base.height, 1))
    }

    /// 点是否落在变换后的线稿范围内（可外扩 margin）。
    static func contains(_ p: CGPoint, base: CGRect, _ t: LineTransform, margin: CGFloat = 0) -> Bool {
        let q = invert(p, base: base, t)
        let m = margin / max(t.scale, 0.0001)
        return base.insetBy(dx: -m, dy: -m).contains(q)
    }

    /// 变换后线稿的轴对齐外接矩形。
    static func bounds(base: CGRect, _ t: LineTransform) -> CGRect {
        let corners = [CGPoint(x: base.minX, y: base.minY), CGPoint(x: base.maxX, y: base.minY),
                       CGPoint(x: base.minX, y: base.maxY), CGPoint(x: base.maxX, y: base.maxY)]
            .map { apply($0, base: base, t) }
        let xs = corners.map(\.x), ys = corners.map(\.y)
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }

    /// 限制缩放范围，并平移使线稿至少有一部分留在画布内。
    static func clamp(_ t: LineTransform, base: CGRect, canvas: CGSize) -> LineTransform {
        var r = t
        r.scale = min(max(t.scale, minScale), maxScale)
        let b = bounds(base: base, r)
        let keepX = min(minVisible, b.width), keepY = min(minVisible, b.height)
        // 外接矩形右边至少在 keepX 处，左边至少在 canvas.width - keepX 左边。
        var dx: CGFloat = 0, dy: CGFloat = 0
        if b.maxX < keepX { dx = keepX - b.maxX }
        if b.minX > canvas.width - keepX { dx = canvas.width - keepX - b.minX }
        if b.maxY < keepY { dy = keepY - b.maxY }
        if b.minY > canvas.height - keepY { dy = canvas.height - keepY - b.minY }
        r.offset.width += dx
        r.offset.height += dy
        return r
    }
}

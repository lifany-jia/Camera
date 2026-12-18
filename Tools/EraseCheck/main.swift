import AppKit
import SwiftUI
import ImageIO
import UniformTypeIdentifiers

// 变换后擦除的离线检查：用与 App 相同的 GuideOverlay / LinePlacement / SharedFrames 代码，离屏渲染固定尺寸。

let args = CommandLine.arguments
let guidePath = args[1], refPath = args[2], outPath = args[3]
var failures = 0
func check(_ ok: Bool, _ text: String) { print((ok ? "通过 " : "失败 ") + text); if !ok { failures += 1 } }

func load(_ path: String) -> CGImage {
    let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil)!
    return CGImageSourceCreateImageAtIndex(src, 0, nil)!
}

struct Bitmap { var w: Int; var h: Int; var px: [UInt8] }

/// 画到固定尺寸的 RGBA 位图，原点左上。
func bitmap(_ image: CGImage, w: Int, h: Int) -> Bitmap {
    var px = [UInt8](repeating: 0, count: w * h * 4)
    px.withUnsafeMutableBytes { buf in
        let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return Bitmap(w: w, h: h, px: px)
}
func alpha(_ b: Bitmap, _ x: Int, _ y: Int) -> Int { Int(b.px[(y * b.w + x) * 4 + 3]) }

@MainActor func render<V: View>(_ v: V, size: CGSize) -> CGImage {
    let r = ImageRenderer(content: v.frame(width: size.width, height: size.height))
    r.scale = 1
    return r.cgImage!
}

/// 摄影师取景框中的线稿层：与 CameraApp.guideLayers 相同的摆放方式。
struct ScreenLayer: View {
    let guide: ReferenceGuide
    let erased: [EraseStroke]
    let base: CGRect
    let t: LineTransform
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            GuideOverlay(guide: guide, erased: erased)
                .frame(width: base.width, height: base.height)
                .scaleEffect(t.scale)
                .rotationEffect(.radians(t.rotation))
                .position(x: base.midX + t.offset.width, y: base.midY + t.offset.height)
        }
    }
}

func distToSegment(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
    let dx = b.x - a.x, dy = b.y - a.y
    let len2 = dx * dx + dy * dy
    let u = len2 > 0 ? max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2)) : 0
    return hypot(p.x - (a.x + u * dx), p.y - (a.y + u * dy))
}

MainActor.assumeIsolated {
    let guideImage = load(guidePath)
    let ref = load(refPath)
    let guide = ReferenceGuide(image: ref, outline: CGMutablePath(), learnedGuide: guideImage, horizon: nil, hasPeople: true, poseCount: 1)
    // 16:9 画布（竖屏 9:16），尺寸与 iPhone 17 Pro 取景框接近。
    let canvas = CGSize(width: 382, height: 679)
    let base = LinePlacement.rect(canvas: canvas, guide: CGSize(width: ref.width, height: ref.height), offset: .zero)
    print("base", base)
    let t1 = LineTransform(offset: CGSize(width: 10, height: 60), scale: 0.7, rotation: 30 * .pi / 180)
    var t2 = t1
    t2.rotation += 45 * .pi / 180
    let eraser: CGFloat = 26

    @MainActor func screen(_ erased: [EraseStroke], _ t: LineTransform) -> Bitmap {
        bitmap(render(ScreenLayer(guide: guide, erased: erased, base: base, t: t), size: canvas), w: Int(canvas.width), h: Int(canvas.height))
    }

    let clean1 = screen([], t1)
    // 在 t1 下找一条水平线段，穿过尽量多的线稿像素。
    var best: (y: Int, x0: Int, x1: Int, hits: Int) = (0, 0, 0, -1)
    for y in stride(from: 120, to: 560, by: 2) {
        for x0 in stride(from: 30, to: 230, by: 4) {
            let x1 = x0 + 120
            var hits = 0
            for x in stride(from: x0, through: x1, by: 2) where alpha(clean1, x, y) > 90 { hits += 1 }
            if hits > best.hits { best = (y, x0, x1, hits) }
        }
    }
    print("stroke screen y=\(best.y) x=\(best.x0)...\(best.x1) hits=\(best.hits)")
    let a = CGPoint(x: best.x0, y: best.y), b = CGPoint(x: best.x1, y: best.y)
    // 与 eraserLayer 相同：屏幕点经逆变换记入线稿坐标，笔宽 = 直径 / (基准宽 × 缩放)。
    let pts = stride(from: 0, through: 40, by: 1).map { i -> CGPoint in
        let f = CGFloat(i) / 40
        return LinePlacement.normalized(CGPoint(x: a.x + (b.x - a.x) * f, y: a.y), base: base, t1)
    }
    let stroke = EraseStroke(points: pts, width: eraser / (base.width * t1.scale))
    let erased1 = screen([stroke], t1)

    // 断言 1：被擦掉的像素都在屏幕空间的笔迹胶囊内，半径 = 屏幕橡皮擦圆半径 13 pt。
    func removed(_ clean: Bitmap, _ erased: Bitmap) -> [(Int, Int)] {
        var out: [(Int, Int)] = []
        for y in 0..<clean.h { for x in 0..<clean.w {
            let c = alpha(clean, x, y)
            if c > 60 && alpha(erased, x, y) < c / 3 { out.append((x, y)) }
        } }
        return out
    }
    let rem1 = removed(clean1, erased1)
    let radius = eraser / 2
    let tol: CGFloat = 1.5
    var outside = 0
    var maxDist: CGFloat = 0
    for (x, y) in rem1 {
        let d = distToSegment(CGPoint(x: CGFloat(x) + 0.5, y: CGFloat(y) + 0.5), a, b)
        maxDist = max(maxDist, d)
        if d > radius + tol { outside += 1 }
    }
    check(best.hits > 10, "笔迹穿过线稿像素：水平线上 \(best.hits) 个采样点")
    check(rem1.count > 50, "擦除生效：被擦掉的线稿像素 \(rem1.count) 个")
    check(outside == 0, "被擦掉的像素都在屏幕笔迹胶囊内（半径 \(radius) pt + \(tol)）：超出 \(outside) 个，最远 \(String(format: "%.2f", maxDist)) pt")

    // 断言 2：再旋转 45° 后，擦除缺口跟着线稿走。
    let clean2 = screen([], t2)
    let erased2 = screen([stroke], t2)
    let rem2 = removed(clean2, erased2)
    // t1 屏幕 → 线稿基准坐标 → t2 屏幕
    func map(_ p: (Int, Int)) -> CGPoint {
        let q = LinePlacement.invert(CGPoint(x: CGFloat(p.0) + 0.5, y: CGFloat(p.1) + 0.5), base: base, t1)
        return LinePlacement.apply(q, base: base, t2)
    }
    // 用距离变换式的近邻判断：rem2 建成网格集合
    func near(_ set: [(Int, Int)], _ p: CGPoint, _ r: CGFloat) -> Bool {
        for (x, y) in set where hypot(CGFloat(x) + 0.5 - p.x, CGFloat(y) + 0.5 - p.y) <= r { return true }
        return false
    }
    var matched = 0
    for p in rem1 where near(rem2, map(p), 2.5) { matched += 1 }
    var back = 0
    for p in rem2 {
        let q = LinePlacement.apply(LinePlacement.invert(CGPoint(x: CGFloat(p.0) + 0.5, y: CGFloat(p.1) + 0.5), base: base, t2), base: base, t1)
        if near(rem1, q, 2.5) { back += 1 }
    }
    let f1 = rem1.isEmpty ? 0 : Double(matched) / Double(rem1.count)
    let f2 = rem2.isEmpty ? 0 : Double(back) / Double(rem2.count)
    check(f1 > 0.9 && f2 > 0.9, "再旋转 45° 后缺口随线稿移动：原缺口映射后仍被擦掉 \(String(format: "%.1f", f1 * 100))%，新缺口映回原缺口 \(String(format: "%.1f", f2 * 100))%（原 \(rem1.count) 个，新 \(rem2.count) 个）")
    // 反向对照：如果缺口没有跟着动，原地比较应该对不上。
    var same = 0
    for p in rem1 where near(rem2, CGPoint(x: CGFloat(p.0) + 0.5, y: CGFloat(p.1) + 0.5), 2.5) { same += 1 }
    print("对照：不映射直接比较的重合率 \(String(format: "%.1f", Double(same) / Double(max(rem1.count, 1)) * 100))%")

    // 共享画面路径：SharedFrames.overlayLayer，位移换成相对画布的比例。
    let shareSize = ShareGeometry.size(canvas.width / canvas.height)
    let place = CGRect(x: base.minX / canvas.width, y: base.minY / canvas.height, width: base.width / canvas.width, height: base.height / canvas.height)
    func sharedT(_ t: LineTransform) -> LineTransform {
        var s = t; s.offset = CGSize(width: t.offset.width / canvas.width, height: t.offset.height / canvas.height); return s
    }
    @MainActor func shared(_ erased: [EraseStroke], _ t: LineTransform) -> Bitmap {
        bitmap(SharedFrames.overlayLayer(size: shareSize, guide: guide, erased: erased, placement: place, transform: sharedT(t))!,
               w: Int(shareSize.width), h: Int(shareSize.height))
    }
    let k = shareSize.width / canvas.width
    let sc1 = shared([], t1), se1 = shared([stroke], t1)
    let srem1 = removed(sc1, se1)
    let sa = CGPoint(x: a.x * k, y: a.y * k), sb = CGPoint(x: b.x * k, y: b.y * k)
    var sOut = 0; var sMax: CGFloat = 0
    for (x, y) in srem1 {
        let d = distToSegment(CGPoint(x: CGFloat(x) + 0.5, y: CGFloat(y) + 0.5), sa, sb)
        sMax = max(sMax, d)
        if d > radius * k + tol { sOut += 1 }
    }
    check(srem1.count > 50 && sOut == 0, "共享画面：擦掉 \(srem1.count) 个像素，超出笔迹胶囊（半径 \(String(format: "%.1f", radius * k)) px）\(sOut) 个，最远 \(String(format: "%.2f", sMax)) px")
    let sc2 = shared([], t2), se2 = shared([stroke], t2)
    let srem2 = removed(sc2, se2)
    // 共享画面与屏幕画面比例一致，把共享缺口缩回屏幕坐标比较
    func toScreen(_ set: [(Int, Int)]) -> [(Int, Int)] { set.map { (Int(CGFloat($0.0) / k), Int(CGFloat($0.1) / k)) } }
    let ss1 = toScreen(srem1), ss2 = toScreen(srem2)
    var m1 = 0
    for p in rem1 where near(ss1, CGPoint(x: CGFloat(p.0) + 0.5, y: CGFloat(p.1) + 0.5), 3) { m1 += 1 }
    var m2 = 0
    for p in rem2 where near(ss2, CGPoint(x: CGFloat(p.0) + 0.5, y: CGFloat(p.1) + 0.5), 3) { m2 += 1 }
    check(Double(m1) / Double(max(rem1.count, 1)) > 0.85 && Double(m2) / Double(max(rem2.count, 1)) > 0.85,
          "共享画面与取景框的擦除缺口一致：t1 \(String(format: "%.1f", Double(m1) / Double(max(rem1.count, 1)) * 100))%，再旋转后 \(String(format: "%.1f", Double(m2) / Double(max(rem2.count, 1)) * 100))%")

    // 线宽：缩放后线条是否变细（0.7 倍看起来更淡的原因）。
    func lineMass(_ b: Bitmap) -> (count: Int, sum: Int) {
        var c = 0, s = 0
        for y in 0..<b.h { for x in 0..<b.w { let v = alpha(b, x, y); if v > 20 { c += 1; s += v } } }
        return (c, s)
    }
    let ident = screen([], .identity)
    let scaled = screen([], LineTransform(offset: .zero, scale: 0.7, rotation: 0))
    let mi = lineMass(ident), ms = lineMass(scaled)
    let ratioCount = String(format: "%.2f", Double(ms.count) / Double(mi.count))
    let ratioSum = String(format: "%.2f", Double(ms.sum) / Double(mi.sum))
    print("线稿像素数：原大小 \(mi.count)，0.7 倍 \(ms.count)，比例 \(ratioCount)，面积比应为 0.49；alpha 总和比例 \(ratioSum)")

    // 证据图：左 t1 未擦，中 t1 已擦，右 t2 已擦；下方标出差异。
    func diffImage(_ clean: Bitmap, _ erased: Bitmap) -> CGImage {
        var px = clean.px
        for i in stride(from: 0, to: px.count, by: 4) {
            let c = Int(clean.px[i + 3]), e = Int(erased.px[i + 3])
            if c > 60 && e < c / 3 { px[i] = 255; px[i+1] = 40; px[i+2] = 40; px[i+3] = 255 }
            else { px[i] = UInt8(c); px[i+1] = UInt8(c); px[i+2] = UInt8(c); px[i+3] = 255 }
        }
        let ctx = CGContext(data: &px, width: clean.w, height: clean.h, bitsPerComponent: 8, bytesPerRow: clean.w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return ctx.makeImage()!
    }
    func onBlack(_ b: Bitmap) -> CGImage {
        var px = b.px
        for i in stride(from: 0, to: px.count, by: 4) { px[i+3] = 255 }
        let ctx = CGContext(data: &px, width: b.w, height: b.h, bitsPerComponent: 8, bytesPerRow: b.w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return ctx.makeImage()!
    }
    let tiles: [(CGImage, String)] = [
        (onBlack(clean1), "t1"), (onBlack(erased1), "t1 erased"), (diffImage(clean1, erased1), "diff"),
        (onBlack(erased2), "t2 erased"), (diffImage(clean2, erased2), "diff t2"),
        (onBlack(se1), "shared"),
    ]
    let W = Int(canvas.width), H = Int(canvas.height)
    let sheet = CGContext(data: nil, width: W * 3, height: H * 2, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    sheet.setFillColor(CGColor(gray: 0, alpha: 1)); sheet.fill(CGRect(x: 0, y: 0, width: W * 3, height: H * 2))
    for (i, tile) in tiles.enumerated() {
        let col = i % 3, row = i / 3
        let rect = CGRect(x: col * W, y: (1 - row) * H, width: W, height: H)
        if i == 5 {
            let sw = Int(shareSize.width), sh = Int(shareSize.height)
            sheet.draw(tile.0, in: CGRect(x: CGFloat(col * W) + CGFloat(W - sw) / 2, y: CGFloat((1 - row) * H) + CGFloat(H - sh) / 2, width: CGFloat(sw), height: CGFloat(sh)))
        } else {
            sheet.draw(tile.0, in: rect)
        }
    }
    // 在差异图上画出预期的屏幕笔迹胶囊轮廓
    sheet.setStrokeColor(CGColor(red: 0.2, green: 1, blue: 0.3, alpha: 0.9)); sheet.setLineWidth(1)
    let dx0 = CGFloat(2 * W)
    sheet.move(to: CGPoint(x: dx0 + a.x, y: CGFloat(H) + CGFloat(H) - a.y - radius))
    sheet.addLine(to: CGPoint(x: dx0 + b.x, y: CGFloat(H) + CGFloat(H) - a.y - radius))
    sheet.move(to: CGPoint(x: dx0 + a.x, y: CGFloat(2 * H) - a.y + radius))
    sheet.addLine(to: CGPoint(x: dx0 + b.x, y: CGFloat(2 * H) - a.y + radius))
    sheet.strokePath()
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, sheet.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
    print(failures == 0 ? "擦除变换检查全部通过" : "擦除变换检查失败 \(failures) 项")
    exit(failures == 0 ? 0 : 1)
}


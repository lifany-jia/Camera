
@_silgen_name("gv3_features") func gv3_features(_ small: UnsafePointer<UInt8>, _ person: UnsafePointer<UInt8>, _ fg: UnsafePointer<UInt8>, _ axes: UnsafePointer<UInt8>, _ region: UnsafePointer<UInt8>, _ heat: UnsafePointer<Float>, _ n: Int32, _ x: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_field1") func gv3_field1(_ sm: UnsafePointer<Float>, _ peak: UnsafePointer<Float>, _ wide: UnsafePointer<Float>, _ hand: UnsafePointer<Float>, _ n: Int32, _ field: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_field2") func gv3_field2(_ gy: UnsafePointer<Float>, _ gx: UnsafePointer<Float>, _ yy: UnsafePointer<Float>, _ yx: UnsafePointer<Float>, _ xy: UnsafePointer<Float>, _ xx: UnsafePointer<Float>, _ hand: UnsafePointer<Float>, _ n: Int32, _ field: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_threshold") func gv3_threshold(_ v: UnsafePointer<Float>, _ n: Int32, _ t: Float, _ on: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_keep") func gv3_keep(_ groups: UnsafePointer<Int32>, _ counts: UnsafePointer<Int32>, _ n: Int32, _ minCount: Int32, _ keep: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_drop") func gv3_drop(_ keep: UnsafePointer<Float>, _ n: Int32, _ value: Float, _ field: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_alpha") func gv3_alpha(_ v: UnsafePointer<Float>, _ n: Int32, _ out: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_grey") func gv3_grey(_ x: UnsafePointer<Float>, _ n: Int32, _ grey: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_pair") func gv3_pair(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ n: Int32, _ mode: Int32, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_copy") func gv3_copy(_ src: UnsafePointer<Float>, _ n: Int32, _ dst: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_attenuate") func gv3_attenuate(_ p: UnsafePointer<Float>, _ c1: UnsafePointer<Float>, _ c2: UnsafePointer<Float>, _ energy: UnsafePointer<Float>, _ person: UnsafePointer<Float>, _ detail: UnsafePointer<Float>, _ handMax: UnsafePointer<Float>, _ axis: UnsafePointer<Float>, _ n: Int32, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_u8_to_f") func gv3_u8_to_f(_ src: UnsafePointer<UInt8>, _ n: Int32, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_gt") func gv3_gt(_ src: UnsafePointer<Float>, _ n: Int32, _ t: Float, _ value: Float, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_scale01_u8") func gv3_scale01_u8(_ src: UnsafePointer<Float>, _ n: Int32, _ out: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_face_blend") func gv3_face_blend(_ alpha: UnsafePointer<UInt8>, _ w: Int32, _ mask: UnsafePointer<UInt8>, _ fade: UnsafePointer<Float>, _ lines: UnsafePointer<UInt8>, _ x0: Int32, _ y0: Int32, _ cw: Int32, _ ch: Int32, _ out: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_hand_prior_post") func gv3_hand_prior_post(_ best: UnsafePointer<Double>, _ n: Int32, _ sigma: Double, _ plane: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_region_post") func gv3_region_post(_ best: UnsafePointer<Double>, _ n: Int32, _ radius: Double, _ weight: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_composite") func gv3_composite(_ a: UnsafePointer<UInt8>, _ b: UnsafePointer<UInt8>, _ mask: UnsafePointer<UInt8>, _ n: Int32, _ out: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_rgba") func gv3_rgba(_ alpha: UnsafePointer<UInt8>, _ n: Int32, _ r: UInt8, _ g: UInt8, _ b: UInt8, _ rgba: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_pack") func gv3_pack(_ x: UnsafePointer<Float>, _ w: Int32, _ h: Int32, _ pw: Int32, _ ph: Int32, _ input: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_unpack") func gv3_unpack(_ values: UnsafePointer<Float>, _ s2: Int32, _ s3: Int32, _ w: Int32, _ h: Int32, _ result: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_disks") func gv3_disks(_ pts: UnsafePointer<Double>, _ count: Int32, _ radius: Double, _ w: Int32, _ h: Int32, _ mask: UnsafeMutablePointer<UInt8>)
// C 像素内核（GuideV3Kernels.c）。C 即使在 Debug（-O0）下也很快，结果与原 Swift 逐位一致。
@_silgen_name("gv3_resample8") func gv3_resample8(_ src: UnsafePointer<UInt8>, _ w: Int32, _ h: Int32, _ bands: Int32, _ out: UnsafeMutablePointer<UInt8>, _ ow: Int32, _ oh: Int32, _ hmin: UnsafePointer<Int32>, _ hn: UnsafePointer<Int32>, _ hk: UnsafePointer<Int32>, _ hoff: UnsafePointer<Int32>, _ vmin: UnsafePointer<Int32>, _ vn: UnsafePointer<Int32>, _ vk: UnsafePointer<Int32>, _ voff: UnsafePointer<Int32>)
@_silgen_name("gv3_resampleF") func gv3_resampleF(_ src: UnsafePointer<Float>, _ w: Int32, _ h: Int32, _ out: UnsafeMutablePointer<Float>, _ ow: Int32, _ oh: Int32, _ hmin: UnsafePointer<Int32>, _ hn: UnsafePointer<Int32>, _ hk: UnsafePointer<Double>, _ hoff: UnsafePointer<Int32>, _ vmin: UnsafePointer<Int32>, _ vn: UnsafePointer<Int32>, _ vk: UnsafePointer<Double>, _ voff: UnsafePointer<Int32>)
@_silgen_name("gv3_maximum") func gv3_maximum(_ v: UnsafePointer<Float>, _ w: Int32, _ h: Int32, _ size: Int32, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_correlate_rows") func gv3_correlate_rows(_ src: UnsafePointer<Float>, _ w: Int32, _ h: Int32, _ k: UnsafePointer<Float>, _ r: Int32, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_gradient") func gv3_gradient(_ v: UnsafePointer<Float>, _ w: Int32, _ h: Int32, _ gy: UnsafeMutablePointer<Float>, _ gx: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_smooth") func gv3_smooth(_ a: UnsafePointer<Float>, _ w: Int32, _ h: Int32, _ u: UnsafePointer<Float>, _ v: UnsafePointer<Float>, _ e: UnsafePointer<Float>, _ out: UnsafeMutablePointer<Float>)
@_silgen_name("gv3_gaussian_blur") func gv3_gaussian_blur(_ src: UnsafePointer<UInt8>, _ w: Int32, _ h: Int32, _ radius: Float, _ out: UnsafeMutablePointer<UInt8>)
@_silgen_name("gv3_nearest") func gv3_nearest(_ seeds: UnsafePointer<Int32>, _ count: Int32, _ w: Int32, _ h: Int32, _ best: UnsafeMutablePointer<Double>)
@_silgen_name("gv3_label") func gv3_label(_ on: UnsafePointer<UInt8>, _ w: Int32, _ h: Int32, _ groups: UnsafeMutablePointer<Int32>, _ counts: UnsafeMutablePointer<Int32>) -> Int32

import Accelerate
import CoreGraphics
import CoreImage
import CoreML
import Foundation
import ImageIO
import Vision

/// GuideNet V3 F-1848 加局部纹理抑制和手区保护，移植自离线方案（d0a58a6）：
/// - 输入：round_train.item、semantic_inputs.features/face_prior、guide_v2.add_region、guide_v3.sample/hand_prior、v3_recover.repair
/// - 渲染：v3_mobile.render、v3_blend.smooth、v3_texture.attenuate、hand_study.regions、v3_preview.protected、face_overlay
/// 数值细节按 Pillow 11.3（重采样、盒式高斯、合成）与 SciPy 1.13（gaussian_filter、maximum_filter、map_coordinates、label）实现。
/// 只做逐像素概率场计算，不提取骨架、中心线或路径。
enum GuideV3 {
    struct Point { var x: Double; var y: Double; var c: Double }
    /// 归一化坐标，原点在左上。
    struct Face { var jaw: [Point]; var left: [Point]; var right: [Point]; var nose: [Point] }
    struct Mask { var w: Int; var h: Int; var v: [UInt8] }
    struct Observations {
        var hands: [[Point]]
        var faces: [Face]
        var person: Mask
        var foreground: Mask
        var hasPerson: Bool { person.v.contains { $0 >= 128 } }
    }
    struct Features { var w: Int; var h: Int; var x: [Float] }  // 8×h×w
    struct Timing { var vision = 0.0, features = 0.0, model = 0.0, render = 0.0 }

    static let ink: (UInt8, UInt8, UInt8) = (255, 243, 219)

    // MARK: - 整体流程

    /// 原始照片数据 → 1536 长边透明线稿。
    static func guide(data: Data, model: MLModel) throws -> (image: CGImage, hasPerson: Bool, timing: Timing) {
        var timing = Timing()
        var start = CFAbsoluteTimeGetCurrent()
        let photo = try decode(data)
        let observations = try observe(photo, data: data)
        timing.vision = CFAbsoluteTimeGetCurrent() - start
        start = CFAbsoluteTimeGetCurrent()
        let features = try prepare(photo: photo, observations: observations)
        timing.features = CFAbsoluteTimeGetCurrent() - start
        start = CFAbsoluteTimeGetCurrent()
        let p = try probability(features, model: model)
        timing.model = CFAbsoluteTimeGetCurrent() - start
        start = CFAbsoluteTimeGetCurrent()
        let size = contain(photo.width, photo.height, 1536)
        let alpha = render(p, features: features, hands: observations.hands, faces: observations.faces, size: size)
        let image = try makeImage(alpha, size.w, size.h)
        timing.render = CFAbsoluteTimeGetCurrent() - start
        return (image, observations.hasPerson, timing)
    }

    static func loadModel() throws -> MLModel {
        guard let url = Bundle.main.url(forResource: "GuideNetV3", withExtension: "mlmodelc") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let config = MLModelConfiguration()
        // 模型以 float32 导出；ANE 只跑半精度，限定 CPU/GPU 保持与离线结果一致。
        config.computeUnits = .cpuAndGPU
        return try MLModel(contentsOf: url, configuration: config)
    }

    /// 按 EXIF 方向转正的全尺寸图像，相当于 ImageOps.exif_transpose。
    static func decode(_ data: Data) throws -> CGImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int, let h = props[kCGImagePropertyPixelHeight] as? Int,
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: max(w, h)
              ] as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
        return image
    }

    /// 与 Tools/GuideStudy/Landmarks.swift 相同的 Vision 请求。
    /// 有原始文件数据时交给 Vision 自己解码（与离线缓存 Landmarks.swift 的 url 入口一致）。
    static func observe(_ image: CGImage, data: Data? = nil) throws -> Observations {
        let handler = data.map { VNImageRequestHandler(data: $0) } ?? VNImageRequestHandler(cgImage: image)
        let hands = VNDetectHumanHandPoseRequest()
        hands.maximumHandCount = 8
        let face = VNDetectFaceLandmarksRequest()
        let objects = VNGenerateForegroundInstanceMaskRequest()
        let person = VNGeneratePersonSegmentationRequest()
        person.qualityLevel = .accurate
        try handler.perform([hands, face, objects, person])
        guard let personBuffer = person.results?.first?.pixelBuffer else { throw CocoaError(.coderInvalidValue) }
        let personMask = try mask(personBuffer)
        var foreground = Mask(w: image.width, h: image.height, v: [UInt8](repeating: 0, count: image.width*image.height))
        if let instance = objects.results?.first {
            foreground = try mask(instance.generateScaledMaskForImage(forInstances: instance.allInstances, from: handler))
        }
        let handPoints: [[Point]] = try (hands.results ?? []).map { observation in
            try observation.recognizedPoints(.all).values.compactMap { p in
                p.confidence > 0.18 ? Point(x: Double(p.location.x), y: 1-Double(p.location.y), c: Double(p.confidence)) : nil
            }
        }
        let faces: [Face] = (face.results ?? []).compactMap { f in
            guard let l = f.landmarks else { return nil }
            func pts(_ r: VNFaceLandmarkRegion2D?) -> [Point] {
                (r?.normalizedPoints ?? []).map {
                    Point(x: Double(f.boundingBox.minX + $0.x*f.boundingBox.width),
                          y: Double(1 - f.boundingBox.minY - $0.y*f.boundingBox.height), c: 1)
                }
            }
            return Face(jaw: pts(l.faceContour), left: pts(l.leftEye), right: pts(l.rightEye), nose: pts(l.noseCrest))
        }
        return Observations(hands: handPoints, faces: faces, person: personMask, foreground: foreground)
    }

    /// 与离线缓存一致：经 CIContext 按 L8、DeviceGray 输出。
    static func mask(_ buffer: CVPixelBuffer) throws -> Mask {
        let image = CIImage(cvPixelBuffer: buffer)
        let w = Int(image.extent.width), h = Int(image.extent.height)
        var bytes = [UInt8](repeating: 0, count: w*h)
        CIContext().render(image, toBitmap: &bytes, rowBytes: w, bounds: image.extent,
                           format: .L8, colorSpace: CGColorSpaceCreateDeviceGray())
        return Mask(w: w, h: h, v: bytes)
    }

    // MARK: - 输入特征（768 长边，8 通道）

    static func contain(_ w: Int, _ h: Int, _ side: Int) -> (w: Int, h: Int) {
        if w == h { return (side, side) }
        if w > h { return (side, Int((Double(h)/Double(w)*Double(side)).rounded(.toNearestOrEven))) }
        return (Int((Double(w)/Double(h)*Double(side)).rounded(.toNearestOrEven)), side)
    }

    /// 读取原始 RGB 字节，不做色彩管理（与 PIL convert("RGB") 一致）。
    static func rgbBytes(_ image: CGImage) throws -> [UInt8] {
        let w = image.width, h = image.height
        var space = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        if space.model != .rgb { space = CGColorSpace(name: CGColorSpace.sRGB)! }
        var rgba = [UInt8](repeating: 0, count: w*h*4)
        try rgba.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                          bytesPerRow: w*4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
            else { throw CocoaError(.coderInvalidValue) }
            context.interpolationQuality = .none
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        return rgba
    }

    static func prepare(photo: CGImage, observations o: Observations) throws -> Features {
        let size = contain(photo.width, photo.height, 768)
        let w = size.w, h = size.h, n = w*h
        let rgba = try rgbBytes(photo)
        let small = Pil.resample8(rgba, photo.width, photo.height, bands: 4, w, h, filter: .bicubic)
        let person = Pil.resample8(o.person.v, o.person.w, o.person.h, bands: 1, w, h, filter: .bicubic)
        let fg = Pil.resample8(o.foreground.v, o.foreground.w, o.foreground.h, bands: 1, w, h, filter: .bicubic)
        let axes = facePrior(o.faces, w, h)
        let region = handRegion(o.hands, w, h)
        let heat = handPrior(o.hands, w, h)
        var x = [Float](repeating: 0, count: 8*n)
        // v3_recover.repair：人物置信度 .55–.90 线性补进前景。
        gv3_features(small, person, fg, axes, region, heat, Int32(n), &x)
        return Features(w: w, h: h, x: x)
    }

    /// semantic_inputs.face_prior：3 倍画布上画脸轴，Lanczos 缩回。
    static func facePrior(_ faces: [Face], _ w: Int, _ h: Int) -> [UInt8] {
        let canvas = Canvas(3*w, 3*h)
        for face in faces {
            guard !face.jaw.isEmpty, !face.left.isEmpty, !face.right.isEmpty, !face.nose.isEmpty else { continue }
            let s = V(Double(w), Double(h))
            let jaw = face.jaw.map { V($0.x, $0.y)*s }, nose = face.nose.map { V($0.x, $0.y)*s }
            let eyes = mean(face.right.map { V($0.x, $0.y)*s }) - mean(face.left.map { V($0.x, $0.y)*s })
            guard eyes.norm >= 5 else { continue }
            let tangent = eyes/eyes.norm, down = V(-tangent.y, tangent.x)
            let center = nose[0], chin = jaw[jaw.count/2]
            let height = (chin-center).dot(down)
            guard height >= 7 else { continue }
            let spans = jaw.map { ($0-center).dot(tangent) }
            let hi = spans.max()!, lo = spans.min()!
            canvas.line(jaw.map { $0*3 }, value: 190, width: 5)
            let curve = (0..<41).map { i -> V in
                let v = -1 + 2*Double(i)/40
                return center + tangent*(v*(v > 0 ? hi : -lo)*0.93) - down*(v*v*0.085*height)
            }
            canvas.line(curve.map { $0*3 }, value: 255, width: 5)
            canvas.line([center - down*(0.75*height), center, nose[min(2, nose.count-1)], chin].map { $0*3 }, value: 255, width: 5)
        }
        return Pil.resample8(canvas.pixels, 3*w, 3*h, bands: 1, w, h, filter: .lanczos)
    }

    /// guide_v2.add_region：手点圆盘，Pillow GaussianBlur(6)。
    static func handRegion(_ hands: [[Point]], _ w: Int, _ h: Int) -> [UInt8] {
        var mask = [UInt8](repeating: 0, count: w*h)
        for hand in hands {
            let pts = hand.filter { $0.c >= 0.35 }.map { V($0.x*Double(w), $0.y*Double(h)) }
            guard pts.count >= 6 else { continue }
            let radius = min(max(ptp(pts)*0.45, 12), 60)
            var flat: [Double] = []
            for p in pts { flat.append(p.x); flat.append(p.y) }
            gv3_disks(flat, Int32(pts.count), radius, Int32(w), Int32(h), &mask)
        }
        return Pil.gaussianBlur(mask, w, h, radius: 6)
    }

    /// guide_v3.hand_prior：到手点像素的欧氏距离的高斯响应。
    static func handPrior(_ hands: [[Point]], _ w: Int, _ h: Int) -> [Float] {
        var plane = [Float](repeating: 0, count: w*h)
        for hand in hands {
            let pts = hand.filter { $0.c >= 0.32 }.map { V($0.x*Double(w), $0.y*Double(h)) }
            guard pts.count >= 6 else { continue }
            let sigma = min(max(ptp(pts)*0.105, 2), Double(max(w, h))*0.035)
            let seeds = pts.map { (min(max(Int($0.x.rounded(.toNearestOrEven)), 0), w-1), min(max(Int($0.y.rounded(.toNearestOrEven)), 0), h-1)) }
            var flat: [Int32] = []
            for (sx, sy) in seeds { flat.append(Int32(sx)); flat.append(Int32(sy)) }
            var best = [Double](repeating: 0, count: w*h)
            gv3_nearest(flat, Int32(seeds.count), Int32(w), Int32(h), &best)
            gv3_hand_prior_post(best, Int32(w*h), sigma, &plane)
        
        }
        return plane
    }

    // MARK: - 模型

    static func probability(_ f: Features, model: MLModel) throws -> [Float] {
        let pw = (f.w+15)/16*16, ph = (f.h+15)/16*16
        let array = try MLMultiArray(shape: [1, 8, NSNumber(value: ph), NSNumber(value: pw)], dataType: .float32)
        let input = array.dataPointer.assumingMemoryBound(to: Float.self)
        input.initialize(repeating: 0, count: array.count)
        let n = f.w*f.h
        gv3_pack(f.x, Int32(f.w), Int32(f.h), Int32(pw), Int32(ph), input)
        let out = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["features": array]))
        guard let p = out.featureValue(for: "probability")?.multiArrayValue else { throw CocoaError(.coderInvalidValue) }
        let strides = p.strides.map(\.intValue)
        var result = [Float](repeating: 0, count: n)
        if p.dataType == .float32 {
            let values = p.dataPointer.assumingMemoryBound(to: Float.self)
            gv3_unpack(values, Int32(strides[2]), Int32(strides[3]), Int32(f.w), Int32(f.h), &result)
        } else {
            for y in 0..<f.h { for x in 0..<f.w { result[y*f.w+x] = p[[0, 0, NSNumber(value: y), NSNumber(value: x)]].floatValue } }
        }
        return result
    }

    // MARK: - 渲染

    /// v3_texture 中 F 的路径：未过滤与局部抑制两次渲染按手周保护合成，再加脸轴并保护遮脸的手。返回透明度。
    static func render(_ p: [Float], features f: Features, hands: [[Point]], faces: [Face], size: (w: Int, h: Int)) -> [UInt8] {
        let w = f.w, h = f.h, n = w*h
        let p0 = Plane(w, h, p)
        let hand = Plane(w, h, Array(f.x[6*n..<7*n]))
        let raw = renderField(p0, hand: hand, size: size)
        let filtered = renderField(attenuate(p0, f), hand: hand, size: size)
        let roi = regions(hands, w, h)
        var roiMask = Plane(w, h)
        gv3_gt(roi.v, Int32(w*h), 0.15, 1, &roiMask.v)
        let guardPlane = roiMask.maximum(23).gaussian(3)
        var guardMask = [UInt8](repeating: 0, count: size.w*size.h)
        let guardResized = guardPlane.resized(size.w, size.h)
        gv3_scale01_u8(guardResized.v, Int32(size.w*size.h), &guardMask)
        let layer = Pil.composite(raw, filtered, guardMask)
        let axes = faceOverlay(layer, faces, size.w, size.h)
        let heat = Plane(w, h, Array(f.x[7*n..<8*n])).map { min(max(($0-0.09)*4, 0), 1) }
        var protect = [UInt8](repeating: 0, count: size.w*size.h)
        let heatResized = heat.resized(size.w, size.h)
        gv3_scale01_u8(heatResized.v, Int32(size.w*size.h), &protect)
        return Pil.composite(layer, axes, protect)
    }

    /// v3_mobile.render
    static func renderField(_ p: Plane, hand: Plane, size: (w: Int, h: Int)) -> [UInt8] {
        let sm = smooth(smooth(p.gaussian(0.85)))
        let peak = sm.maximum(7).gaussian(0.7)
        let wide = sm.gaussian(6)
        var field = Plane(p.w, p.h)
        gv3_field1(sm.v, peak.v, wide.v, hand.v, Int32(p.w*p.h), &field.v)
        let (gy, gx) = sm.gradient()
        let (yy, yx) = gy.gradient()
        let (xy, xx) = gx.gradient()
        gv3_field2(gy.v, gx.v, yy.v, yx.v, xy.v, xx.v, hand.v, Int32(p.w*p.h), &field.v)
        var on = [UInt8](repeating: 0, count: p.w*p.h)
        gv3_threshold(field.v, Int32(p.w*p.h), -0.0005, &on)
        let (groups, counts) = labelBytes(on, p.w, p.h)
        var keepMask = Plane(p.w, p.h)
        gv3_keep(groups, counts, Int32(p.w*p.h), 34, &keepMask.v)
        let keep = keepMask.maximum(3)
        gv3_drop(keep.v, Int32(p.w*p.h), -0.04, &field.v)
        let resized = field.resized(size.w, size.h)
        var alpha = [UInt8](repeating: 0, count: size.w*size.h)
        gv3_alpha(resized.v, Int32(size.w*size.h), &alpha)
        return alpha
    }

    /// v3_blend.smooth：沿概率场结构张量的法向做加权平均。
    static func smooth(_ a: Plane) -> Plane {
        let (dy, dx) = a.gaussian(1).gradient()
        var u0 = Plane(a.w, a.h), v0 = Plane(a.w, a.h), e0 = Plane(a.w, a.h)
        gv3_pair(dx.v, dy.v, Int32(a.w*a.h), 1, &u0.v)
        gv3_pair(dx.v, dy.v, Int32(a.w*a.h), 2, &v0.v)
        gv3_pair(dx.v, dy.v, Int32(a.w*a.h), 0, &e0.v)
        let u = u0.gaussian(2), v = v0.gaussian(2), e = e0.gaussian(2)
        var out = Plane(a.w, a.h)
        gv3_smooth(a.v, Int32(a.w), Int32(a.h), u.v, v.v, e.v, &out.v)
        return out
    }

    /// v3_texture.attenuate：人物内部、方向分散的高频细节处压低概率，避开手和脸轴。
    static func attenuate(_ p: Plane, _ f: Features) -> Plane {
        let w = f.w, h = f.h, n = w*h
        var grey = Plane(w, h)
        gv3_grey(f.x, Int32(n), &grey.v)
        let (y, z) = grey.gaussian(1).gradient()
        var en0 = Plane(w, h), c10 = Plane(w, h), c20 = Plane(w, h)
        gv3_pair(y.v, z.v, Int32(n), 0, &en0.v)
        gv3_pair(y.v, z.v, Int32(n), 1, &c10.v)
        gv3_pair(y.v, z.v, Int32(n), 2, &c20.v)
        let energy = en0.gaussian(10), c1 = c10.gaussian(10), c2 = c20.gaussian(10)
        let g2 = grey.gaussian(2)
        var d0 = Plane(w, h)
        gv3_pair(grey.v, g2.v, Int32(n), 3, &d0.v)
        let detail = d0.gaussian(10)
        var personP = Plane(w, h), handP = Plane(w, h), axisP = Plane(w, h)
        f.x.withUnsafeBufferPointer { fx in
            gv3_copy(fx.baseAddress! + 3*n, Int32(n), &personP.v)
            gv3_copy(fx.baseAddress! + 6*n, Int32(n), &handP.v)
            gv3_copy(fx.baseAddress! + 5*n, Int32(n), &axisP.v)
        }
        let person = personP.gaussian(9)
        let handMax = handP.maximum(51)
        let axis = axisP.gaussian(5)
        var out = p
        gv3_attenuate(p.v, c1.v, c2.v, energy.v, person.v, detail.v, handMax.v, axis.v, Int32(n), &out.v)
        return out
    }

    /// hand_study.regions：手周平滑区域，用于保护手部笔画不被局部抑制。
    static func regions(_ hands: [[Point]], _ w: Int, _ h: Int) -> Plane {
        var weight = Plane(w, h)
        for hand in hands {
            guard hand.count >= 10, hand.map(\.c).reduce(0, +)/Double(hand.count) >= 0.28 else { continue }
            let pts = hand.map { V($0.x*Double(w), $0.y*Double(h)) }
            let radius = min(max(ptp(pts)*0.32, 18), 58)
            let seeds = pts.map { (min(max(Int($0.x.rounded(.toNearestOrEven)), 0), w-1), min(max(Int($0.y.rounded(.toNearestOrEven)), 0), h-1)) }
            var flat: [Int32] = []
            for (sx, sy) in seeds { flat.append(Int32(sx)); flat.append(Int32(sy)) }
            var best = [Double](repeating: 0, count: w*h)
            gv3_nearest(flat, Int32(seeds.count), Int32(w), Int32(h), &best)
            gv3_region_post(best, Int32(w*h), radius, &weight.v)
        }
        return weight
    }

    /// face_overlay：淡化脸内原笔画，画上脸轴；返回新的透明度。
    static func faceOverlay(_ alpha: [UInt8], _ faces: [Face], _ w: Int, _ h: Int) -> [UInt8] {
        let s = V(Double(w), Double(h))
        var shapes: [(polygon: [V], strokes: [[V]])] = []
        for face in faces {
            guard !face.jaw.isEmpty, !face.left.isEmpty, !face.right.isEmpty, !face.nose.isEmpty else { continue }
            let jaw = face.jaw.map { V($0.x, $0.y)*s }, nose = face.nose.map { V($0.x, $0.y)*s }
            let eye = mean(face.right.map { V($0.x, $0.y)*s }) - mean(face.left.map { V($0.x, $0.y)*s })
            guard eye.norm >= 15, nose.count >= 3 else { continue }
            let tangent = eye/eye.norm, down = V(-tangent.y, tangent.x)
            let center = nose[0], chin = jaw[jaw.count/2]
            let height = (chin-center).dot(down)
            guard height >= 21 else { continue }
            let spans = jaw.map { ($0-center).dot(tangent) }
            let hi = spans.max()!, lo = spans.min()!
            let upper = [jaw[jaw.count-1] - down*(0.38*height), center - down*(0.82*height), jaw[0] - down*(0.38*height)]
            let curve = (0..<40).map { i -> V in
                let v = -1 + 2*Double(i)/39
                return center + tangent*(v*(v > 0 ? hi : -lo)*0.92) - down*(0.085*height*v*v)
            }
            shapes.append((jaw + upper, [jaw, curve, [center - down*(0.58*height), center, nose[2], chin]]))
        }
        guard !shapes.isEmpty else { return alpha }
        // 只在脸部外接框（留 32 px 余量）内计算；框外 fade 与轴线都为 0，结果与整幅计算相同。
        let all = shapes.flatMap { $0.polygon + $0.strokes.flatMap { $0 } }
        let x0 = max(0, Int(all.map(\.x).min()!) - 32), y0 = max(0, Int(all.map(\.y).min()!) - 32)
        let x1 = min(w, Int(all.map(\.x).max()!) + 33), y1 = min(h, Int(all.map(\.y).max()!) + 33)
        guard x0 < x1, y0 < y1 else { return alpha }
        let cw = x1 - x0, ch = y1 - y0, shift = V(Double(x0), Double(y0))
        let mask = Canvas(cw, ch), axes = Canvas(2*cw, 2*ch)
        for shape in shapes {
            mask.polygon(shape.polygon.map { $0 - shift }, value: 255)
            for stroke in shape.strokes { axes.line(stroke.map { ($0 - shift)*2 }, value: 215, width: 7) }
        }
        var fadeIn = Plane(cw, ch)
        gv3_u8_to_f(mask.pixels, Int32(cw*ch), &fadeIn.v)
        let fade = fadeIn.maximum(23).gaussian(3)
        let lines = Pil.resample8(axes.pixels, 2*cw, 2*ch, bands: 1, cw, ch, filter: .lanczos)
        var out = alpha
        gv3_face_blend(alpha, Int32(w), mask.pixels, fade.v, lines, Int32(x0), Int32(y0), Int32(cw), Int32(ch), &out)
        return out
    }

    static func png(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let d = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(d, image, nil)
        return CGImageDestinationFinalize(d) ? data as Data : nil
    }

    static func grayPNG(_ m: Mask) -> Data? {
        guard let provider = CGDataProvider(data: Data(m.v) as CFData),
              let image = CGImage(width: m.w, height: m.h, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: m.w,
                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        return png(image)
    }

    static func makeImage(_ alpha: [UInt8], _ w: Int, _ h: Int) throws -> CGImage {
        var rgba = [UInt8](repeating: 0, count: w*h*4)
        gv3_rgba(alpha, Int32(w*h), ink.0, ink.1, ink.2, &rgba)
        guard let provider = CGDataProvider(data: Data(rgba) as CFData),
              let image = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w*4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { throw CocoaError(.coderInvalidValue) }
        return image
    }

    // MARK: - 8 连通标记（scipy.ndimage.label，structure=ones((3,3))）

    static func labelBytes(_ on: [UInt8], _ w: Int, _ h: Int) -> ([Int32], [Int32]) {
        var g = [Int32](repeating: 0, count: w*h)
        var c = [Int32](repeating: 0, count: w*h+1)
        let id = gv3_label(on, Int32(w), Int32(h), &g, &c)
        return (g, Array(c[0...Int(id)]))
    }

    // MARK: - 小工具

    struct V {
        var x: Double, y: Double
        init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
        static func + (a: V, b: V) -> V { V(a.x+b.x, a.y+b.y) }
        static func - (a: V, b: V) -> V { V(a.x-b.x, a.y-b.y) }
        static func * (a: V, b: V) -> V { V(a.x*b.x, a.y*b.y) }
        static func * (a: V, k: Double) -> V { V(a.x*k, a.y*k) }
        static func / (a: V, k: Double) -> V { V(a.x/k, a.y/k) }
        func dot(_ b: V) -> Double { x*b.x + y*b.y }
        var norm: Double { (x*x+y*y).squareRoot() }
    }

    static func mean(_ p: [V]) -> V { p.reduce(V(0, 0), +)/Double(p.count) }
    static func ptp(_ p: [V]) -> Double {
        let xs = p.map(\.x), ys = p.map(\.y)
        return max(xs.max()! - xs.min()!, ys.max()! - ys.min()!)
    }

    /// Pillow 11.3 ImageDraw 的 L 模式移植：line(width, joint="curve") 与 polygon 填充。
    /// 坐标先截断为整数（_imaging.c 中的 (int) 转换），再走 polygon_generic 扫描线填充。
    final class Canvas {
        let w: Int, h: Int
        var pixels: [UInt8]
        init(_ w: Int, _ h: Int) { self.w = w; self.h = h; pixels = [UInt8](repeating: 0, count: w*h) }

        private struct Edge { var x0, y0, xmin, ymin, xmax, ymax: Int; var dx: Float }

        private static func edge(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int) -> Edge {
            Edge(x0: x0, y0: y0, xmin: min(x0, x1), ymin: min(y0, y1), xmax: max(x0, x1), ymax: max(y0, y1),
                 dx: y0 == y1 ? 0 : Float(x1 - x0)/Float(y1 - y0))
        }

        private static func roundUp(_ f: Double) -> Int { f >= 0 ? Int(floor(f + 0.5)) : -Int(floor(abs(f) + 0.5)) }
        private static func roundDown(_ f: Double) -> Int { f >= 0 ? Int(ceil(f - 0.5)) : -Int(ceil(abs(f) - 0.5)) }
        private static func roundUp(_ f: Float) -> Int { f >= 0 ? Int(floor(Double(f + 0.5))) : -Int(floor(Double(abs(f) + 0.5))) }
        private static func roundDown(_ f: Float) -> Int { f >= 0 ? Int(ceil(Double(f - 0.5))) : -Int(ceil(Double(abs(f) - 0.5))) }

        private func hline(_ x0: Int, _ y: Int, _ x1: Int, _ ink: UInt8) {
            guard y >= 0, y < h, x0 < w, x1 >= 0 else { return }
            let a = max(x0, 0), b = min(x1, w - 1)
            if a <= b { for x in a...b { pixels[y*w + x] = ink } }
        }

        private func fill(_ e: [Edge], _ ink: UInt8) {
            var ymin = h - 1, ymax = 0
            var table: [Edge] = []
            for edge in e {
                ymin = min(ymin, edge.ymin); ymax = max(ymax, edge.ymax)
                if edge.ymin == edge.ymax { hline(edge.xmin, edge.ymin, edge.xmax, ink); continue }
                table.append(edge)
            }
            ymin = max(ymin, 0); ymax = min(ymax, h)
            guard ymin <= ymax else { return }
            var xx = [Float](repeating: 0, count: table.count*2)
            for y in ymin...ymax {
                var j = 0
                for i in table.indices {
                    let current = table[i]
                    guard y >= current.ymin && y <= current.ymax else { continue }
                    xx[j] = Float(y - current.y0)*current.dx + Float(current.x0); j += 1
                    if y == current.ymax && y < ymax {
                        xx[j] = xx[j-1]; j += 1
                    } else if (y == current.ymin || y == current.ymax) && current.dx != 0 {
                        for k in 0..<i {
                            let other = table[k]
                            if (y != other.ymin && y != other.ymax) || other.dx == 0 { continue }
                            if xx[j-1].rounded() == (Float(y - other.y0)*other.dx + Float(other.x0)).rounded() {
                                let offset = y == current.ymax ? -1 : 1
                                let adjacent = Float(y + offset - current.y0)*current.dx + Float(current.x0)
                                if y + offset >= other.ymin && y + offset <= other.ymax {
                                    let adjacentOther = Float(y + offset - other.y0)*other.dx + Float(other.x0)
                                    if xx[j-1] > adjacent + 1 && xx[j-1] > adjacentOther + 1 {
                                        xx[j-1] = max(adjacent, adjacentOther).rounded() + 1
                                    } else if xx[j-1] < adjacent - 1 && xx[j-1] < adjacentOther - 1 {
                                        xx[j-1] = min(adjacent, adjacentOther).rounded() - 1
                                    }
                                    break
                                }
                            }
                        }
                    }
                }
                let sorted = xx[0..<j].sorted()
                var i = 1
                while i < j { hline(Canvas.roundUp(sorted[i-1]), y, Canvas.roundDown(sorted[i]), ink); i += 2 }
            }
        }

        /// ImagingDrawWideLine
        private func wideSegment(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ width: Int, _ ink: UInt8) {
            let dx = x1 - x0, dy = y1 - y0
            if dx == 0 && dy == 0 {
                if x0 >= 0 && x0 < w && y0 >= 0 && y0 < h { pixels[y0*w + x0] = ink }
                return
            }
            let big = hypot(Double(dx), Double(dy)), small = Double(width - 1)/2
            let ratioMax = Double(Canvas.roundUp(small))/big, ratioMin = Double(Canvas.roundDown(small))/big
            let dxmin = Canvas.roundDown(ratioMin*Double(dy)), dxmax = Canvas.roundDown(ratioMax*Double(dy))
            let dymin = Canvas.roundDown(ratioMin*Double(dx)), dymax = Canvas.roundDown(ratioMax*Double(dx))
            let v = [(x0 - dxmin, y0 + dymax), (x1 - dxmin, y1 + dymax), (x1 + dxmax, y1 - dymin), (x0 + dxmax, y0 - dymin)]
            fill((0..<4).map { Canvas.edge(v[$0].0, v[$0].1, v[($0+1)%4].0, v[($0+1)%4].1) }, ink)
        }

        func line(_ points: [V], value: UInt8, width: Int) {
            guard points.count > 1 else { return }
            for (a, b) in zip(points, points.dropFirst()) {
                wideSegment(Int(a.x), Int(a.y), Int(b.x), Int(b.y), width, value)
            }
            // joint="curve"：Pillow 在折点画扇形；扇形外接框为 ±(width/2-1)，这里用同尺寸实心圆近似。
            guard width > 4 else { return }
            let r = Double(width)/2 - 1
            for i in 1..<(points.count - 1) {
                let p = points[i]
                let a0 = atan2(p.x - points[i-1].x, points[i-1].y - p.y), a1 = atan2(points[i+1].x - p.x, p.y - points[i+1].y)
                if a0 == a1 { continue }
                let x0 = Int(p.x - r), x1 = Int(p.x + r), y0 = Int(p.y - r), y1 = Int(p.y + r)
                let cx = Double(x0 + x1)/2, cy = Double(y0 + y1)/2, rx = Double(x1 - x0)/2 + 0.5, ry = Double(y1 - y0)/2 + 0.5
                for y in max(y0, 0)...min(y1, h - 1) where y1 >= 0 && y0 < h {
                    for x in max(x0, 0)...min(x1, w - 1) where x1 >= 0 && x0 < w {
                        let u = (Double(x) - cx)/rx, t = (Double(y) - cy)/ry
                        if u*u + t*t <= 1 { pixels[y*w + x] = value }
                    }
                }
            }
        }

        func polygon(_ points: [V], value: UInt8) {
            guard points.count > 2 else { return }
            let xy = points.map { (Int($0.x), Int($0.y)) }
            var e: [Edge] = []
            for i in 0..<(xy.count - 1) {
                let (x0, y0) = xy[i], (x1, y1) = xy[i+1]
                if y0 == y1 && i != 0 && y0 == xy[i-1].1 {
                    if x1 > x0 && x0 > xy[i-1].0 { e[e.count-1].xmax = x1; continue }
                    if x1 < x0 && x0 < xy[i-1].0 { e[e.count-1].xmin = x1; continue }
                }
                e.append(Canvas.edge(x0, y0, x1, y1))
            }
            if xy[xy.count-1] != xy[0] { e.append(Canvas.edge(xy[xy.count-1].0, xy[xy.count-1].1, xy[0].0, xy[0].1)) }
            fill(e, value)
        }
    }
}

/// 浮点平面，行优先。
struct Plane {
    var w: Int, h: Int
    var v: [Float]
    init(_ w: Int, _ h: Int, _ v: [Float]? = nil) {
        self.w = w; self.h = h
        self.v = v ?? [Float](repeating: 0, count: w*h)
    }

    func map(_ f: (Float) -> Float) -> Plane { Plane(w, h, v.map(f)) }

    /// scipy 'reflect'（半样本对称）边界。
    @inline(__always) static func reflect(_ i: Int, _ n: Int) -> Int {
        var i = i
        if n == 1 { return 0 }
        while i < 0 || i >= n {
            if i < 0 { i = -i-1 }
            if i >= n { i = 2*n-i-1 }
        }
        return i
    }

    /// scipy.ndimage.gaussian_filter(truncate=4)，先沿行方向（axis 0）再沿列方向。
    func gaussian(_ sigma: Double) -> Plane {
        let r = Int(4*sigma + 0.5)
        let k = (-r...r).map { exp(-0.5*Double($0*$0)/(sigma*sigma)) }
        let s = k.reduce(0, +)
        let kf = k.map { Float($0/s) }
        let columns = Plane.correlateRows(Plane.transpose(v, w, h), h, w, kf, r)
        return Plane(w, h, Plane.correlateRows(Plane.transpose(columns, h, w), w, h, kf, r))
    }

    /// w×h（行优先）转置为 h×w。
    static func transpose(_ src: [Float], _ w: Int, _ h: Int) -> [Float] {
        var out = [Float](repeating: 0, count: w*h)
        vDSP_mtrans(src, 1, &out, 1, vDSP_Length(w), vDSP_Length(h))
        return out
    }

    /// 每行按 reflect 边界补齐后与对称核做一维相关。
    static func correlateRows(_ src: [Float], _ w: Int, _ h: Int, _ k: [Float], _ r: Int) -> [Float] {
        var out = [Float](repeating: 0, count: w*h)
        gv3_correlate_rows(src, Int32(w), Int32(h), k, Int32(r), &out)
        return out
    }

    /// scipy.ndimage.maximum_filter(size)，奇数窗口，reflect 边界。
    func maximum(_ size: Int) -> Plane {
        var out = Plane(w, h)
        gv3_maximum(v, Int32(w), Int32(h), Int32(size), &out.v)
        return out
    }

    /// numpy.gradient：返回 (沿行, 沿列)。
    func gradient() -> (Plane, Plane) {
        var gy = Plane(w, h), gx = Plane(w, h)
        gv3_gradient(v, Int32(w), Int32(h), &gy.v, &gx.v)
        return (gy, gx)
    }

    /// map_coordinates(order=1, mode="nearest")
    @inline(__always) func bilinear(_ row: Float, _ col: Float) -> Float {
        let r = Double(min(max(row, 0), Float(h-1))), c = Double(min(max(col, 0), Float(w-1)))
        let r0 = Int(r), c0 = Int(c)
        let r1 = min(r0+1, h-1), c1 = min(c0+1, w-1)
        let fr = r-Double(r0), fc = c-Double(c0)
        let top = Double(v[r0*w+c0])*(1-fc) + Double(v[r0*w+c1])*fc
        let bottom = Double(v[r1*w+c0])*(1-fc) + Double(v[r1*w+c1])*fc
        return Float(top*(1-fr) + bottom*fr)
    }

    /// PIL Image.fromarray(float32).resize(size, BICUBIC)
    func resized(_ ow: Int, _ oh: Int) -> Plane {
        Plane(ow, oh, Pil.resampleF(v, w, h, ow, oh))
    }
}

/// Pillow 11.3 libImaging 的移植。
enum Pil {
    enum Filter { case bicubic, lanczos }
    static let precision = 22

    static func kernel(_ f: Filter, _ x: Double) -> Double {
        switch f {
        case .bicubic:
            let a = -0.5, x = abs(x)
            if x < 1 { return ((a+2)*x - (a+3))*x*x + 1 }
            if x < 2 { return (((x-5)*x+8)*x-4)*a }
            return 0
        case .lanczos:
            func sinc(_ x: Double) -> Double { x == 0 ? 1 : sin(x * .pi)/(x * .pi) }
            return (-3 <= x && x < 3) ? sinc(x)*sinc(x/3) : 0
        }
    }

    /// precompute_coeffs
    static func coeffs(_ inSize: Int, _ outSize: Int, _ f: Filter) -> (bounds: [(Int, Int)], k: [[Double]]) {
        let scale = Double(inSize)/Double(outSize)
        let filterscale = max(scale, 1)
        let support = (f == .bicubic ? 2.0 : 3.0)*filterscale
        var bounds: [(Int, Int)] = [], ks: [[Double]] = []
        for xx in 0..<outSize {
            let center = (Double(xx)+0.5)*scale
            let ss = 1/filterscale
            var xmin = Int(center - support + 0.5); if xmin < 0 { xmin = 0 }
            var xmax = Int(center + support + 0.5); if xmax > inSize { xmax = inSize }
            xmax -= xmin
            var k = (0..<max(xmax, 0)).map { kernel(f, (Double($0+xmin) - center + 0.5)*ss) }
            let ww = k.reduce(0, +)
            if ww != 0 { k = k.map { $0/ww } }
            bounds.append((xmin, xmax)); ks.append(k)
        }
        return (bounds, ks)
    }

    static func fixed(_ k: [[Double]]) -> [[Int]] {
        k.map { $0.map { $0 < 0 ? Int(-0.5 + $0*Double(1 << precision)) : Int(0.5 + $0*Double(1 << precision)) } }
    }

    @inline(__always) static func clip8(_ v: Int) -> UInt8 {
        let s = v >> precision
        return s < 0 ? 0 : s > 255 ? 255 : UInt8(s)
    }

    /// 8 位重采样：先水平后垂直，中间结果为 8 位。
    static func resample8(_ src: [UInt8], _ w: Int, _ h: Int, bands: Int, _ ow: Int, _ oh: Int, filter: Filter) -> [UInt8] {
        let hc = coeffs(w, ow, filter), vc = coeffs(h, oh, filter)
        let hk = fixed(hc.k), vk = fixed(vc.k)
        var out = [UInt8](repeating: 0, count: ow*oh*bands)
        let hmin = hc.bounds.map { Int32($0.0) }, hn = hc.bounds.map { Int32($0.1) }
        let vmin = vc.bounds.map { Int32($0.0) }, vn = vc.bounds.map { Int32($0.1) }
        var hoff: [Int32] = [], hflat: [Int32] = []
        for k in hk { hoff.append(Int32(hflat.count)); hflat += k.map { Int32($0) } }
        var voff: [Int32] = [], vflat: [Int32] = []
        for k in vk { voff.append(Int32(vflat.count)); vflat += k.map { Int32($0) } }
        gv3_resample8(src, Int32(w), Int32(h), Int32(bands), &out, Int32(ow), Int32(oh),
                      hmin, hn, hflat, hoff, vmin, vn, vflat, voff)
        return out
    }

    /// 32 位浮点重采样（mode "F"），双精度累加。
    static func resampleF(_ src: [Float], _ w: Int, _ h: Int, _ ow: Int, _ oh: Int) -> [Float] {
        let hc = coeffs(w, ow, .bicubic), vc = coeffs(h, oh, .bicubic)
        var out = [Float](repeating: 0, count: ow*oh)
        let hmin = hc.bounds.map { Int32($0.0) }, hn = hc.bounds.map { Int32($0.1) }
        let vmin = vc.bounds.map { Int32($0.0) }, vn = vc.bounds.map { Int32($0.1) }
        var hoff: [Int32] = [], hflat: [Double] = []
        for k in hc.k { hoff.append(Int32(hflat.count)); hflat += k }
        var voff: [Int32] = [], vflat: [Double] = []
        for k in vc.k { voff.append(Int32(vflat.count)); vflat += k }
        gv3_resampleF(src, Int32(w), Int32(h), &out, Int32(ow), Int32(oh),
                      hmin, hn, hflat, hoff, vmin, vn, vflat, voff)
        return out
    }

    /// ImageFilter.GaussianBlur(radius)：三次盒式模糊（BoxBlur.c）。
    static func gaussianBlur(_ src: [UInt8], _ w: Int, _ h: Int, radius: Float) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: w*h)
        gv3_gaussian_blur(src, Int32(w), Int32(h), radius, &out)
        return out
    }

    static func transpose(_ s: [UInt8], _ w: Int, _ h: Int) -> [UInt8] {
        var o = [UInt8](repeating: 0, count: w*h)
        for y in 0..<h { for x in 0..<w { o[x*h+y] = s[y*w+x] } }
        return o
    }

    static func boxLines(_ src: [UInt8], _ w: Int, _ h: Int, _ floatRadius: Float) -> [UInt8] {
        let radius = Int(floatRadius)
        let ww = UInt32(Float(1 << 24)/(floatRadius*2 + 1))
        let fw = (UInt32(1 << 24) &- UInt32(radius*2 + 1) &* ww)/2
        let edgeA = min(radius+1, w), edgeB = max(w-radius-1, 0)
        let lastx = w-1
        var out = [UInt8](repeating: 0, count: w*h)
        for y in 0..<h {
            let base = y*w
            @inline(__always) func at(_ i: Int) -> UInt32 { UInt32(src[base+i]) }
            var acc: UInt32 = at(0) &* UInt32(radius+1)
            var x = 0
            while x < edgeA-1 { acc &+= at(x); x += 1 }
            acc &+= at(lastx) &* UInt32(bitPattern: Int32(radius - edgeA + 1))
            func save(_ x: Int, _ left: Int, _ right: Int) {
                let bulk = acc &* ww &+ (at(left) &+ at(right)) &* fw
                out[base+x] = UInt8(truncatingIfNeeded: (bulk &+ (1 << 23)) >> 24)
            }
            if edgeA <= edgeB {
                for x in 0..<edgeA { acc = acc &+ at(x+radius) &- at(0); save(x, 0, x+radius+1) }
                for x in edgeA..<max(edgeA, edgeB) { acc = acc &+ at(x+radius) &- at(x-radius-1); save(x, x-radius-1, x+radius+1) }
                for x in edgeB...lastx { acc = acc &+ at(lastx) &- at(x-radius-1); save(x, x-radius-1, lastx) }
            } else {
                for x in 0..<edgeB { acc = acc &+ at(x+radius) &- at(0); save(x, 0, x+radius+1) }
                for x in edgeB..<edgeA { acc = acc &+ at(lastx) &- at(0); save(x, 0, lastx) }
                for x in edgeA...max(edgeA, lastx) where x <= lastx { acc = acc &+ at(lastx) &- at(x-radius-1); save(x, x-radius-1, lastx) }
            }
        }
        return out
    }

    /// Image.composite(a, b, mask)：mask=255 取 a。只处理透明度通道（两者颜色相同）。
    static func composite(_ a: [UInt8], _ b: [UInt8], _ mask: [UInt8]) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: a.count)
        gv3_composite(a, b, mask, Int32(a.count), &out)
        return out
    }
}

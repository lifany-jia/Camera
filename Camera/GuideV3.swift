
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
@_silgen_name("gv3_taper_stroke") func gv3_taper_stroke(_ img: UnsafeMutablePointer<UInt8>, _ w: Int32, _ h: Int32, _ pts: UnsafePointer<Double>, _ count: Int32, _ width: Double, _ endRatio: Double, _ value: Double, _ endAlpha: Double)
@_silgen_name("gv3_stroke_variation") func gv3_stroke_variation(_ alpha: UnsafePointer<UInt8>, _ w: Int32, _ h: Int32, _ out: UnsafeMutablePointer<UInt8>)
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
    /// 脸部关键点（归一化坐标，y 向下）。median、noseOut、lips、眉毛和 yaw 用于 Loomis 十字定位的姿态估计。
    struct Face {
        var jaw: [Point]; var left: [Point]; var right: [Point]; var nose: [Point]
        var median: [Point] = []; var noseOut: [Point] = []; var lips: [Point] = []
        var leftBrow: [Point] = []; var rightBrow: [Point] = []; var yaw: Double = 0
    }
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
            return Face(jaw: pts(l.faceContour), left: pts(l.leftEye), right: pts(l.rightEye), nose: pts(l.noseCrest),
                        median: pts(l.medianLine), noseOut: pts(l.nose), lips: pts(l.outerLips),
                        leftBrow: pts(l.leftEyebrow), rightBrow: pts(l.rightEyebrow), yaw: f.yaw?.doubleValue ?? 0)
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
        let axes = faceOverlay(layer, faces, size.w, size.h, features: f)
        let heat = Plane(w, h, Array(f.x[7*n..<8*n])).map { min(max(($0-0.09)*4, 0), 1) }
        var protect = [UInt8](repeating: 0, count: size.w*size.h)
        let heatResized = heat.resized(size.w, size.h)
        gv3_scale01_u8(heatResized.v, Int32(size.w*size.h), &protect)
        let merged = Pil.composite(layer, axes, protect)
        // 线条粗细变化（实验 L-STROKE）：只调制已有像素的粗细与不透明度
        var varied = [UInt8](repeating: 0, count: merged.count)
        merged.withUnsafeBufferPointer { src in
            varied.withUnsafeMutableBufferPointer { dst in
                gv3_stroke_variation(src.baseAddress!, Int32(size.w), Int32(size.h), dst.baseAddress!)
            }
        }
        return varied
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

    /// 中线上端（额头段）的自适应长度，以下颌高度 h（鼻梁顶点到下巴）为单位（实验 L-FACEARC2）。
    /// 从鼻梁顶点沿头部竖轴向上逐步试探，遇到下列任一情况即停，再回退 arcGap：
    /// 越出画面或人物分割；碰到加十字前线稿里横穿的线（帽檐、刘海、发际线）；颜色连续 arcSkinRun 步偏离脸部肤色。
    /// 最短 arcMin（被帽檐或刘海挡住时仍越过山根到达额头下部），最长 arcMax（光额头也不伸到头顶）。
    static let arcMax = 0.48, arcMin = 0.20, arcStart = 0.06, arcStep = 0.01, arcGap = 0.03
    static let arcSkin = 0.55, arcSkinRun = 4, arcLine = 128.0
    /// 弧线（t∈[0.08, 0.85]，不含下巴端点附近）必须落在人物分割内（分割比真实轮廓略往里收，偏保守）；
    /// 没有输入特征时改用下颌轮廓多边形，距边界至少 arcInside·h。侧脸时凸出量逐级收小，保证弧线在脸内。
    static let arcInside = 0.03

    static func pick(_ f: Features, _ c: Int, _ p: V, _ w: Int, _ h: Int) -> Double {
        let x = Int(min(max(p.x*Double(f.w)/Double(w), 0), Double(f.w-1)))
        let y = Int(min(max(p.y*Double(f.h)/Double(h), 0), Double(f.h-1)))
        return Double(f.x[c*f.w*f.h + y*f.w + x])
    }

    static func colorDistance(_ a: [Double], _ b: [Double]) -> Double {
        let la = a.reduce(0, +) + 1e-3, lb = b.reduce(0, +) + 1e-3
        var d = 0.0
        for i in 0..<3 { d += abs(a[i]/la - b[i]/lb) }
        return abs(Foundation.log(la/lb))*0.5 + d*4
    }

    /// 额头段上端：从鼻梁顶点向上，停在帽檐、刘海、发际线或头部边界之前。alpha 是加十字之前的线稿。
    static func foreheadTop(_ center: V, _ tip: V, _ down: V, _ tangent: V, _ height: Double,
                            _ f: Features?, _ alpha: [UInt8], _ w: Int, _ h: Int) -> Double {
        func line(_ p: V) -> Double {
            let x = Int(p.x.rounded(.toNearestOrEven)), y = Int(p.y.rounded(.toNearestOrEven))
            return x >= 0 && x < w && y >= 0 && y < h ? Double(alpha[y*w+x]) : 0
        }
        func rgb(_ p: V) -> [Double] { (0..<3).map { pick(f!, $0, p, w, h) } }
        var ref = [0.0, 0.0, 0.0]
        if f != nil {
            let samples = (0..<12).map { rgb(center + (tip-center)*(0.2 + 0.7*Double($0)/11)) }
            ref = (0..<3).map { c in let v = samples.map { $0[c] }.sorted(); return (v[5] + v[6])/2 }
        }
        let d = max(0.045*height, 8)
        var hist: [Double] = []
        var stop: Double? = nil
        let steps = Int(((arcMax-arcStart)/arcStep).rounded()) + 1
        for i in 0..<steps {
            let k = arcStart + Double(i)*arcStep
            let p = center - down*(k*height)
            if !(p.x >= 0 && p.x < Double(w) && p.y >= 0 && p.y < Double(h)) { stop = k; break }
            if let f, pick(f, 3, p, w, h) < 0.5 { stop = k; break }
            let cross = [-d, 0, d].map { s in [-2.0, 0, 2].map { e in line(p + tangent*s + down*e) }.max()! }.min()!
            if cross >= arcLine { stop = k; break }
            if f != nil {
                hist.append(colorDistance(rgb(p), ref))
                if hist.count >= arcSkinRun && hist.suffix(arcSkinRun).reduce(0, +)/Double(arcSkinRun) > arcSkin {
                    stop = k - Double(arcSkinRun-1)*arcStep; break
                }
            }
        }
        guard let stop else { return arcMax }
        return max(arcMin, stop - arcGap)
    }

    /// 点在多边形内且距每条边至少 m。
    static func inside(_ poly: [V], _ p: V, _ m: Double) -> Bool {
        var c = false, dmin = Double.infinity
        for i in 0..<poly.count {
            let a = poly[i], b = poly[(i+1) % poly.count]
            if (a.y > p.y) != (b.y > p.y) {
                let x = a.x + (p.y-a.y)*(b.x-a.x)/(b.y-a.y)
                if p.x < x { c.toggle() }
            }
            let e = b - a
            let t = min(max((p-a).dot(e)/max(e.dot(e), 1e-9), 0), 1)
            dmin = min(dmin, (a + e*t - p).norm)
        }
        return c && dmin >= m
    }

    /// 额头到鼻尖再到下巴的一条平滑凸弧（三次贝塞尔）：上端沿头部竖轴竖直出发，经过山根时没有折角，
    /// 在鼻尖的投影位置经过鼻尖，向脸朝向的一侧凸出；若弧线越出人物分割（侧脸时鼻尖、嘴唇前方就是背景），
    /// 按 0.1 的步长把凸出量向弦收小，直到整条弧都在脸内。
    /// 与 Tools/LocalTraining/face_overlay.py 的 face_arc 一致。
    static func faceArc(_ center: V, _ chin: V, _ nose: [V], _ jaw: [V], _ down: V, _ tangent: V, _ height: Double,
                        _ f: Features?, _ alpha: [UInt8], _ w: Int, _ h: Int) -> [V] {
        let q0 = nose.count > 3 ? nose[3] : nose[2]
        let top = foreheadTop(center, q0, down, tangent, height, f, alpha, w, h)
        let p0 = center - down*(top*height), p3 = chin
        let poly = jaw + [jaw[jaw.count-1] - down*(0.38*height), center - down*(0.82*height), jaw[0] - down*(0.38*height)]
        let axis = p3 - p0, l2 = axis.dot(axis)
        let p1 = p0 + down*(l2.squareRoot()/3)
        let tq = min(max((q0 - p0).dot(axis)/l2, 0.2), 0.8)
        let base = p0*((1-tq)*(1-tq)*(1-tq)) + p1*(3*(1-tq)*(1-tq)*tq) + p3*(tq*tq*tq)
        let chord = p0 + axis*tq
        var gain = 1.0
        while true {
            let q = chord + (q0 - chord)*gain
            let p2 = (q - base)/(3*(1-tq)*tq*tq)
            let pts = (0..<48).map { i -> V in
                let t = Double(i)/47, u = 1-t
                return p0*(u*u*u) + p1*(3*u*u*t) + p2*(3*u*t*t) + p3*(t*t*t)
            }
            let ok = (0..<48).allSatisfy { i in
                let t = Double(i)/47
                guard t >= 0.08 && t <= 0.85 else { return true }
                if let f { return pick(f, 3, pts[i], w, h) >= 0.5 }
                return inside(poly, pts[i], arcInside*height)
            }
            if gain <= 0 || ok { return pts }
            gain = max(0, gain - 0.1)
        }
    }

    /// face_overlay：淡化脸内原笔画，画上下颌轮廓和脸部十字；返回新的透明度。
    /// Loomis 十字定位（实验 L-LOOMIS，需要输入特征和 median/noseOut/lips/眉毛点）：由面部点拟合头部姿态，横线改为颅骨球体上
    /// 眉高纬线圈的透视投影（越偏越弧），在头发、刘海处停下；|yaw| ≥ 40° 起中线逐渐换成贴着脸部前缘的侧脸中线，侧脸时
    /// 去掉下颌轮廓里与中线重合或在中线前方的一段。缺少这些输入时保持下面的眼高横线和 faceArc 中线。
    /// 十字：横线位于眼睛高度（约为轮廓高度的中部偏上），随脸部弧度轻微弯曲；中线是从额头到鼻尖再到下巴的一条平滑凸弧，
    /// 向脸朝向的一侧凸出，上端经过山根到达额头，停在帽檐、刘海、发际线之前，侧脸时收在脸内。十字两笔两端逐渐变细、略变淡。
    static func faceOverlay(_ alpha: [UInt8], _ faces: [Face], _ w: Int, _ h: Int, features: Features? = nil) -> [UInt8] {
        let s = V(Double(w), Double(h))
        var shapes: [(polygon: [V], outline: [[V]], axes: [[V]])] = []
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
            let eyeMid = mean(face.left.map { V($0.x, $0.y)*s } + face.right.map { V($0.x, $0.y)*s })
            let eyeLevel = (eyeMid-center).dot(down)
            var curve = (0..<40).map { i -> V in
                let v = -1 + 2*Double(i)/39
                return center + down*eyeLevel + tangent*(v*(v > 0 ? hi : -lo)*0.92) - down*(0.085*height*v*v)
            }
            var vertical = faceArc(center, chin, nose, jaw, down, tangent, height, features, alpha, w, h)
            var outline = jaw
            if let f = features, [face.median, face.noseOut, face.lips, face.leftBrow, face.rightBrow].allSatisfy({ $0.count >= 2 }) {
                let left = face.left.map { V($0.x, $0.y)*s }, right = face.right.map { V($0.x, $0.y)*s }
                let o = facePoints(face, s, tangent, down)
                let ps = facePose(o, (hi+lo)/(hi-lo), face.yaw, tangent)
                let t = min(max((abs(ps.yaw*(180/Double.pi))-loomisYaw0)/(loomisYaw1-loomisYaw0), 0), 1), weight = t*t*(3-2*t)
                let fwd = (o["tip"]! - center).dot(tangent) >= 0 ? 1.0 : -1.0
                let mid: [V]
                if weight > 0 {
                    // 可见的眼睛：离脸朝向一侧较远的那只（另一只在侧脸时藏在鼻梁后面）
                    func side(_ e: [V]) -> Double { fwd*(e.reduce(0.0) { $0 + ($1-center).dot(tangent) }/Double(e.count)) }
                    let near = side(left) <= side(right) ? left : right
                    let prof = resample(profileArc(center, down, tangent, height, o, ps, near, f, alpha, w, h))
                    vertical = zip(resample(vertical), prof).map { $0*(1-weight) + $1*weight }
                    mid = Array(vertical[16..<32])
                    outline = trimJaw(jaw, vertical, center, down, tangent, fwd, height, weight >= 0.5)
                } else {
                    let tip = o["tip"]!
                    mid = (0..<12).map { center + (tip-center)*(0.2 + 0.7*Double($0)/11) }
                }
                curve = browRing(center, down, tangent, height, outline, left + right, o, ps, vertical, f, alpha, w, h, refColor(f, mid, w, h))
            }
            shapes.append((jaw + upper, [outline], [curve, vertical]))
        }
        guard !shapes.isEmpty else { return alpha }
        // 只在脸部外接框（留 32 px 余量）内计算；框外 fade 与轴线都为 0，结果与整幅计算相同。
        let all = shapes.flatMap { $0.polygon + $0.outline.flatMap { $0 } + $0.axes.flatMap { $0 } }
        let x0 = max(0, Int(all.map(\.x).min()!) - 32), y0 = max(0, Int(all.map(\.y).min()!) - 32)
        let x1 = min(w, Int(all.map(\.x).max()!) + 33), y1 = min(h, Int(all.map(\.y).max()!) + 33)
        guard x0 < x1, y0 < y1 else { return alpha }
        let cw = x1 - x0, ch = y1 - y0, shift = V(Double(x0), Double(y0))
        let mask = Canvas(cw, ch), axes = Canvas(2*cw, 2*ch)
        for shape in shapes {
            mask.polygon(shape.polygon.map { $0 - shift }, value: 255)
            for stroke in shape.outline { axes.line(stroke.map { ($0 - shift)*2 }, value: 215, width: 7) }
            for stroke in shape.axes where stroke.count > 1 {
                var flat: [Double] = []
                for p in stroke.map({ ($0 - shift)*2 }) { flat.append(p.x); flat.append(p.y) }
                axes.pixels.withUnsafeMutableBufferPointer { buf in
                    gv3_taper_stroke(buf.baseAddress!, Int32(2*cw), Int32(2*ch), flat, Int32(stroke.count), 7, 0.3, 215, 0.6)
                }
            }
        }
        var fadeIn = Plane(cw, ch)
        gv3_u8_to_f(mask.pixels, Int32(cw*ch), &fadeIn.v)
        let fade = fadeIn.maximum(23).gaussian(3)
        let lines = Pil.resample8(axes.pixels, 2*cw, 2*ch, bands: 1, cw, ch, filter: .lanczos)
        var out = alpha
        gv3_face_blend(alpha, Int32(w), mask.pixels, fade.v, lines, Int32(x0), Int32(y0), Int32(cw), Int32(ch), &out)
        return out
    }

    // MARK: - Loomis 十字定位（实验 L-LOOMIS），与 Tools/LocalTraining/face_overlay.py 一致

    /// 通用 3D 脸模型（单位约为毫米，鼻尖为原点，y 向下，z 朝前）。
    static let loomisModel: [(String, [Double])] = [
        ("eyeL", [-32, -35, -30]), ("eyeR", [32, -35, -30]), ("browL", [-30, -55, -22]), ("browR", [30, -55, -22]),
        ("glab", [0, -50, -18]), ("tip", [0, 0, 0]), ("sub", [0, 13, -14]), ("lipU", [0, 24, -11]),
        ("mouthL", [-24, 32, -30]), ("mouthR", [24, 32, -30]), ("chin", [0, 72, -16]), ("nasion", [0, -40, -21])]
    /// 颅骨球体（半径、球心）、眉高纬线圈的高度、透视距离。
    static let sphereR = 66.0, sphereC = [0.0, -48.0, -84.0], ringY = -44.0, camD = 450.0
    /// |yaw|（度）在 loomisYaw0 以下中线与 faceArc 相同，loomisYaw1 以上用侧脸中线，之间平滑混合。
    static let loomisYaw0 = 40.0, loomisYaw1 = 50.0
    /// 侧脸中线：在人物分割前缘内 profM·h，硬边距 profIn·h；在可见眼睛前方 eyeClear·h；额头段再回退 profGap·h，最长 profCap·h。
    static let profM = 0.06, profIn = 0.035, profGap = 0.06, profCap = 0.30, eyeClear = 0.06
    /// 横线遇到头发时停下：只在眼睛范围（±ringEye·h）和中线两侧 ringCore·h 以外判断；肤色窗口 ringWin·h 内平均色差超过 ringSkin 即停。
    static let ringEye = 0.03, ringCore = 0.25, ringSkin = 0.65, ringWin = 0.10

    struct Pose { var yaw, pitch, roll, s: Double; var t: V; var r: [[Double]] }

    static func middle(_ v: [Double]) -> Double {
        let s = v.sorted(), n = s.count
        return n % 2 == 1 ? s[n/2] : 0.5*(s[n/2-1] + s[n/2])
    }

    static func searchSorted(_ l: [Double], _ x: Double) -> Int { l.firstIndex { $0 >= x } ?? l.count }

    static func interp(_ x: Double, _ xs: [Double], _ ys: [Double]) -> Double {
        if x <= xs[0] { return ys[0] }
        for i in 1..<xs.count where x <= xs[i] {
            let t = xs[i] > xs[i-1] ? (x-xs[i-1])/(xs[i]-xs[i-1]) : 0
            return ys[i-1] + (ys[i]-ys[i-1])*t
        }
        return ys[ys.count-1]
    }

    static func argmin(_ v: [Double]) -> Int {
        var b = 0
        for i in v.indices where v[i] < v[b] { b = i }
        return b
    }

    static func argmax(_ v: [Double]) -> Int {
        var b = 0
        for i in v.indices where v[i] > v[b] { b = i }
        return b
    }

    static func dist(_ a: V, _ b: V) -> Double { Foundation.hypot(a.x-b.x, a.y-b.y) }

    /// R = Rz(roll)·Ry(yaw)·Rx(pitch)；yaw > 0 时脸转向画面右侧，pitch > 0 时低头。
    static func rot(_ yaw: Double, _ pitch: Double, _ roll: Double) -> [[Double]] {
        let cy = cos(yaw), sy = sin(yaw), cp = cos(pitch), sp = sin(pitch), cr = cos(roll), sr = sin(roll)
        let a = [[cy, sy*sp, sy*cp], [0.0, cp, -sp], [-sy, cy*sp, cy*cp]]
        return [(0..<3).map { cr*a[0][$0] - sr*a[1][$0] }, (0..<3).map { sr*a[0][$0] + cr*a[1][$0] }, a[2]]
    }

    static func solve(_ a: [[Double]], _ b: [Double]) -> [Double] {
        let n = b.count
        var m = (0..<n).map { a[$0] + [b[$0]] }
        for c in 0..<n {
            var r = c
            for i in c..<n where abs(m[i][c]) > abs(m[r][c]) { r = i }
            if abs(m[r][c]) < 1e-300 { return [Double](repeating: 0, count: n) }
            m.swapAt(c, r)
            for i in (c+1)..<n {
                let f = m[i][c]/m[c][c]
                for j in c...n { m[i][j] -= f*m[c][j] }
            }
        }
        var x = [Double](repeating: 0, count: n)
        for i in stride(from: n-1, through: 0, by: -1) {
            var s = m[i][n]
            for j in (i+1)..<n { s -= m[i][j]*x[j] }
            x[i] = s/m[i][i]
        }
        return x
    }

    /// 确定性 Levenberg–Marquardt（中心差分雅可比，参数截断到边界）。
    static func levenberg(_ res: ([Double]) -> [Double], _ p0: [Double], _ lo: [Double], _ hi: [Double], iters: Int = 80) -> ([Double], Double) {
        let n = p0.count
        var p = p0, r = res(p0)
        var c = r.reduce(0) { $0 + $1*$1 }, lam = 1e-3
        for _ in 0..<iters {
            var jac: [[Double]] = []
            for j in 0..<n {
                let e = 1e-6*max(1.0, abs(p[j]))
                var q = p
                q[j] += e
                let rp = res(q)
                q[j] = p[j]-e
                let rm = res(q)
                jac.append((0..<r.count).map { (rp[$0]-rm[$0])/(2*e) })
            }
            var a = [[Double]](repeating: [Double](repeating: 0, count: n), count: n), g = [Double](repeating: 0, count: n)
            for i in 0..<n {
                for j in 0..<n {
                    var s = 0.0
                    for k in 0..<r.count { s += jac[i][k]*jac[j][k] }
                    a[i][j] = s
                }
                var s = 0.0
                for k in 0..<r.count { s += jac[i][k]*r[k] }
                g[i] = s
            }
            var q = p, rq = r, cq = c
            while true {
                var md = a
                for i in 0..<n { md[i][i] = a[i][i] + (lam*a[i][i] + 1e-12) }
                let d = solve(md, g.map { -$0 })
                q = (0..<n).map { min(max(p[$0]+d[$0], lo[$0]), hi[$0]) }
                rq = res(q)
                cq = rq.reduce(0) { $0 + $1*$1 }
                if cq < c { break }
                lam *= 10
                if lam > 1e12 { return (p, c) }
            }
            let small = c-cq <= 1e-10*c
            p = q; r = rq; c = cq; lam = max(lam*0.3, 1e-12)
            if small { break }
        }
        return (p, c)
    }

    /// 姿态拟合用的 12 个观测点（像素坐标）。
    static func facePoints(_ face: Face, _ s: V, _ tg: V, _ dn: V) -> [String: V] {
        func px(_ a: [Point]) -> [V] { a.map { V($0.x, $0.y)*s } }
        func side(_ a: V, _ b: V) -> (V, V) { a.dot(tg) <= b.dot(tg) ? (a, b) : (b, a) }
        let (el, er) = side(mean(px(face.left)), mean(px(face.right)))
        let (bl, br) = side(mean(px(face.leftBrow)), mean(px(face.rightBrow)))
        let lips = px(face.lips), nose = px(face.noseOut), crest = px(face.nose), med = px(face.median)
        let st = lips.map { $0.dot(tg) }, sd = lips.map { $0.dot(dn) }
        let ml = lips[argmin(st)], mr = lips[argmax(st)]
        let sub = nose[argmax(nose.map { $0.dot(dn) })]
        let mt = (ml.dot(tg) + mr.dot(tg))/2, md = middle(sd)
        var top = zip(lips, sd).filter { $0.1 < md }.map(\.0)
        if top.isEmpty { top = lips }
        let lipU = top[argmin(top.map { abs($0.dot(tg) - mt) })]
        let chin = med[argmax(med.map { $0.dot(dn) })]
        return ["eyeL": el, "eyeR": er, "browL": bl, "browR": br, "glab": (bl+br)/2, "tip": crest[crest.count-1], "sub": sub,
                "lipU": lipU, "mouthL": ml, "mouthR": mr, "chin": chin, "nasion": crest[0]]
    }

    /// 正交投影最小二乘（5 个初始 yaw）；yaw 取 PnP、下颌不对称与 Vision yaw 的平均，roll 取眼线，再单独拟合 pitch、尺度和平移。
    static func facePose(_ o: [String: V], _ jawYaw: Double, _ visionYaw: Double, _ tg: V) -> Pose {
        let P = loomisModel.map(\.1), Q = loomisModel.map { o[$0.0]! }
        let s0 = max(dist(o["eyeR"]!, o["eyeL"]!)/64 + 1e-3, dist(o["chin"]!, o["glab"]!)/122)
        let roll = atan2(tg.y, tg.x)
        func project(_ R: [[Double]], _ s: Double, _ tx: Double, _ ty: Double) -> [Double] {
            var out: [Double] = []
            out.reserveCapacity(2*P.count)
            for (m, q) in zip(P, Q) {
                out.append(((R[0][0]*m[0] + R[0][1]*m[1] + R[0][2]*m[2])*s + tx - q.x)/s0)
                out.append(((R[1][0]*m[0] + R[1][1]*m[1] + R[1][2]*m[2])*s + ty - q.y)/s0)
            }
            return out
        }
        let pmx = P.reduce(0) { $0 + $1[0] }/Double(P.count), pmy = P.reduce(0) { $0 + $1[1] }/Double(P.count)
        let qmx = Q.reduce(0) { $0 + $1.x }/Double(Q.count), qmy = Q.reduce(0) { $0 + $1.y }/Double(Q.count)
        var best: ([Double], Double)? = nil
        for y0 in [-70.0, -35, 0, 35, 70] {
            let r = levenberg({ v in project(rot(v[0], v[1], v[2]), v[3], v[4], v[5]) },
                              [y0*(Double.pi/180), 0, roll, s0, qmx-pmx*s0, qmy-pmy*s0],
                              [-1.55, -0.9, -Double.pi, 0.3*s0, -1e9, -1e9], [1.55, 0.9, Double.pi, 3*s0, 1e9, 1e9])
            if best == nil || r.1 < best!.1 { best = r }
        }
        let p = best!.0
        let ja = -asin(min(max(jawYaw, -0.99), 0.99))
        let yaw = (p[0] + ja + (abs(visionYaw) > 1e-3 ? visionYaw : 0))/3
        let q = levenberg({ v in project(rot(yaw, v[0], roll), v[1], v[2], v[3]) }, [p[1], p[3], p[4], p[5]],
                          [-0.9, 0.3*s0, -1e9, -1e9], [0.9, 3*s0, 1e9, 1e9]).0
        return Pose(yaw: yaw, pitch: q[0], roll: roll, s: q[1], t: V(q[2], q[3]), r: rot(yaw, q[0], roll))
    }

    static func project(_ ps: Pose, _ X: [Double]) -> V {
        let R = ps.r
        let q = (0..<3).map { R[$0][0]*X[0] + R[$0][1]*X[1] + R[$0][2]*X[2] }
        let k = camD/(camD-q[2])
        return V(ps.t.x + ps.s*k*q[0], ps.t.y + ps.s*k*q[1])
    }

    static func facing(_ ps: Pose, _ X: [Double]) -> Double {
        let R = ps.r, d = (0..<3).map { (X[$0]-sphereC[$0])/sphereR }
        return R[2][0]*d[0] + R[2][1]*d[1] + R[2][2]*d[2]
    }

    /// 加权二次拟合 v = a·t² + b·t + c，t = (u-u0)/h，残差乘权重。
    static func fit2(_ U: [Double], _ Vs: [Double], _ Wt: [Double], _ u0: Double, _ h: Double) -> [Double] {
        var S = [[Double]](repeating: [0, 0, 0], count: 3), b = [0.0, 0, 0]
        for i in U.indices {
            let t = (U[i]-u0)/h, x = [t*t, t, 1.0], w2 = Wt[i]*Wt[i]
            for a in 0..<3 {
                b[a] += w2*x[a]*Vs[i]
                for c in 0..<3 { S[a][c] += w2*x[a]*x[c] }
            }
        }
        return solve(S, b)
    }

    static func eval2(_ c: [Double], _ u: Double, _ u0: Double, _ h: Double) -> Double {
        let t = (u-u0)/h
        return c[0]*t*t + c[1]*t + c[2]
    }

    static func lineAt(_ alpha: [UInt8], _ w: Int, _ h: Int, _ p: V) -> Double {
        let x = Int(p.x.rounded(.toNearestOrEven)), y = Int(p.y.rounded(.toNearestOrEven))
        return x >= 0 && x < w && y >= 0 && y < h ? Double(alpha[y*w+x]) : 0
    }

    /// 沿曲线（从山根向上）用 foreheadTop 的停止条件试探；返回保留点数与累计弧长。
    static func walkTop(_ pts: [V], _ hgt: Double, _ f: Features, _ alpha: [UInt8], _ w: Int, _ h: Int,
                        _ ref: [Double], _ tg: V, _ dn: V) -> (Int, [Double]) {
        let d = max(0.045*hgt, 8)
        var L = [0.0]
        for i in 1..<max(pts.count, 1) { L.append(L[L.count-1] + dist(pts[i], pts[i-1])) }
        var hist: [(Int, Double)] = [], stop: Int? = nil, nxt = 0.0
        for (i, p) in pts.enumerated() {
            if L[i] < arcStart*hgt || L[i] < nxt { continue }
            nxt = L[i] + arcStep*hgt
            if !(p.x >= 0 && p.x < Double(w) && p.y >= 0 && p.y < Double(h)) || pick(f, 3, p, w, h) < 0.5 { stop = i; break }
            let cross = [-d, 0, d].map { s in [-2.0, 0, 2].map { e in lineAt(alpha, w, h, p + tg*s + dn*e) }.max()! }.min()!
            if cross >= arcLine { stop = i; break }
            if L[i] < 0.17*hgt { continue }
            hist.append((i, colorDistance((0..<3).map { pick(f, $0, p, w, h) }, ref)))
            if hist.count >= arcSkinRun && hist.suffix(arcSkinRun).reduce(0, { $0 + $1.1 })/Double(arcSkinRun) > arcSkin {
                stop = hist[hist.count-arcSkinRun].0; break
            }
        }
        guard let stop else { return (max(1, min(pts.count, searchSorted(L, arcMax*hgt))), L) }
        return (max(1, searchSorted(L, L[stop]-arcGap*hgt)), L)
    }

    static func refColor(_ f: Features, _ pts: [V], _ w: Int, _ h: Int) -> [Double] {
        (0..<3).map { c in middle(pts.map { pick(f, c, $0, w, h) }) }
    }

    /// 侧脸中线：贴着脸部前缘（人物分割）向内 profM·h 的平滑二次曲线（跳过鼻子），在可见眼睛前方，额头段自适应停下。
    static func profileArc(_ c: V, _ dn: V, _ tg: V, _ hgt: Double, _ o: [String: V], _ ps: Pose, _ nearEye: [V],
                           _ f: Features, _ alpha: [UInt8], _ w: Int, _ h: Int) -> [V] {
        let fwd = (o["tip"]! - c).dot(tg) >= 0 ? 1.0 : -1.0
        func uv(_ p: V) -> (Double, Double) { ((p-c).dot(dn), (p-c).dot(tg)) }
        let off = o["nasion"]! - project(ps, loomisModel[11].1)
        let fh = (0..<12).map { i -> V in
            let a = (5 + Double(80*i)/11)*(Double.pi/180)
            return project(ps, [sphereC[0], sphereC[1] - sphereR*sin(a), sphereC[2] + sphereR*cos(a)]) + off
        }
        let (uNa, vNa) = uv(o["nasion"]!), uSub = uv(o["sub"]!).0, (uCh, vCh) = uv(o["chin"]!)
        var U: [Double] = [], Vs: [Double] = [], Wt: [Double] = []
        for i in 0..<60 {
            let u = uNa-0.04*hgt + (uCh-(uNa-0.04*hgt))*Double(i)/59
            if uNa+0.08*hgt < u && u < uSub+0.02*hgt { continue }
            let p = c + dn*u + tg*(interp(u, [uNa, uCh], [vNa, vCh]) - fwd*0.25*hgt)
            var k = 0.0
            while k < 0.8*hgt && pick(f, 3, p + tg*(fwd*k), w, h) >= 0.5 { k += 0.004*hgt }
            U.append(u); Vs.append(uv(p).1 + fwd*(k-profM*hgt)); Wt.append(2)
        }
        for e in nearEye { let (ue, ve) = uv(e); U.append(ue); Vs.append(ve + fwd*eyeClear*hgt); Wt.append(3) }
        for p in fh { let (ue, ve) = uv(p); U.append(ue); Vs.append(ve); Wt.append(0.7) }
        var coef = fit2(U, Vs, Wt, uNa, hgt)
        let uTop = U.min()!
        let us = (0..<160).map { uTop + (uCh-uTop)*Double($0)/159 }
        func ok(_ p: V) -> Bool { (0..<5).allSatisfy { pick(f, 3, p + tg*(fwd*profIn*hgt*Double($0)/4), w, h) >= 0.5 } }
        for _ in 0..<8 {
            let vs = us.map { eval2(coef, $0, uNa, hgt) }
            var push = [Double](repeating: 0, count: us.count)
            for i in us.indices where us[i] >= uNa {
                let p = c + dn*us[i] + tg*vs[i]
                var k = 0.0
                while k < 0.6*hgt && !ok(p - tg*(fwd*k)) { k += 0.01*hgt }
                push[i] = k
            }
            if push.max()! <= 0.005*hgt { break }
            for i in us.indices where push[i] > 0 { U.append(us[i]); Vs.append(vs[i]-fwd*push[i]*1.15); Wt.append(4) }
            coef = fit2(U, Vs, Wt, uNa, hgt)
        }
        let curve = us.map { c + dn*$0 + tg*eval2(coef, $0, uNa, hgt) }
        let ina = argmin(us.map { abs($0-uNa) }), isub = argmin(us.map { abs($0-uSub) })
        let ref = refColor(f, isub >= ina ? Array(curve[ina...isub]) : [curve[ina]], w, h)
        let up = Array(curve[0...ina].reversed())
        var (j, L) = walkTop(up, hgt, f, alpha, w, h, ref, tg, dn)
        let stop = max(min(L[min(j, L.count)-1] - profGap*hgt, profCap*hgt), 0.10*hgt)
        j = max(1, min(up.count, searchSorted(L, stop)+1))
        return Array(curve[(ina-(j-1))...])
    }

    static func resample(_ pts: [V], _ n: Int = 48) -> [V] {
        var L = [0.0]
        for i in 1..<max(pts.count, 1) { L.append(L[L.count-1] + dist(pts[i], pts[i-1])) }
        if L[L.count-1] <= 0 { return [V](repeating: pts[0], count: n) }
        let xs = pts.map(\.x), ys = pts.map(\.y)
        return (0..<n).map { i in
            let s = L[L.count-1]*Double(i)/Double(n-1)
            return V(interp(s, L, xs), interp(s, L, ys))
        }
    }

    /// 眉高纬线圈：颅骨球体上的一圈纬线按姿态透视投影，中点对到中线；在脸背面、人物分割外、下颌宽度外截断，
    /// 在眼睛范围和中线附近以外遇到横穿的线稿或持续偏离肤色（头发、刘海）时停下。
    static func browRing(_ c: V, _ dn: V, _ tg: V, _ hgt: Double, _ jaw: [V], _ eyes: [V], _ o: [String: V], _ ps: Pose,
                         _ mer: [V], _ f: Features, _ alpha: [UInt8], _ w: Int, _ h: Int, _ ref: [Double]) -> [V] {
        let fwd = (o["tip"]! - c).dot(tg) >= 0 ? 1.0 : -1.0
        let rr = (sphereR*sphereR - (ringY-sphereC[1])*(ringY-sphereC[1])).squareRoot()
        var P: [V] = [], Z: [Double] = []
        for i in 0..<181 {
            let t = -Double.pi/2*1.15 + Double.pi*1.15*Double(i)/180
            let X = [sphereC[0] + rr*sin(t), ringY, sphereC[2] + rr*cos(t)]
            P.append(project(ps, X)); Z.append(facing(ps, X))
        }
        let u0 = (P[90]-c).dot(dn)
        let off = mer[argmin(mer.map { abs(($0-c).dot(dn) - u0) })] - P[90]
        P = P.map { $0 + off }
        let sp = jaw.map { ($0-c).dot(tg) }, lo = sp.min()!, hi = sp.max()!, wd = hi-lo
        let m = 0.05*hgt
        func basic(_ k: Int) -> Bool {
            let p = P[k], v = (p-c).dot(tg)
            if Z[k] <= 0.03 || !(p.x >= 0 && p.x < Double(w) && p.y >= 0 && p.y < Double(h)) || !(lo-0.04*wd <= v && v <= hi+0.04*wd) { return false }
            return (0..<5).allSatisfy { pick(f, 3, p + tg*(fwd*m*Double($0)/4), w, h) >= 0.5 }
        }
        let ev = eyes.map { ($0-c).dot(tg) }
        let eLo = ev.min()! - ringEye*hgt, eHi = ev.max()! + ringEye*hgt
        let vc = (P[90]-c).dot(tg)
        var ends: [Int] = []
        for step in [1, -1] {
            var k = 90, acc = 0.0, win: [(Double, Double)] = [], face = false
            while k+step >= 0 && k+step < P.count {
                acc += dist(P[k+step], P[k]); k += step
                if !basic(k) { face = true; break }
                let p = P[k], v = (p-c).dot(tg)
                if (eLo <= v && v <= eHi) || abs(v-vc) < ringCore*hgt { continue }
                var t = P[min(k+1, P.count-1)] - P[max(k-1, 0)]
                t = t/(Foundation.hypot(t.x, t.y) + 1e-9)
                if lineAt(alpha, w, h, p) >= arcLine && min(lineAt(alpha, w, h, p + t*(-0.03*hgt)), lineAt(alpha, w, h, p + t*(0.03*hgt))) < arcLine*0.5 {
                    k -= step; break
                }
                win.append((acc, colorDistance((0..<3).map { pick(f, $0, p, w, h) }, ref)))
                while !win.isEmpty && win[0].0 < acc-ringWin*hgt { win.removeFirst() }
                if acc-win[0].0 >= 0.8*ringWin*hgt && win.reduce(0, { $0 + $1.1 })/Double(win.count) > ringSkin {
                    var back = ringWin*hgt*0.5
                    while k != 90 && back > 0 { back -= dist(P[k], P[k-step]); k -= step }
                    break
                }
            }
            ends.append(face ? k-step : k)
        }
        let a = min(ends[0], ends[1]), b = max(ends[0], ends[1])
        return b > a ? Array(P[a...b]) : []
    }

    /// 侧脸：下颌轮廓两端与中线重合（< 0.07h）或（front 时）跑到中线前方的点去掉，避免与中线成两条平行线。
    static func trimJaw(_ jaw: [V], _ mer: [V], _ c: V, _ dn: V, _ tg: V, _ fwd: Double, _ hgt: Double, _ front: Bool) -> [V] {
        let mu = mer.map { ($0-c).dot(dn) }, mv = mer.map { ($0-c).dot(tg) }
        let order = mu.indices.sorted { (mu[$0], $0) < (mu[$1], $1) }
        let xs = order.map { mu[$0] }, ys = order.map { mv[$0] }
        func drop(_ p: V) -> Bool {
            if mer.map({ dist($0, p) }).min()! < 0.07*hgt { return true }
            let u = (p-c).dot(dn)
            return front && xs[0] <= u && u <= xs[xs.count-1] && fwd*((p-c).dot(tg) - interp(u, xs, ys)) > -0.02*hgt
        }
        var a = 0, b = jaw.count
        while a < b-2 && drop(jaw[a]) { a += 1 }
        while b > a+2 && drop(jaw[b-1]) { b -= 1 }
        return Array(jaw[a..<b])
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
                // 圆完全在画布外时范围为空，跳过（原先会因 lowerBound > upperBound 崩溃）。
                guard y0 <= min(y1, h - 1), max(y0, 0) <= y1, x0 <= min(x1, w - 1), max(x0, 0) <= x1 else { continue }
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

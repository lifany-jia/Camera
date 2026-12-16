import CoreImage
import CoreML
import ImageIO
import Vision

struct ReferenceGuide {
    let image: CGImage
    // Paths use Vision's unit square with a lower-left origin.
    let outline: CGPath
    let learnedGuide: CGImage?
    let horizon: CGFloat?
    let hasPeople: Bool
    let poseCount: Int

    /// GuideNet V3（F-1848 + 局部纹理抑制）。加载失败时回退到人体关键点连线。
    private static let model: Result<MLModel, Error> = Result { try GuideV3.loadModel() }

    /// 调用方是 SwiftUI 的 .task（MainActor）。整段放到后台线程，避免调试版或大图时卡住界面。
    static func analyze(_ data: Data) async throws -> Self {
        try await Task.detached(priority: .userInitiated) { try await analyzeNow(data) }.value
    }

    private static func analyzeNow(_ data: Data) async throws -> Self {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1200
              ] as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
        let handler = VNImageRequestHandler(cgImage: image)
        let horizon = VNDetectHorizonRequest()
        let poses = VNDetectHumanBodyPoseRequest()
        try? handler.perform([poses])
        try? handler.perform([horizon])
        try Task.checkCancellation()
        var hasPeople = false
        var learnedGuide: CGImage?
        do {
            // V3 在原图上运行 Vision（与离线方案一致），输出 1536 长边的暖象牙色透明线稿。
            let result = try GuideV3.guide(data: data, model: model.get())
            print(String(format: "[GuideV3] vision %.0f ms, features %.0f ms, model %.0f ms, render %.0f ms",
                         result.timing.vision*1000, result.timing.features*1000,
                         result.timing.model*1000, result.timing.render*1000))
            // 人物分割为空时网络仍可能在背景纹理上出线，此时不显示线稿。
            if result.hasPerson {
                learnedGuide = result.image
                hasPeople = true
            }
        } catch {
            print("[GuideV3] 生成失败：\(error)")
        }
        try Task.checkCancellation()
        let lines = CGMutablePath()
        let bodies = poses.results ?? []
        if learnedGuide == nil {
            typealias Joint = VNHumanBodyPoseObservation.JointName
            let chains: [[Joint]] = [
                [.nose, .neck, .root], [.leftWrist, .leftElbow, .leftShoulder, .neck,
                .rightShoulder, .rightElbow, .rightWrist], [.leftAnkle, .leftKnee, .leftHip,
                .root, .rightHip, .rightKnee, .rightAnkle]
            ]
            for body in bodies {
                let points = try body.recognizedPoints(.all)
                for chain in chains {
                    for (a, b) in zip(chain, chain.dropFirst()) {
                        guard let start = points[a], let end = points[b],
                              min(start.confidence, end.confidence) >= 0.3 else { continue }
                        lines.move(to: start.location)
                        lines.addLine(to: end.location)
                        hasPeople = true
                    }
                }
            }
        }
        return Self(image: image, outline: lines, learnedGuide: learnedGuide, horizon: horizon.results?.first?.angle, hasPeople: hasPeople, poseCount: bodies.count)
    }

    /// 真机计时与一致性检查：用 -guideV3Bench 启动时，处理 App 沙盒 Documents/GuideV3Bench 里的照片（jpg/heic），
    /// 打印各阶段耗时并把透明线稿写回同一目录（*-v3.png），供拷回 Mac 与 Python 结果对比。
    /// 启动后在后台预先加载模型并跑一次很小的 Vision 请求，首次选图时不再等待加载。
    static func prewarm() {
        guard !CommandLine.arguments.contains("-guideV3Bench") else { return }
        Task.detached(priority: .utility) {
            let start = CFAbsoluteTimeGetCurrent()
            guard let model = try? model.get() else { return }
            let loaded = CFAbsoluteTimeGetCurrent()
            let w = 64, h = 64
            var pixels = [UInt8](repeating: 128, count: w*h*4)
            let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            if let image = ctx?.makeImage() {
                _ = try? GuideV3.observe(image)
                let f = GuideV3.Features(w: 64, h: 64, x: [Float](repeating: 0.5, count: 8*64*64))
                _ = try? GuideV3.probability(f, model: model)
            }
            print(String(format: "[GuideV3] 预热：模型加载 %.0f ms，共 %.0f ms", (loaded-start)*1000, (CFAbsoluteTimeGetCurrent()-start)*1000))
        }
    }

    static func benchIfRequested() {
        guard CommandLine.arguments.contains("-guideV3Bench") else { return }
        Task.detached(priority: .userInitiated) {
            let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("GuideV3Bench")
            let files = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
                .filter { ["jpg", "jpeg", "heic"].contains($0.pathExtension.lowercased()) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            print("[GuideV3Bench] \(files.count) 张")
            for round in 0..<2 {
                for file in files {
                    do {
                        let start = CFAbsoluteTimeGetCurrent()
                        let result = try GuideV3.guide(data: Data(contentsOf: file), model: model.get())
                        let t = result.timing
                        print(String(format: "[GuideV3Bench] 第%d轮 %@ vision %.0f features %.0f model %.0f render %.0f total %.0f ms",
                                     round + 1, file.lastPathComponent, t.vision*1000, t.features*1000, t.model*1000, t.render*1000,
                                     (CFAbsoluteTimeGetCurrent() - start)*1000))
                        if round == 0, let png = GuideV3.png(result.image) {
                            try png.write(to: file.deletingPathExtension().appendingPathExtension("v3").appendingPathExtension("png"))
                            // 记录本机 Vision 观测，便于和 Mac 离线缓存对比差异来源。
                            let data = try Data(contentsOf: file)
                            let obs = try GuideV3.observe(GuideV3.decode(data), data: data)
                            let hands = obs.hands.map { h in h.map { [$0.x, $0.y, $0.c] } }
                            let faces = obs.faces.map { f in ["jaw": f.jaw.map { [$0.x, $0.y] }, "nose": f.nose.map { [$0.x, $0.y] },
                                                              "left": f.left.map { [$0.x, $0.y] }, "right": f.right.map { [$0.x, $0.y] }] }
                            let json = try JSONSerialization.data(withJSONObject: ["hands": hands, "faces": faces,
                                "person": [obs.person.w, obs.person.h, obs.person.v.reduce(0) { $0 + Int($1) }],
                                "foreground": [obs.foreground.w, obs.foreground.h, obs.foreground.v.reduce(0) { $0 + Int($1) }]])
                            try json.write(to: file.deletingPathExtension().appendingPathExtension("vision").appendingPathExtension("json"))
                            if let p = GuideV3.grayPNG(obs.person) {
                                try p.write(to: file.deletingPathExtension().appendingPathExtension("person").appendingPathExtension("png"))
                            }
                        }
                    } catch {
                        print("[GuideV3Bench] \(file.lastPathComponent) 失败：\(error)")
                    }
                }
            }
            print("[GuideV3Bench] 完成")
        }
    }
}

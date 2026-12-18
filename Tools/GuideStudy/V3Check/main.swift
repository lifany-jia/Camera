import CoreGraphics
import CoreML
import Foundation
import ImageIO
import UniformTypeIdentifiers

// GuideV3.swift 与离线 Python 方案的一致性检查（macOS）。
// 用法：v3check <参考数据目录> <GuideNetV3.mlmodelc> <输出目录>（在仓库根目录运行）
// 参考数据由 Tools/LocalTraining/export_v3.py 生成，只含开发集 7 张与 EXTRA 3 张。
// A 模型：Swift Core ML 与 PyTorch 概率；B 渲染：同一概率与特征下的透明度；
// C 输入：用离线 Vision 缓存在 Swift 中构造的特征；D 端到端：Swift 在本机重新跑 Vision。

let args = CommandLine.arguments
let refs = URL(fileURLWithPath: args[1]), compiled = URL(fileURLWithPath: args[2]), out = URL(fileURLWithPath: args[3])
let vision = URL(fileURLWithPath: ".round/vision")
for sub in ["B", "D"] { try FileManager.default.createDirectory(at: out.appendingPathComponent(sub), withIntermediateDirectories: true) }
let meta = try JSONSerialization.jsonObject(with: Data(contentsOf: refs.appendingPathComponent("meta.json"))) as! [String: [String: Any]]

func floats(_ url: URL) throws -> [Float] {
    let data = try Data(contentsOf: url)
    return data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
}

func gray(_ url: URL) throws -> GuideV3.Mask {
    guard let s = CGImageSourceCreateWithURL(url as CFURL, nil), let im = CGImageSourceCreateImageAtIndex(s, 0, nil) else { throw CocoaError(.fileReadCorruptFile) }
    var v = [UInt8](repeating: 0, count: im.width*im.height)
    v.withUnsafeMutableBytes { b in
        let c = CGContext(data: b.baseAddress, width: im.width, height: im.height, bitsPerComponent: 8, bytesPerRow: im.width,
                          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        c.draw(im, in: CGRect(x: 0, y: 0, width: im.width, height: im.height))
    }
    return GuideV3.Mask(w: im.width, h: im.height, v: v)
}

func cached(_ name: String) throws -> GuideV3.Observations {
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: vision.appendingPathComponent(name + ".json"))) as! [String: Any]
    let hands = (json["hands"] as! [[String: [Double]]]).map { hand in hand.values.map { GuideV3.Point(x: $0[0], y: $0[1], c: $0[2]) } }
    let faces = (json["faces"] as! [[String: Any]]).map { f -> GuideV3.Face in
        func pts(_ k: String) -> [GuideV3.Point] { ((f[k] as? [[Double]]) ?? []).map { GuideV3.Point(x: $0[0], y: $0[1], c: 1) } }
        return GuideV3.Face(jaw: pts("jaw"), left: pts("left"), right: pts("right"), nose: pts("nose"),
                            median: pts("median"), noseOut: pts("noseOut"), lips: pts("lips"),
                            leftBrow: pts("lbrow"), rightBrow: pts("rbrow"), yaw: (f["yaw"] as? Double) ?? 0)
    }
    return GuideV3.Observations(hands: hands, faces: faces,
                                person: try gray(vision.appendingPathComponent(name + "-person.png")),
                                foreground: try gray(vision.appendingPathComponent(name + "-foreground.png")))
}

func savePNG(_ image: CGImage, _ url: URL) {
    let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, image, nil)
    CGImageDestinationFinalize(d)
}

func stats(_ a: [Float], _ b: [Float]) -> (Float, Float) {
    var worst: Float = 0, sum: Double = 0
    for i in a.indices { let d = abs(a[i]-b[i]); worst = max(worst, d); sum += Double(d) }
    return (worst, Float(sum/Double(a.count)))
}

let gpuConfig = MLModelConfiguration(); gpuConfig.computeUnits = .cpuAndGPU
let cpuConfig = MLModelConfiguration(); cpuConfig.computeUnits = .cpuOnly
let gpu = try MLModel(contentsOf: compiled, configuration: gpuConfig)
let cpu = try MLModel(contentsOf: compiled, configuration: cpuConfig)
let channels = ["R", "G", "B", "人物", "前景", "脸轴", "手区", "手热图"]
var report: [String: Any] = [:]

for name in meta.keys.sorted() {
    let info = meta[name]!
    let w = info["width"] as! Int, h = info["height"] as! Int
    let photoPath = info["photo"] as! String
    let fx = try floats(refs.appendingPathComponent(name + "-features.f32"))
    let pyProb = try floats(refs.appendingPathComponent(name + "-prob.f32"))
    let pyFeatures = GuideV3.Features(w: w, h: h, x: fx)
    var entry: [String: Any] = [:]

    // A：模型
    var t = CFAbsoluteTimeGetCurrent()
    let pGPU = try GuideV3.probability(pyFeatures, model: gpu)
    let tGPU = CFAbsoluteTimeGetCurrent() - t
    t = CFAbsoluteTimeGetCurrent()
    let pCPU = try GuideV3.probability(pyFeatures, model: cpu)
    let tCPU = CFAbsoluteTimeGetCurrent() - t
    let (gMax, gMean) = stats(pGPU, pyProb), (cMax, cMean) = stats(pCPU, pyProb)
    entry["model"] = ["gpu_max": gMax, "gpu_mean": gMean, "cpu_max": cMax, "cpu_mean": cMean, "gpu_s": tGPU, "cpu_s": tCPU]

    // B：渲染（Python 特征与概率 + 离线 Vision 手点和脸）
    let obs = try cached(name)
    let data = try Data(contentsOf: URL(fileURLWithPath: photoPath))
    let photo = try GuideV3.decode(data)
    let size = GuideV3.contain(photo.width, photo.height, 1536)
    t = CFAbsoluteTimeGetCurrent()
    let alphaB = GuideV3.render(pyProb, features: pyFeatures, hands: obs.hands, faces: obs.faces, size: size)
    entry["render_s"] = CFAbsoluteTimeGetCurrent() - t
    savePNG(try GuideV3.makeImage(alphaB, size.w, size.h), out.appendingPathComponent("B/\(name).png"))

    // C：输入特征（离线 Vision 缓存）
    t = CFAbsoluteTimeGetCurrent()
    let swiftFeatures = try GuideV3.prepare(photo: photo, observations: obs)
    entry["features_s"] = CFAbsoluteTimeGetCurrent() - t
    precondition(swiftFeatures.w == w && swiftFeatures.h == h, "尺寸不一致 \(name)")
    var perChannel: [String: [Float]] = [:]
    let n = w*h
    for c in 0..<8 {
        let (m, a) = stats(Array(swiftFeatures.x[c*n..<(c+1)*n]), Array(fx[c*n..<(c+1)*n]))
        perChannel[channels[c]] = [m, a]
    }
    entry["features"] = perChannel
    let pC = try GuideV3.probability(swiftFeatures, model: gpu)
    let (pcMax, pcMean) = stats(pC, pyProb)
    entry["prob_from_swift_features"] = [pcMax, pcMean]

    // D：端到端（本机重新运行 Vision）
    let live = try GuideV3.guide(data: data, model: gpu)
    savePNG(live.image, out.appendingPathComponent("D/\(name).png"))
    entry["live_timing"] = ["vision": live.timing.vision, "features": live.timing.features, "model": live.timing.model, "render": live.timing.render]
    let liveObs = try GuideV3.observe(photo, data: data)
    let imgObs = try GuideV3.observe(photo)
    func faceGap(_ a: [GuideV3.Face]) -> Double {
        guard a.count == obs.faces.count else { return -1 }
        var m = 0.0
        for (f, g) in zip(a, obs.faces) { for (p, q) in zip(f.jaw + f.nose, g.jaw + g.nose) { m = max(m, abs(p.x-q.x), abs(p.y-q.y)) } }
        return m
    }
    print(name, "脸点最大偏差 data", faceGap(liveObs.faces), "cgImage", faceGap(imgObs.faces))
    entry["live_vision"] = ["hands": liveObs.hands.count, "cached_hands": obs.hands.count, "faces": liveObs.faces.count, "cached_faces": obs.faces.count]
    report[name] = entry
    print(name, String(format: "A gpu %.2e/%.2e cpu %.2e/%.2e | C prob %.3f/%.4f | 输入最大误差 %@", gMax, gMean, cMax, cMean, pcMax, pcMean,
                       channels.map { String(format: "%@ %.3f", $0, perChannel[$0]![0]) }.joined(separator: " ")))
}
let json = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
try json.write(to: out.appendingPathComponent("swift.json"))

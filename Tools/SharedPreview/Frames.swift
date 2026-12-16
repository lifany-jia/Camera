import AVFoundation
import CoreImage
import SwiftUI

/// 一帧共享画面及发送端统计。
struct SharedFrame {
    let data: Data
    /// 从相机曝光（样本时间戳）到编码完成的毫秒数。
    let pipelineMs: Double
    let encodeMs: Double
}

final class SharedFrames: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let queue = DispatchQueue(label: "preview.encode", qos: .userInitiated)
    private let context = CIContext()
    // 以下状态只在 queue 上读写。
    private var overlay: CIImage?
    private var rotation: CGImagePropertyOrientation = .right
    private var ratio: CGFloat = 0.75
    private var deliver: ((SharedFrame?) -> Void)?
    // 背压：只有收到对方确认后才编码下一帧，最多一帧在途，其余相机帧直接丢弃。
    private var pending = false
    // 最近一帧相机画面。请求下一帧时若它比上次编码的更新，立即编码，不必等下一帧相机回调。
    private var latest: (buffer: CVPixelBuffer, stamp: CMTime)?
    private var lastEncoded: CMTime?

    @MainActor func configure(angle: CGFloat, guide: ReferenceGuide?) {
        let aspect = guide.map { CGFloat($0.image.width) / CGFloat($0.image.height) }
            ?? (angle == 0 || angle == 180 ? 4.0 / 3 : 0.75)
        let size = ShareGeometry.size(aspect)
        let layer = guide.flatMap {
            ImageRenderer(content: GuideOverlay(guide: $0).frame(width: size.width, height: size.height)).cgImage
        }
        queue.async {
            self.ratio = aspect
            self.rotation = angle == 90 ? .right : angle == 180 ? .down : angle == 270 ? .left : .up
            self.overlay = layer.map { CIImage(cgImage: $0) }
        }
    }

    func start(_ block: @escaping (SharedFrame?) -> Void) {
        queue.async {
            self.deliver = block
            self.pending = true
            self.lastEncoded = nil
        }
    }

    func next() {
        queue.async {
            guard self.deliver != nil else { return }
            self.pending = true
            if let latest = self.latest, latest.stamp != self.lastEncoded {
                self.encode(latest.buffer, stamp: latest.stamp)
            }
        }
    }
    func unavailable() { queue.async { self.deliver?(nil) } }
    // 不清除 overlay：停止后重新共享时，摄影师当前的线稿仍然有效，configure 会再覆盖一次。
    func stop() { queue.async { self.deliver = nil; self.pending = false; self.latest = nil; self.lastEncoded = nil } }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
        push(buffer, stamp: CMSampleBufferGetPresentationTimeStamp(sample))
    }

    /// 只在 queue 上调用。相机回调和 macOS 回环测试都走这里。
    func push(_ buffer: CVPixelBuffer, stamp: CMTime) {
        latest = (buffer, stamp)
        guard pending, deliver != nil else { return }
        encode(buffer, stamp: stamp)
    }

    /// 只在 queue 上调用。
    private func encode(_ buffer: CVPixelBuffer, stamp: CMTime) {
        guard pending, let deliver else { return }
        pending = false
        lastEncoded = stamp
        let begin = CACurrentMediaTime()
        let source = CIImage(cvPixelBuffer: buffer).oriented(rotation)
        let size = ShareGeometry.size(ratio)
        let image = ShareGeometry.fill(source, size: size)
        let result = overlay?.composited(over: image) ?? image
        let rect = CGRect(origin: .zero, size: size)
        guard let cg = context.createCGImage(result, from: rect),
              let data = ShareGeometry.jpeg(cg) else { deliver(nil); return }
        let end = CACurrentMediaTime()
        // 相机样本时间戳使用主机时钟，与 CACurrentMediaTime 同源。
        let pipeline = stamp.isValid ? (end - stamp.seconds) * 1000 : -1
        deliver(SharedFrame(data: data, pipelineMs: pipeline, encodeMs: (end - begin) * 1000))
    }
}

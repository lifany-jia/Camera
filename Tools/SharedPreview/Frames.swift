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

    /// 生成共享画面上的线稿层（透明底，尺寸为 size）。overlayLayer 同时供离线检查使用。
    /// placement：线稿基准矩形在画布中的归一化位置；transform：绕基准矩形中心的缩放、旋转，
    /// 位移为相对画布宽高的比例。
    @MainActor static func overlayLayer(size: CGSize, guide: ReferenceGuide?, erased: [EraseStroke],
                                        placement: CGRect?, transform: LineTransform) -> CGImage? {
        var layer: CGImage?
        if let guide {
            let place = placement ?? CGRect(x: 0, y: 0, width: 1, height: 1)
            let lw = max(1, place.width * size.width), lh = max(1, place.height * size.height)
            if let part = ImageRenderer(content: GuideOverlay(guide: guide, erased: erased).frame(width: lw, height: lh)).cgImage {
                let full = place == CGRect(x: 0, y: 0, width: 1, height: 1)
                if full && transform.isIdentity {
                    layer = part
                } else if let ctx = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                                              bitsPerComponent: 8, bytesPerRow: 0,
                                              space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
                    // CGContext 原点在左下，归一化矩形的 y 从上往下。
                    let rect = CGRect(x: place.minX * size.width, y: (1 - place.maxY) * size.height, width: lw, height: lh)
                    if transform.isIdentity {
                        ctx.draw(part, in: rect)
                    } else {
                        // transform.offset 是相对画布宽高的比例。
                        let cx = rect.midX + transform.offset.width * size.width
                        let cy = rect.midY - transform.offset.height * size.height
                        ctx.translateBy(x: cx, y: cy)
                        // CGContext 的 y 轴向上，顺时针为正需要取负。
                        ctx.rotate(by: -transform.rotation)
                        ctx.scaleBy(x: transform.scale, y: transform.scale)
                        ctx.draw(part, in: CGRect(x: -lw / 2, y: -lh / 2, width: lw, height: lh))
                    }
                    layer = ctx.makeImage()
                }
            }
        }
        return layer
    }

    /// canvasRatio：画布宽高比（nil 时沿用线稿/默认比例）；placement：线稿在画布中的归一化矩形
    /// （nil 为铺满）。手动调整画布比例或拖动线稿后，观看端看到的画面比例和线稿位置与摄影师一致。
    @MainActor func configure(angle: CGFloat, guide: ReferenceGuide?, erased: [EraseStroke] = [],
                              canvasRatio: CGFloat? = nil, placement: CGRect? = nil,
                              transform: LineTransform = .identity) {
        let aspect = canvasRatio ?? guide.map { CGFloat($0.image.width) / CGFloat($0.image.height) }
            ?? (angle == 0 || angle == 180 ? 4.0 / 3 : 0.75)
        let size = ShareGeometry.size(aspect)
        let layer = Self.overlayLayer(size: size, guide: guide, erased: erased, placement: placement, transform: transform)
        let result = layer
        queue.async {
            self.ratio = aspect
            self.rotation = angle == 90 ? .right : angle == 180 ? .down : angle == 270 ? .left : .up
            self.overlay = result.map { CIImage(cgImage: $0) }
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

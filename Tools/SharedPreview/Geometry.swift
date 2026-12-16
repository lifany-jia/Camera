import AVFoundation
import CoreImage
import ImageIO

enum ShareGeometry {
    /// 共享画面最长边，接收端也按此上限解码。
    static let side: CGFloat = 720
    /// 单帧字节上限，超过即视为异常数据丢弃。
    static let maxBytes = 500_000

    static func size(_ ratio: CGFloat) -> CGSize {
        CGSize(width: max(1, (side * min(1, ratio)).rounded()),
               height: max(1, (side / max(1, ratio)).rounded()))
    }

    static func fill(_ source: CIImage, size: CGSize) -> CIImage {
        let crop = AVMakeRect(aspectRatio: size, insideRect: source.extent)
        return source.cropped(to: crop)
            .transformed(by: CGAffineTransform(translationX: -crop.minX, y: -crop.minY))
            .transformed(by: CGAffineTransform(scaleX: size.width/crop.width, y: size.height/crop.height))
    }

    /// 发送端编码：只用 ImageIO，便于在 macOS 上用 CheckGeometry 自测。
    static func jpeg(_ image: CGImage, quality: CGFloat = 0.58) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    /// 接收端解码：只接受不超过上限的 JPEG，最长边不超过 720。
    static func decode(_ data: Data) -> CGImage? {
        // 新协议在 JPEG 前加 1 字节帧序号；JPEG 以 FF D8 开头，不会与序号混淆。
        let data = data.count > 2 && !(data[data.startIndex] == 0xFF && data[data.startIndex+1] == 0xD8)
            ? data.dropFirst() : data
        guard data.count < maxBytes,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetType(source) as String? == "public.jpeg" else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(side)
        ] as CFDictionary)
    }
}

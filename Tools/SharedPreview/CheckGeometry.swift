import AVFoundation
import CoreImage
import ImageIO

@main enum CheckGeometry {
    static func main() {
        let source = CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 1920, height: 1440))
        for orientation: CGImagePropertyOrientation in [.left, .right, .down, .up] {
            let image = source.oriented(orientation)
            let ratios: [CGFloat] = [0.75, 1.3333333333, 1, 0.5625, 1.7777777778]
            for ratio in ratios {
                let size = ShareGeometry.size(ratio)
                precondition(max(size.width, size.height) == 720)
                let bounds = ShareGeometry.fill(image, size: size).extent
                precondition(abs(bounds.midX-size.width/2) < 0.01 && abs(bounds.midY-size.height/2) < 0.01)
                precondition(abs(bounds.width-size.width) < 0.01 && abs(bounds.height-size.height) < 0.01)
            }
        }
        print("20 crop checks passed")

        // 帧编解码：竖幅、横幅、方形三种尺寸往返，尺寸不变且低于字节上限。
        let context = CIContext()
        let gradient = CIFilter(name: "CILinearGradient", parameters: [
            "inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 720, y: 720),
            "inputColor0": CIColor(red: 0.9, green: 0.3, blue: 0.1), "inputColor1": CIColor(red: 0.1, green: 0.4, blue: 0.9)
        ])!.outputImage!
        var codec = 0
        for ratio: CGFloat in [0.75, 1.3333333333, 1] {
            let size = ShareGeometry.size(ratio)
            let cg = context.createCGImage(gradient, from: CGRect(origin: .zero, size: size))!
            let data = ShareGeometry.jpeg(cg)!
            precondition(data.count < ShareGeometry.maxBytes)
            let back = ShareGeometry.decode(data)!
            precondition(back.width == Int(size.width) && back.height == Int(size.height))
            codec += 1
        }
        // 非 JPEG、超限和损坏数据都必须被拒绝。
        let cg = context.createCGImage(gradient, from: CGRect(x: 0, y: 0, width: 64, height: 64))!
        let png = NSMutableData()
        let destination = CGImageDestinationCreateWithData(png, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, cg, nil)
        precondition(CGImageDestinationFinalize(destination))
        precondition(ShareGeometry.decode(png as Data) == nil); codec += 1
        precondition(ShareGeometry.decode(Data(repeating: 0xFF, count: ShareGeometry.maxBytes)) == nil); codec += 1
        precondition(ShareGeometry.decode(Data("123456".utf8)) == nil); codec += 1
        precondition(ShareGeometry.decode(Data([1])) == nil); codec += 1
        print("\(codec) frame codec checks passed")
    }
}

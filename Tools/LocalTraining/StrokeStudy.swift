import CoreML
import Vision
import ImageIO

@main
struct StrokeStudy {
    static func main() throws {
        let args = CommandLine.arguments
        let folder = URL(fileURLWithPath: args[1])
        let compiled = try MLModel.compileModel(at: URL(fileURLWithPath: "Camera/PoseGuide.mlpackage"))
        defer { try? FileManager.default.removeItem(at: compiled) }
        let model = try MLModel(contentsOf: compiled)
        for path in args.dropFirst(2) {
            try autoreleasepool {
                let url = URL(fileURLWithPath: path)
                let base = folder.appendingPathComponent(url.deletingPathExtension().lastPathComponent)
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let photo = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 1200
                      ] as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
                let people = VNGeneratePersonSegmentationRequest()
                people.qualityLevel = .accurate
                people.outputPixelFormat = kCVPixelFormatType_OneComponent8
                try VNImageRequestHandler(cgImage: photo).perform([people])
                guard let mask = people.results?.first?.pixelBuffer else { throw CocoaError(.coderValueNotFound) }
                let guide = try LocalPoseModel.render(photo: photo, mask: mask, model: model)
                let png = base.appendingPathExtension("png")
                guard let dst = CGImageDestinationCreateWithURL(png as CFURL, "public.png" as CFString, 1, nil)
                else { throw CocoaError(.fileWriteUnknown) }
                CGImageDestinationAddImage(dst, guide, nil)
                guard CGImageDestinationFinalize(dst) else { throw CocoaError(.fileWriteUnknown) }
                try FileManager.default.moveItem(at: folder.appendingPathComponent("current.f32"),
                                                to: base.appendingPathExtension("f32"))
            }
        }
    }
}

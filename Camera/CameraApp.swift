import AVFoundation
import ImageIO
import Photos
import PhotosUI
import SwiftUI

@main
struct CameraApp: App {
    @StateObject private var link = PreviewLink()

    init() { ReferenceGuide.benchIfRequested(); ReferenceGuide.prewarm() }

    var body: some Scene {
        WindowGroup { Viewfinder(link: link) }
    }
}

struct Viewfinder: View {
    @ObservedObject var link: PreviewLink
    @StateObject private var camera = RearCamera()
    @Environment(\.scenePhase) private var phase
    @State private var selection: PhotosPickerItem?
    @State private var guide: ReferenceGuide?
    @State private var loading = false
    @State private var error: String?
    @State private var inspect = false
    @State private var angle: CGFloat = 90
    @State private var viewerPresented = false
    @AppStorage("shareStats") private var showStats = false

    private var referenceRatio: CGFloat? {
        guide.map { CGFloat($0.image.width) / CGFloat($0.image.height) }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                // 长按标题 1 秒开关共享调试统计。
                Text("构图相机").font(.headline)
                    .onLongPressGesture(minimumDuration: 1) { showStats.toggle() }
                Spacer()
                ShareControls(link: link) { viewerPresented = true }
                if guide != nil {
                    Button(inspect ? "返回取景" : "对照原图") { inspect.toggle() }
                }
            }.padding(.horizontal)
            GeometryReader { geometry in
                let landscape = geometry.size.width > geometry.size.height
                let ratio = referenceRatio ?? (landscape ? 4.0 / 3 : 3.0 / 4)
                let canvas = AVMakeRect(aspectRatio: CGSize(width: ratio, height: 1),
                                        insideRect: CGRect(origin: .zero, size: geometry.size))
                ZStack {
                    Preview(session: camera.session, angle: $angle)
                    if let guide {
                        if inspect {
                            Color.black
                            Image(decorative: guide.image, scale: 1).resizable().scaledToFit()
                        }
                        GuideOverlay(guide: guide)
                        if guide.image.width != guide.image.height && landscape != (guide.image.width > guide.image.height) {
                            Text("旋转手机可更贴合参考图").font(.caption)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    }
                }
                .frame(width: canvas.width, height: canvas.height)
                .clipped()
                .overlay(alignment: .topLeading) {
                    if showStats && link.streaming { ShareStatsPanel(stats: link.stats) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if loading { ProgressView("正在生成构图线稿") }
            if let notice = error ?? camera.message { Text(notice).font(.footnote) }
            if let guide, guide.poseCount > 1 { Text("参考图中有多个人物").font(.footnote) }
            if let guide, !guide.hasPeople { Text("未识别到人物，仍可拍摄").font(.footnote) }
            HStack {
                PhotosPicker(selection: $selection, matching: .images) {
                    VStack {
                        if let guide {
                            Image(decorative: guide.image, scale: 1).resizable().scaledToFit().frame(height: 34)
                        } else { Image(systemName: "photo.on.rectangle") }
                        Text(guide == nil ? "导入参考图" : "更换参考图").font(.caption)
                    }.frame(maxWidth: .infinity)
                }
                Button { camera.capture(angle: angle, aspectRatio: referenceRatio) } label: {
                    Circle().fill(.white).padding(5).overlay(Circle().stroke(.white, lineWidth: 2))
                        .frame(width: 64, height: 64)
                }.accessibilityLabel("拍照").disabled(!camera.ready || camera.busy || inspect)
                    .opacity(camera.ready && !inspect && !camera.busy ? 1 : 0.4)
                Button("清除线稿") {
                    selection = nil
                    guide = nil
                    inspect = false
                }.font(.caption).frame(maxWidth: .infinity).disabled(guide == nil)
            }
        }
        .padding(.vertical, 8)
        .background(.black)
        .tint(.white)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $viewerPresented, onDismiss: { link.stop() }) {
            ViewerSheet(link: link) { viewerPresented = false }
        }
        // 观看面板打开时由面板内显示失败原因，这里只负责摄影师端。
        .alert("共享提示", isPresented: Binding(get: { link.failed && !viewerPresented },
                                              set: { if !$0 { link.failed = false } })) {
            Button("知道了", role: .cancel) {}
        } message: { Text(link.notice) }
        .onChange(of: link.streaming, initial: true) {
            configureStream()
            camera.attach(link.streaming ? link.frames : nil)
        }
        .onChange(of: guide?.image) { configureStream() }
        .onChange(of: angle) { configureStream() }
        .onDisappear { camera.attach(nil); camera.stop() }
        .task(id: phase) {
            if phase == .active { await camera.activate() }
            else { camera.stop() }
        }
        .onChange(of: phase) {
            // 后台或锁屏后系统会断开近场连接，这里主动断开并清空观看端画面，避免停在旧帧上。
            if phase == .background { link.suspend("已进入后台或锁屏，共享已断开。回到前台后请重新连接。") }
        }
        .task(id: selection) {
            error = nil
            loading = selection != nil
            guard let selection else { return }
            defer { if !Task.isCancelled { loading = false } }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                try Task.checkCancellation()
                let result = try await ReferenceGuide.analyze(data)
                try Task.checkCancellation()
                guide = result
                inspect = false
            } catch {
                if !Task.isCancelled { self.error = "无法生成线稿，请重新选择参考图。" }
            }
        }
    }
    @MainActor private func configureStream() {
        guard link.streaming else { return }
        link.frames.configure(angle: angle, guide: guide)
    }
}

final class RearCamera: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "camera.session")
    private let output = AVCapturePhotoOutput()
    // Accessed only on the session queue; one photo is in flight at a time.
    private var captureRatio: CGFloat?
    // 以下两项只在会话队列读写：拍照进行中不重配会话，共享输出的增删推迟到本张照片完成后。
    private var capturing = false
    private var deferredFrames: SharedFrames??
    @Published var ready = false
    @Published var busy = false
    @Published var message: String?

    @MainActor func activate() async {
        var status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .video)
            status = AVCaptureDevice.authorizationStatus(for: .video)
        }
        guard !Task.isCancelled else { return }
        guard status == .authorized else {
            message = "相机访问受限，请在系统设置中检查权限。"
            return
        }
        message = nil
        queue.async { [self] in
            if session.inputs.isEmpty {
                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                      let input = try? AVCaptureDeviceInput(device: device),
                      session.canAddInput(input) else {
                    DispatchQueue.main.async { self.message = "后置相机不可用。" }
                    return
                }
                session.beginConfiguration()
                session.sessionPreset = .photo
                session.addInput(input)
                guard session.canAddOutput(output) else {
                    session.removeInput(input)
                    session.commitConfiguration()
                    DispatchQueue.main.async { self.message = "无法启动拍照功能。" }
                    return
                }
                session.addOutput(output)
                session.commitConfiguration()
            }
            if !session.isRunning { session.startRunning() }
            let running = session.isRunning
            DispatchQueue.main.async { self.ready = running }
        }
    }

    @MainActor func capture(angle: CGFloat, aspectRatio: CGFloat?) {
        guard ready, !busy else { return }
        busy = true
        message = nil
        queue.async { [self] in
            guard session.isRunning, let connection = output.connection(with: .video) else {
                finish("相机尚未就绪。")
                return
            }
            if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
            captureRatio = aspectRatio
            capturing = true
            output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation() else {
            finish("拍摄失败，请重试。")
            return
        }
        queue.async { [self] in
            do {
                let result = try captureRatio.map { try Self.crop(data, to: $0) } ?? data
                save(result)
            } catch { finish("照片裁切失败，请重试。") }
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: Error?) {
        queue.async { [self] in
            capturing = false
            if let frames = deferredFrames {
                deferredFrames = nil
                reconfigure(frames)
            }
        }
    }

    static func crop(_ data: Data, to aspectRatio: CGFloat) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        // ImageIO exposes sensor pixels before the EXIF display rotation.
        let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
        let ratio = (5...8).contains(orientation) ? 1/aspectRatio : aspectRatio
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let fit = AVMakeRect(aspectRatio: CGSize(width: ratio, height: 1), insideRect: bounds)
        let width = max(1, Int(fit.width.rounded())), height = max(1, Int(fit.height.rounded()))
        if width == image.width && height == image.height { return data }
        let rect = CGRect(x: (image.width-width)/2, y: (image.height-height)/2, width: width, height: height)
        let output = NSMutableData()
        guard let cropped = image.cropping(to: rect),
              let destination = CGImageDestinationCreateWithData(output, type, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        var metadata = properties
        metadata[kCGImagePropertyPixelWidth] = width
        metadata[kCGImagePropertyPixelHeight] = height
        if var exif = metadata[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            exif[kCGImagePropertyExifPixelXDimension] = width
            exif[kCGImagePropertyExifPixelYDimension] = height
            metadata[kCGImagePropertyExifDictionary] = exif
        }
        metadata[kCGImageDestinationLossyCompressionQuality] = 0.97
        CGImageDestinationAddImage(destination, cropped, metadata as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
        return output as Data
    }

    private func save(_ data: Data) {
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                finish("照片未保存，请在设置中允许添加照片。")
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
                }
                finish("照片已存入相册")
            } catch { finish("照片保存失败，请检查相册权限与可用空间。") }
        }
    }

    private func finish(_ text: String) {
        DispatchQueue.main.async { self.message = text; self.busy = false }
    }

    private var streamOutput: AVCaptureVideoDataOutput?
    func attach(_ frames: SharedFrames?) {
        queue.async { [self] in
            if capturing {
                deferredFrames = .some(frames)
                return
            }
            deferredFrames = nil
            reconfigure(frames)
        }
    }

    // 仅在会话队列调用。
    private func reconfigure(_ frames: SharedFrames?) {
        if frames == nil && streamOutput == nil { return }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if let old = streamOutput {
            old.setSampleBufferDelegate(nil, queue: nil)
            session.removeOutput(old)
            streamOutput = nil
        }
        guard let frames else { return }
        let video = AVCaptureVideoDataOutput()
        guard session.canAddOutput(video) else {
            frames.unavailable()
            return
        }
        video.alwaysDiscardsLateVideoFrames = true
        video.setSampleBufferDelegate(frames, queue: frames.queue)
        session.addOutput(video)
        streamOutput = video
        if let c = video.connection(with: .video), c.isVideoRotationAngleSupported(0) {
            c.videoRotationAngle = 0
        }
    }

    @MainActor func stop() {
        ready = false
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }
}

private struct Preview: UIViewRepresentable {
    let session: AVCaptureSession
    @Binding var angle: CGFloat
    final class Surface: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    }
    func makeUIView(context: Context) -> Surface {
        let view = Surface()
        let preview = view.layer as! AVCaptureVideoPreviewLayer
        preview.videoGravity = .resizeAspectFill
        preview.session = session
        return view
    }
    func updateUIView(_ view: Surface, context: Context) {
        guard let scene = view.window?.windowScene,
              let layer = view.layer as? AVCaptureVideoPreviewLayer else { return }
        let rotation: CGFloat
        switch scene.interfaceOrientation {
        case .landscapeRight: rotation = 0
        case .landscapeLeft: rotation = 180
        case .portraitUpsideDown: rotation = 270
        default: rotation = 90
        }
        if let connection = layer.connection, connection.isVideoRotationAngleSupported(rotation) {
            connection.videoRotationAngle = rotation
        }
        if angle != rotation { DispatchQueue.main.async { angle = rotation } }
    }
}

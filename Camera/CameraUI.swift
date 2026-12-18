import ImageIO
import MultipeerConnectivity
import SwiftUI
import UniformTypeIdentifiers

/// 本 App 拍过的照片。拍照后在 Application Support/History 存一份长边 2048 px 的 JPEG（原图另存系统相册），
/// 供左下角缩略图和历史浏览使用，不需要读取相册的权限。
@MainActor final class PhotoHistory: ObservableObject {
    /// 新的在前。
    @Published private(set) var items: [URL] = []
    @Published private(set) var thumbnail: UIImage?
    nonisolated let folder: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder = base.appendingPathComponent("History", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        reload()
    }

    func reload() {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        items = files.filter { $0.pathExtension == "jpg" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
        thumbnail = items.first.flatMap { Self.image($0, maxPixel: 180) }
    }

    /// 任意线程调用：缩小、写盘，然后在主线程刷新缩略图。
    nonisolated func add(_ data: Data) {
        guard let jpeg = Self.preview(data, maxPixel: 2048) else { return }
        let name = String(format: "%013.0f", Date().timeIntervalSince1970*1000) + ".jpg"
        guard (try? jpeg.write(to: folder.appendingPathComponent(name), options: .atomic)) != nil else { return }
        Task { @MainActor in self.reload() }
    }

    nonisolated static func preview(_ data: Data, maxPixel: Int) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel] as CFDictionary) else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }

    nonisolated static func image(_ url: URL, maxPixel: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixel] as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}

/// 历史照片：左右滑动浏览，新的在前。
struct HistoryViewer: View {
    @ObservedObject var history: PhotoHistory
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            if history.items.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle").font(.system(size: 40))
                    Text("还没有拍过照片")
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                TabView(selection: $index) {
                    ForEach(Array(history.items.enumerated()), id: \.element) { i, url in
                        HistoryPage(url: url).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea()
            }
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold))
                        .frame(width: 40, height: 40).background(.ultraThinMaterial, in: Circle())
                }.accessibilityLabel("关闭")
                Spacer()
                if !history.items.isEmpty {
                    Text("\(min(index, history.items.count-1)+1) / \(history.items.count)")
                        .font(.subheadline.monospacedDigit())
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(.ultraThinMaterial, in: Capsule())
                }
            }
            .padding(.horizontal, 16).padding(.top, 8)
        }
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
    }
}

private struct HistoryPage: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image { Image(uiImage: image).resizable().scaledToFit() } else { ProgressView() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: url) { image = await Task.detached { PhotoHistory.image(url, maxPixel: 2048) }.value }
    }
}

/// 功能按钮的外观：只有图标，没有圆形底。未选中白色，选中象牙色；加轻微阴影，压在亮画面上也看得清。
/// background 为真时保留原来的圆形底（取景框内的撤销按钮用）。
struct RoundIcon: View {
    let systemName: String
    var active = false
    var size: CGFloat = 44
    var background = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: background ? size*0.4 : size*0.5, weight: .medium))
            .foregroundStyle(active ? (background ? Color.black : GuideOverlay.ivory) : Color.white)
            .frame(width: size, height: size)
            .background {
                if background {
                    Circle().fill(active ? AnyShapeStyle(GuideOverlay.ivory) : AnyShapeStyle(Color(white: 0.2).opacity(0.85)))
                }
            }
            .shadow(color: .black.opacity(background ? 0 : 0.45), radius: 2, y: 0.5)
            .contentShape(Circle())
    }
}

/// 按钮触感：功能行按钮、画布选项点按时的轻微震动。
enum Haptics {
    @MainActor static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

/// 橡皮擦大小滑块：细轨道（已选部分象牙色，其余暗色），滑块是 11 pt 的象牙色小圆点。
/// 整条轨道都可拖动，点击轨道也会跳到该处；支持 VoiceOver 上下调节。
struct DotSlider: View {
    @Binding var value: CGFloat
    let range: ClosedRange<CGFloat>
    var onEditingChanged: (Bool) -> Void = { _ in }

    private let dot: CGFloat = 11
    @State private var editing = false

    private var fraction: CGFloat {
        let span = range.upperBound - range.lowerBound
        return span > 0 ? min(max((value - range.lowerBound) / span, 0), 1) : 0
    }

    var body: some View {
        GeometryReader { g in
            let width = max(g.size.width - dot, 1)
            let x = dot / 2 + fraction * width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.22)).frame(height: 3)
                Capsule().fill(GuideOverlay.ivory).frame(width: x, height: 3)
                Circle().fill(GuideOverlay.ivory)
                    .frame(width: dot, height: dot)
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 0.5)
                    .scaleEffect(editing ? 1.25 : 1)
                    .offset(x: x - dot / 2)
            }
            .frame(width: g.size.width, height: g.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g2 in
                        if !editing {
                            editing = true
                            onEditingChanged(true)
                        }
                        let f = min(max((g2.location.x - dot / 2) / width, 0), 1)
                        value = range.lowerBound + f * (range.upperBound - range.lowerBound)
                    }
                    .onEnded { _ in
                        editing = false
                        onEditingChanged(false)
                    }
            )
            .animation(.easeOut(duration: 0.12), value: editing)
        }
        .frame(height: 36)
        .accessibilityElement()
        .accessibilityLabel("橡皮擦大小")
        .accessibilityValue("\(Int(value.rounded()))")
        .accessibilityAdjustableAction { direction in
            let step: CGFloat = 5
            switch direction {
            case .increment: value = min(value + step, range.upperBound)
            case .decrement: value = max(value - step, range.lowerBound)
            @unknown default: break
            }
            onEditingChanged(false)
        }
    }
}

/// 按下即触发、松开即结束的按压跟踪（无长按延时）。用 UIKit 触摸事件，
/// 手指滑出、系统取消触摸、切到后台时同样视为松开，避免原图卡住不消失。
struct HoldTracker: UIViewRepresentable {
    var enabled = true
    var onChange: (Bool) -> Void

    func makeUIView(context: Context) -> Pad { Pad() }
    func updateUIView(_ pad: Pad, context: Context) {
        pad.onChange = onChange
        pad.isUserInteractionEnabled = enabled
        if !enabled { pad.release() }
    }

    final class Pad: UIView {
        var onChange: ((Bool) -> Void)?
        private var down = false
        private var observers: [NSObjectProtocol] = []

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            isMultipleTouchEnabled = false
            for name in [UIApplication.willResignActiveNotification, UIApplication.didEnterBackgroundNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    self?.release()
                })
            }
        }
        required init?(coder: NSCoder) { fatalError() }
        deinit { observers.forEach { NotificationCenter.default.removeObserver($0) } }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { set(true) }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { set(false) }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { set(false) }
        override func didMoveToWindow() { if window == nil { release() } }

        func release() { set(false) }
        private func set(_ value: Bool) {
            guard down != value else { return }
            down = value
            onChange?(value)
        }
    }
}

/// 摄影师选择共享对象：搜索附近手机 → 选择 → 核对号码 → 开始共享。复用 PreviewLink 的连接逻辑。
struct ShareSheet: View {
    @ObservedObject var link: PreviewLink
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("共享取景").font(.headline).padding(.top, 18)
            VStack(spacing: 12) {
                if link.failed {
                    Text(link.notice).multilineTextAlignment(.center)
                    Button("重新搜索") { link.browse() }.buttonStyle(.borderedProminent)
                } else if let code = link.code {
                    Text("请与对方核对号码")
                    Text(code).font(.system(size: 44, weight: .bold, design: .monospaced))
                    Text("两台手机号码一致时开始共享。共享实时取景和线稿。").font(.footnote).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("一致，开始共享") { link.confirm() }.buttonStyle(.borderedProminent)
                } else if link.connecting {
                    ProgressView("正在连接…")
                } else if link.peers.isEmpty {
                    ProgressView("正在搜索附近的手机…")
                    Text("请对方打开本 App，进入线稿模式点“观看”。").font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text("选择共享对象").font(.subheadline).foregroundStyle(.secondary)
                    ForEach(link.peers, id: \.self) { peer in
                        Button { link.invite(peer) } label: {
                            HStack {
                                Image(systemName: "iphone")
                                Text(peer.displayName)
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Button("取消") { link.stop(); onClose() }.buttonStyle(.bordered).padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
        .foregroundStyle(.white)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}

#if DEBUG
/// 仅调试版：用启动参数把界面摆到指定状态，便于在没有相机的模拟器里截图。
/// -uiMockFrame <图片路径> 代替相机画面；-uiReference <图片路径> 载入参考图；-uiSeedHistory 1 写入示例历史；
/// -uiState collapsed|expanded|reference|compare|eraser|share|watch|history|flip。
enum UIDemo {
    static func value(_ key: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-" + key), i+1 < args.count else { return nil }
        return args[i+1]
    }
    static let mockFrame: UIImage? = value("uiMockFrame").flatMap { UIImage(contentsOfFile: $0) }
    static var active: Bool { mockFrame != nil }
}
#endif


/// 线稿自定义编辑的手势层，盖住整个取景框。
/// 未编辑时：在线稿上长按约 0.35 秒进入编辑（震动一次），长按后不松手可直接拖动。
/// 编辑中：单指拖动；双指同时缩放、旋转、平移；点线稿以外退出；双击线稿复位。
struct LineEditTracker: UIViewRepresentable {
    var editing: Bool
    /// 线稿基准矩形与当前变换，用于判断触点是否在线稿上。
    var base: CGRect
    var transform: LineTransform
    var onEnter: () -> Void
    /// 单指拖动的累计位移（相对手势开始）。
    var onDrag: (CGSize) -> Void
    /// 双指手势：相对开始时的缩放、旋转（弧度）和中心位移。
    var onPinch: (_ scale: CGFloat, _ rotation: CGFloat, _ translation: CGSize) -> Void
    var onGestureBegan: () -> Void
    var onGestureEnded: () -> Void
    var onTapOutside: () -> Void
    var onDoubleTap: () -> Void

    func makeUIView(context: Context) -> Pad { Pad() }
    func updateUIView(_ pad: Pad, context: Context) {
        pad.editing = editing
        pad.base = base
        pad.lineTransform = transform
        pad.onEnter = onEnter
        pad.onDrag = onDrag
        pad.onPinch = onPinch
        pad.onGestureBegan = onGestureBegan
        pad.onGestureEnded = onGestureEnded
        pad.onTapOutside = onTapOutside
        pad.onDoubleTap = onDoubleTap
    }

    final class Pad: UIView, UIGestureRecognizerDelegate {
        var editing = false
        var base = CGRect.zero
        var lineTransform = LineTransform.identity
        var onEnter: (() -> Void)?
        var onDrag: ((CGSize) -> Void)?
        var onPinch: ((CGFloat, CGFloat, CGSize) -> Void)?
        var onGestureBegan: (() -> Void)?
        var onGestureEnded: (() -> Void)?
        var onTapOutside: (() -> Void)?
        var onDoubleTap: (() -> Void)?

        private let press = UILongPressGestureRecognizer()
        private let pan = UIPanGestureRecognizer()
        private let pinch = UIPinchGestureRecognizer()
        private let rotate = UIRotationGestureRecognizer()
        private let twoPan = UIPanGestureRecognizer()
        private let tap = UITapGestureRecognizer()
        private let doubleTap = UITapGestureRecognizer()
        private var pressStart = CGPoint.zero
        private var pressActive = false
        private var pinching = false
        private var twoStart = CGPoint.zero

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            isMultipleTouchEnabled = true
            press.minimumPressDuration = 0.35
            press.allowableMovement = 10
            pan.maximumNumberOfTouches = 1
            twoPan.minimumNumberOfTouches = 2
            twoPan.maximumNumberOfTouches = 2
            doubleTap.numberOfTapsRequired = 2
            tap.require(toFail: doubleTap)
            for g in [press, pan, pinch, rotate, twoPan, tap, doubleTap] as [UIGestureRecognizer] {
                g.delegate = self
                addGestureRecognizer(g)
            }
            press.addTarget(self, action: #selector(handlePress(_:)))
            pan.addTarget(self, action: #selector(handlePan(_:)))
            pinch.addTarget(self, action: #selector(handlePinch(_:)))
            rotate.addTarget(self, action: #selector(handlePinch(_:)))
            twoPan.addTarget(self, action: #selector(handlePinch(_:)))
            tap.addTarget(self, action: #selector(handleTap(_:)))
            doubleTap.addTarget(self, action: #selector(handleDoubleTap(_:)))
        }
        required init?(coder: NSCoder) { fatalError() }

        private func inside(_ p: CGPoint) -> Bool {
            LinePlacement.contains(p, base: base, lineTransform, margin: 8)
        }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            let p = touch.location(in: self)
            if g === press { return inside(p) }
            if g === pan || g === doubleTap { return editing && inside(p) }
            if g === tap || g === pinch || g === rotate || g === twoPan { return editing }
            return true
        }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            let two: [UIGestureRecognizer] = [pinch, rotate, twoPan]
            return two.contains(g) && two.contains(other)
        }

        @objc private func handlePress(_ g: UILongPressGestureRecognizer) {
            let p = g.location(in: self)
            switch g.state {
            case .began:
                pressActive = true
                pressStart = p
                if !editing {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onEnter?()
                }
                onGestureBegan?()
            case .changed:
                guard pressActive, !pinching else { return }
                onDrag?(CGSize(width: p.x - pressStart.x, height: p.y - pressStart.y))
            case .ended, .cancelled, .failed:
                guard pressActive else { return }
                pressActive = false
                onGestureEnded?()
            default: break
            }
        }

        @objc private func handlePan(_ g: UIPanGestureRecognizer) {
            let t = g.translation(in: self)
            switch g.state {
            case .began: onGestureBegan?()
            case .changed:
                guard !pinching else { return }
                onDrag?(CGSize(width: t.x, height: t.y))
            case .ended, .cancelled, .failed: onGestureEnded?()
            default: break
            }
        }

        @objc private func handlePinch(_ g: UIGestureRecognizer) {
            let two: [UIGestureRecognizer] = [pinch, rotate, twoPan]
            switch g.state {
            case .began:
                if !pinching {
                    pinching = true
                    twoStart = twoPan.translation(in: self)
                    onGestureBegan?()
                }
            case .changed:
                guard pinching else { return }
                let t = twoPan.translation(in: self)
                onPinch?(pinch.scale, rotate.rotation, CGSize(width: t.x - twoStart.x, height: t.y - twoStart.y))
            case .ended, .cancelled, .failed:
                let othersActive = two.contains { $0 !== g && ($0.state == .began || $0.state == .changed) }
                if pinching && !othersActive {
                    pinching = false
                    onGestureEnded?()
                }
            default: break
            }
        }

        @objc private func handleTap(_ g: UITapGestureRecognizer) {
            guard editing else { return }
            if !inside(g.location(in: self)) { onTapOutside?() }
        }

        @objc private func handleDoubleTap(_ g: UITapGestureRecognizer) {
            guard editing, inside(g.location(in: self)) else { return }
            onDoubleTap?()
        }
    }
}

/// 固定圆角的裁切容器：圆角由 UIKit 图层的 cornerRadius 裁切，SwiftUI 动画改变尺寸时每一帧都保持圆角。
/// SwiftUI 的 clipShape 在 withAnimation 触发布局动画时，动画期间的 UIKit 子视图（相机预览层）可能不被裁切。
struct RoundedClipContainer<Content: View>: UIViewRepresentable {
    var radius: CGFloat
    @ViewBuilder var content: Content

    func makeUIView(context: Context) -> ClipView {
        let view = ClipView()
        view.layer.cornerRadius = radius
        view.layer.cornerCurve = .continuous
        view.layer.masksToBounds = true
        view.backgroundColor = .clear
        let host = context.coordinator.host
        host.view.backgroundColor = .clear
        host.safeAreaRegions = []
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.rootView = AnyView(content)
        return view
    }

    func updateUIView(_ view: ClipView, context: Context) {
        view.layer.cornerRadius = radius
        context.coordinator.host.rootView = AnyView(content)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: ClipView, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 0, height: proposal.height ?? 0)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator {
        let host = UIHostingController<AnyView>(rootView: AnyView(EmptyView()))
        init() {}
    }
    final class ClipView: UIView {}

    init(radius: CGFloat, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.content = content()
    }
}

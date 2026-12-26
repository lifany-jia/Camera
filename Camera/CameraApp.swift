import AVFoundation
import MultipeerConnectivity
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
    @StateObject private var history = PhotoHistory()
    @Environment(\.scenePhase) private var phase
    @State private var selection: PhotosPickerItem?
    @State private var guide: ReferenceGuide?
    @State private var loading = false
    @State private var angle: CGFloat = 90
    /// 线稿模式：显示线稿，右下功能键向左展开参考图、对比、擦除、共享、观看。
    @State private var lineMode = false
    @State private var comparing = false
    /// 对比时原图的不透明度：只大概看一眼参考，能透过它看清正在拍的模特。
    static let compareOpacity = 0.28
    @State private var erasing = false
    @State private var erased: [EraseStroke] = []
    @State private var stroke: [CGPoint]?
    /// 自定义画布：自动（跟随参考图比例）或固定比例。
    @State private var canvasMode: CanvasMode = .auto
    @State private var canvasMenu = false
    /// 线稿相对画布中心的位移，单位为点；只在固定比例（手动）模式下生效。
    /// 线稿的自定义变换（平移、缩放、旋转）；只在固定比例（手动）模式下生效。
    @State private var lineTransform = LineTransform.identity
    /// 手势开始时的变换。
    @State private var gestureBase: LineTransform?
    /// 线稿自定义编辑模式：显示选中框，可拖动、双指缩放旋转。
    @State private var editingLine = false
    @State private var snapEngaged = false
    @State private var canvasSize: CGSize = .zero
    /// 橡皮擦直径（点）。默认等于原来的线稿宽度 7%。
    @State private var eraserSize: CGFloat = 26
    @State private var sliderActive = false
    @State private var sizePreview = false
    @State private var previewTask: Task<Void, Never>?
    @State private var eraserPoint: CGPoint?
    @State private var watching = false
    @State private var sharePresented = false
    @State private var stopSharePresented = false
    @State private var historyPresented = false
    @State private var flipAngle: Double = 0
    @State private var flipping = false
    @State private var flash = false
    @State private var toast: String?
    @State private var toastTask: Task<Void, Never>?
    @AppStorage("shareStats") private var showStats = false

    private var activeGuide: ReferenceGuide? { lineMode ? guide : nil }
    private var referenceRatio: CGFloat? {
        activeGuide.map { CGFloat($0.image.width) / CGFloat($0.image.height) }
    }
    private var manualCanvas: Bool { lineMode && canvasMode != .auto }
    private var landscapeCanvas: Bool { angle == 0 || angle == 180 }

    private func guideSize(_ guide: ReferenceGuide) -> CGSize {
        CGSize(width: guide.image.width, height: guide.image.height)
    }
    /// 线稿基准矩形：等比放入画布并居中。
    private func lineBase(_ guide: ReferenceGuide, canvas: CGSize) -> CGRect {
        LinePlacement.rect(canvas: canvas, guide: guideSize(guide), offset: .zero)
    }
    private var activeTransform: LineTransform { manualCanvas ? lineTransform : .identity }

    private func exitLineEdit() {
        guard editingLine else { return }
        withAnimation(.easeOut(duration: 0.18)) { editingLine = false }
        gestureBase = nil
        configureStream()
    }

    private func resetLineTransform() {
        lineTransform = .identity
        gestureBase = nil
        snapEngaged = false
    }

    private func clearEraserInteraction() {
        stroke = nil
        eraserPoint = nil
        previewTask?.cancel()
        previewTask = nil
        sliderActive = false
        sizePreview = false
    }

    private func handlePhaseChange() {
        if phase != .active {
            comparing = false
            clearEraserInteraction()
            gestureBase = nil
            snapEngaged = false
        }
        // 后台或锁屏后系统会断开近场连接，这里主动断开并清空观看端画面，避免停在旧帧上。
        if phase == .background { link.suspend("已进入后台或锁屏，共享已断开。回到前台后请重新连接。") }
    }
    private var demo: Bool {
        #if DEBUG
        return UIDemo.active
        #else
        return false
        #endif
    }
    private var canShoot: Bool { (camera.ready || demo) && !camera.busy && !comparing }

    var body: some View {
        rootView
        .tint(.white)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
        .sheet(isPresented: Binding(get: { watching && link.image == nil }, set: { _ in }), onDismiss: {
            if link.image == nil { link.stop(); watching = false }
        }) {
            ViewerSheet(link: link) { watching = false }
        }
        .sheet(isPresented: $sharePresented, onDismiss: { if !link.streaming { link.stop() } }) {
            ShareSheet(link: link) { sharePresented = false }
        }
        .fullScreenCover(isPresented: $historyPresented) { HistoryViewer(history: history) }
        .confirmationDialog("正在共享取景", isPresented: $stopSharePresented, titleVisibility: .visible) {
            Button("停止共享", role: .destructive) { link.stop() }
            Button("继续共享", role: .cancel) {}
        }
        // 共享面板或观看面板打开时由面板内显示失败原因，这里只负责共享中途断开。
        .alert("共享提示", isPresented: Binding(get: { link.failed && !watching && !sharePresented },
                                              set: { if !$0 { link.failed = false } })) {
            Button("知道了", role: .cancel) {}
        } message: { Text(link.notice) }
        .onChange(of: link.streaming, initial: true) {
            if link.streaming { sharePresented = false }
            configureStream()
            camera.attach(link.streaming && !watching ? link.frames : nil)
        }
        .onChange(of: guide?.image) { configureStream() }
        .onChange(of: lineMode) { configureStream() }
        .onChange(of: angle) { configureStream() }
        .onChange(of: canvasSize) { configureStream() }
        .onChange(of: camera.message) {
            guard let text = camera.message else { return }
            camera.message = nil
            show(text)
        }
        .onAppear { camera.history = history }
        .onDisappear { camera.attach(nil); camera.stop() }
        .task(id: phase) {
            if demo { return }  // 截图演示模式使用静态画面，不启动相机
            if phase == .active { await camera.activate() }
            else { camera.stop() }
        }
        .onChange(of: phase) { handlePhaseChange() }
    }

    @MainActor private func loadSelection() async {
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
            setGuide(result)
        } catch {
            if !Task.isCancelled { show("无法生成线稿，请重新选择参考图") }
        }
    }

    private var rootView: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if watching, let image = link.image {
                watchScreen(image)
            } else {
                cameraScreen
            }
        }
        #if DEBUG
        .task { await demoSetup() }
        #endif
        .task(id: selection) { await loadSelection() }
        .onChange(of: erasing) { if !erasing { clearEraserInteraction() } }
    }


    // MARK: - 拍摄界面

    private var cameraScreen: some View {
        VStack(spacing: 14) {
            GeometryReader { geometry in
                let landscape = geometry.size.width > geometry.size.height
                let auto = referenceRatio ?? (landscape ? 4.0 / 3 : 3.0 / 4)
                let ratio = (lineMode ? canvasMode.ratio(landscape: landscape) : nil) ?? auto
                let canvas = AVMakeRect(aspectRatio: CGSize(width: ratio, height: 1),
                                        insideRect: CGRect(origin: .zero, size: geometry.size))
                RoundedClipContainer(radius: 22) {
                    viewfinder(canvas.size)
                }
                    .frame(width: canvas.width, height: canvas.height)
                    .blur(radius: flipping ? 4 : 0)
                    .rotation3DEffect(.degrees(flipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onChange(of: canvas.size, initial: true) { canvasSize = canvas.size }
                    .overlay {
                        // 画布选项展开时，点取景框收起。
                        if canvasMenu {
                            Color.clear.contentShape(Rectangle()).onTapGesture { closeCanvasMenu() }
                        }
                    }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: canvasMode)
            .padding(.horizontal, 10)
            .padding(.top, 6)
            eraserSlider
            canvasBand
            functionRow
            shutterRow
        }
        .padding(.bottom, 6)
        .background {
            // 画布选项展开时，点取景框以外的空白处也收起。
            if canvasMenu {
                Color.black.opacity(0.001).ignoresSafeArea().onTapGesture { closeCanvasMenu() }
            }
        }
    }

    private func viewfinder(_ size: CGSize) -> some View {
        ZStack {
            cameraLayer
            if let guide = activeGuide { guideLayers(guide, size) }
            if sizePreview {
                eraserCircle(eraserSize).position(x: size.width / 2, y: size.height / 2)
                    .transition(.opacity)
            }
            if camera.denied {
                VStack(spacing: 10) {
                    Text("相机访问受限").font(.headline)
                    Text("请在系统设置中允许使用相机").font(.footnote).foregroundStyle(.secondary)
                    Button("打开设置") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }.buttonStyle(.bordered)
                }
            }
            Color.white.opacity(flash ? 0.85 : 0).allowsHitTesting(false)
        }
        .overlay(alignment: .top) {
            if let toast {
                Text(toast).font(.footnote)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.black.opacity(0.6), in: Capsule())
                    .padding(.top, 12)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) {
            if erasing && activeGuide != nil && !erased.isEmpty {
                Button { exitLineEdit(); erased.removeLast(); configureStream() } label: { RoundIcon(systemName: "arrow.uturn.backward", size: 38, background: true) }
                    .padding(10).accessibilityLabel("撤销擦除")
            }
        }
        .overlay(alignment: .topLeading) {
            if showStats && link.streaming { ShareStatsPanel(stats: link.stats) }
        }
    }

    private func guideLayers(_ guide: ReferenceGuide, _ size: CGSize) -> some View {
        let base = lineBase(guide, canvas: size)
        let t = activeTransform
        return ZStack {
            guideImage(guide)
                .frame(width: base.width, height: base.height)
                .scaleEffect(t.scale)
                .rotationEffect(.radians(t.rotation))
                .position(x: base.midX + t.offset.width, y: base.midY + t.offset.height)
            if editingLine && manualCanvas {
                selectionBox(base, t)
            }
            if manualCanvas && !erasing && !comparing {
                // 手动模式：长按线稿进入自定义编辑。橡皮擦开启时这一层不加载，拖动用于擦除。
                LineEditTracker(editing: editingLine, base: base, transform: t, onEnter: {
                    withAnimation(.easeOut(duration: 0.18)) { editingLine = true }
                    // 与功能行互斥：进入编辑时收起画布选项（橡皮擦开启时进不了编辑）。
                    closeCanvasMenu()
                }, onDrag: { d in
                    guard let g = gestureBase else { return }
                    var n = g
                    n.offset.width += d.width
                    n.offset.height += d.height
                    lineTransform = LinePlacement.clamp(n, base: base, canvas: size)
                }, onPinch: { scale, rotation, translation in
                    guard let g = gestureBase else { return }
                    var n = g
                    n.scale = min(max(g.scale * scale, LinePlacement.minScale), LinePlacement.maxScale)
                    var angle = g.rotation + rotation
                    // 接近 0°（及 90° 的整数倍）时吸附，吸附瞬间轻震一次。
                    let quarter = CGFloat.pi / 2
                    let nearest = (angle / quarter).rounded() * quarter
                    if abs(angle - nearest) < 3 * .pi / 180 {
                        angle = nearest
                        if !snapEngaged { UISelectionFeedbackGenerator().selectionChanged(); snapEngaged = true }
                    } else {
                        snapEngaged = false
                    }
                    n.rotation = angle
                    // 缩放围绕线稿中心；双指平移同时移动线稿。
                    n.offset.width += translation.width
                    n.offset.height += translation.height
                    lineTransform = LinePlacement.clamp(n, base: base, canvas: size)
                }, onGestureBegan: {
                    gestureBase = lineTransform
                }, onGestureEnded: {
                    gestureBase = nil
                    configureStream()
                }, onTapOutside: {
                    exitLineEdit()
                }, onDoubleTap: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { resetLineTransform() }
                    Haptics.tap()
                    configureStream()
                })
            }
            if editingLine && manualCanvas && !comparing {
                // 编辑中点取景框以外由各按钮处理；这里不拦截。
                Color.clear.allowsHitTesting(false)
            }
            if erasing && !comparing { eraserLayer(size, base: base, transform: t) }
            if erasing, let p = eraserPoint {
                eraserCircle(eraserSize).position(p)
            }
        }
    }

    /// 选中框：细象牙色描边，随线稿一起旋转缩放，四角有小圆点。
    private func selectionBox(_ base: CGRect, _ t: LineTransform) -> some View {
        let w = base.width * t.scale, h = base.height * t.scale
        return ZStack {
            Rectangle().stroke(GuideOverlay.ivory, lineWidth: 1.2)
            ForEach(0..<4, id: \.self) { i in
                Circle().fill(GuideOverlay.ivory)
                    .frame(width: 8, height: 8)
                    .position(x: i % 2 == 0 ? 0 : w, y: i < 2 ? 0 : h)
            }
        }
        .frame(width: w, height: h)
        .shadow(color: .black.opacity(0.35), radius: 1.5)
        .rotationEffect(.radians(t.rotation))
        .position(x: base.midX + t.offset.width, y: base.midY + t.offset.height)
        .allowsHitTesting(false)
        .transition(.opacity)
    }

    @ViewBuilder private func guideImage(_ guide: ReferenceGuide) -> some View {
        if comparing {
            // 对比：半透明原图叠在取景上，不显示线稿。
            Image(decorative: guide.image, scale: 1).resizable().scaledToFit().opacity(Self.compareOpacity)
        } else {
            GuideOverlay(guide: guide, erased: erased + currentStroke)
        }
    }

    @ViewBuilder private var cameraLayer: some View {
        #if DEBUG
        if let mock = UIDemo.mockFrame {
            Image(uiImage: mock).resizable().scaledToFill()
        } else {
            Preview(session: camera.session, front: camera.front, angle: $angle)
        }
        #else
        Preview(session: camera.session, front: camera.front, angle: $angle)
        #endif
    }

    private var currentStroke: [EraseStroke] {
        guard let stroke else { return [] }
        return [EraseStroke(points: stroke, width: strokeWidth)]
    }
    /// 当前笔迹的笔宽，相对线稿宽度。
    @State private var strokeWidth: CGFloat = GuideOverlay.eraserWidth

    private func eraserCircle(_ diameter: CGFloat) -> some View {
        Circle().stroke(GuideOverlay.ivory, lineWidth: 2)
            .background(Circle().fill(GuideOverlay.ivory.opacity(0.18)))
            .frame(width: diameter, height: diameter)
            .shadow(color: .black.opacity(0.35), radius: 2)
            .allowsHitTesting(false)
    }

    private func eraserLayer(_ size: CGSize, base rect: CGRect, transform t: LineTransform) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    // 笔迹记录在线稿坐标中（逆变换），线稿移动、缩放、旋转后擦除痕迹仍贴在原处。
                    let p = LinePlacement.normalized(value.location, base: rect, t)
                    if stroke == nil { strokeWidth = eraserSize / max(rect.width * t.scale, 1) }
                    stroke = (stroke ?? []) + [p]
                    eraserPoint = value.location
                }
                .onEnded { _ in
                    if let stroke { erased.append(EraseStroke(points: stroke, width: strokeWidth)) }
                    stroke = nil
                    eraserPoint = nil
                    configureStream()
                })
    }

    // MARK: - 橡皮擦大小

    @ViewBuilder private var eraserSlider: some View {
        if erasing && lineMode && guide != nil {
            HStack(spacing: 14) {
                Circle().fill(GuideOverlay.ivory).frame(width: 5, height: 5)
                DotSlider(value: $eraserSize, range: 10...80) { editing in
                    sliderActive = editing
                    if editing {
                        previewTask?.cancel()
                        withAnimation(.easeOut(duration: 0.15)) { sizePreview = true }
                    } else {
                        previewTask = Task {
                            try? await Task.sleep(for: .seconds(0.8))
                            guard !Task.isCancelled else { return }
                            withAnimation(.easeOut(duration: 0.35)) { sizePreview = false }
                        }
                    }
                }
                .onChange(of: eraserSize) {
                    // 辅助功能改变数值时也显示预览。
                    guard !sliderActive else { return }
                    previewTask?.cancel()
                    withAnimation(.easeOut(duration: 0.15)) { sizePreview = true }
                    previewTask = Task {
                        try? await Task.sleep(for: .seconds(1.0))
                        guard !Task.isCancelled else { return }
                        withAnimation(.easeOut(duration: 0.35)) { sizePreview = false }
                    }
                }
                Circle().fill(GuideOverlay.ivory).frame(width: 13, height: 13)
            }
            .padding(.horizontal, 28)
            .frame(height: 36)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: - 功能行

    private struct Tool: Identifiable {
        let id: String
        let view: AnyView
    }

    /// 线稿键右侧固定；展开时其余按钮从它出发依次向左排开：参考图、对比、擦除、共享、观看。
    private var functionRow: some View {
        let tools: [Tool] = [
            Tool(id: "reference", view: AnyView(referenceButton)),
            Tool(id: "compare", view: AnyView(compareButton)),
            Tool(id: "eraser", view: AnyView(eraserButton)),
            Tool(id: "canvas", view: AnyView(canvasButton)),
            Tool(id: "share", view: AnyView(shareButton)),
            Tool(id: "watch", view: AnyView(watchButton)),
        ]
        return HStack(spacing: 10) {
            // 空白处长按 1 秒开关共享调试统计（原先长按标题）。
            Color.clear.frame(maxWidth: .infinity, maxHeight: 44).contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 1) { showStats.toggle() }
            ForEach(Array(tools.enumerated().reversed()), id: \.element.id) { k, tool in
                tool.view
                    .offset(x: lineMode ? 0 : CGFloat(k+1) * 54)
                    .scaleEffect(lineMode ? 1 : 0.4)
                    .opacity(lineMode ? 1 : 0)
                    .animation(.spring(response: 0.38, dampingFraction: 0.8).delay(lineMode ? Double(k) * 0.045 : 0), value: lineMode)
                    .allowsHitTesting(lineMode)
            }
            Button {
                exitLineEdit()
                Haptics.tap()
                withAnimation { lineMode.toggle() }
                canvasMenu = false
                if !lineMode { erasing = false; comparing = false; sizePreview = false }
            } label: { RoundIcon(systemName: "scribble.variable", active: lineMode) }
                .accessibilityLabel(lineMode ? "退出线稿模式" : "线稿模式")
        }
        .frame(height: 48)
        .padding(.horizontal, 16)
    }

    private var referenceButton: some View {
        PhotosPicker(selection: $selection, matching: .images) {
            ZStack {
                if let guide {
                    Image(decorative: guide.image, scale: 1).resizable().scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    RoundIcon(systemName: "plus")
                }
                if loading {
                    ProgressView().tint(.white).frame(width: 44, height: 44)
                        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .simultaneousGesture(TapGesture().onEnded {
            // 选参考图也算选了这一排的功能：关掉橡皮擦和画布选项。
            exitLineEdit()
            Haptics.tap()
            leaveOthers(keep: nil)
        })
        .accessibilityLabel(guide == nil ? "添加参考图" : "更换参考图")
    }

    private var compareButton: some View {
        RoundIcon(systemName: "square.on.square", active: comparing)
            .opacity(guide == nil ? 0.35 : 1)
            .overlay(HoldTracker(enabled: guide != nil) { pressed in
                if pressed && !comparing {
                    exitLineEdit()
                    Haptics.tap()
                    leaveOthers(keep: nil)
                }
                comparing = pressed
            })
            .accessibilityLabel("按住对比原图")
    }

    private var eraserButton: some View {
        Button {
                exitLineEdit()
                Haptics.tap()
                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                    erasing.toggle()
                    if erasing { canvasMenu = false }
                    if !erasing { sizePreview = false }
                }
            } label: { RoundIcon(systemName: "eraser", active: erasing) }
            .disabled(guide == nil)
            .opacity(guide == nil ? 0.35 : 1)
            .accessibilityLabel(erasing ? "关闭橡皮擦" : "橡皮擦")
    }

    /// 自定义画布：按钮显示当前模式；点按后在按钮上方依次展开 4:3、16:9、1:1、自动。
    private var canvasButton: some View {
        Button {
            exitLineEdit()
            Haptics.tap()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                canvasMenu.toggle()
                if canvasMenu {
                    erasing = false
                    sizePreview = false
                }
            }
        } label: {
            Group {
                if canvasMode == .auto {
                    Image(systemName: "aspectratio").font(.system(size: 21, weight: .medium))
                } else {
                    Text(canvasMode.label).font(.system(size: 14, weight: .semibold))
                }
            }
            .foregroundStyle(canvasMenu || canvasMode != .auto ? GuideOverlay.ivory : Color.white)
            .frame(width: 44, height: 44)
            .shadow(color: .black.opacity(0.45), radius: 2, y: 0.5)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("自定义画布，当前" + canvasMode.label)
    }

    /// 画布选项：在功能行上方单独留出一条，横向排开并以画布按钮为中心，不压到取景框。
    @ViewBuilder private var canvasBand: some View {
        if canvasMenu {
            GeometryReader { g in
                let spacing: CGFloat = 10
                let button: CGFloat = 44
                // 从右往左：线稿键、参考图、对比、橡皮擦、画布。
                let canvasCenter = g.size.width - 16 - button - spacing - 3 * (button + spacing) - button / 2
                canvasOptions
                    .position(x: canvasCenter, y: g.size.height / 2)
            }
            .frame(height: 46)
            .transition(.opacity)
        }
    }

    private var canvasOptions: some View {
        let options: [CanvasMode] = [.r43, .r169, .r11, .auto]
        return HStack(spacing: 10) {
            ForEach(Array(options.enumerated()), id: \.element.id) { i, mode in
                Button { chooseCanvas(mode) } label: {
                    Text(mode.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(canvasMode == mode ? GuideOverlay.ivory : Color.white)
                        .frame(width: 46, height: 40)
                        .contentShape(Rectangle())
                }
                .transition(.scale(scale: 0.3).combined(with: .opacity)
                    .animation(.spring(response: 0.34, dampingFraction: 0.75).delay(Double(i) * 0.04)))
                .accessibilityLabel("画布 " + mode.label)
            }
        }
        .fixedSize()
    }

    /// 功能行互斥：选了别的功能就关掉橡皮擦和画布选项。线稿模式键不参与。
    private func leaveOthers(keep: String?) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if keep != "eraser" { erasing = false; sizePreview = false }
            if keep != "canvas" { canvasMenu = false }
        }
    }

    private func chooseCanvas(_ mode: CanvasMode) {
        Haptics.tap()
        canvasMode = mode
        exitLineEdit()
        if mode == .auto { resetLineTransform() }
        closeCanvasMenu()
    }

    private func closeCanvasMenu() {
        withAnimation(.easeIn(duration: 0.18)) { canvasMenu = false }
    }

    private var shareButton: some View {
        Button {
            exitLineEdit()
            Haptics.tap()
            leaveOthers(keep: nil)
            if link.streaming { stopSharePresented = true } else { link.browse(); sharePresented = true }
        } label: { RoundIcon(systemName: "dot.radiowaves.left.and.right", active: link.streaming && !watching) }
            .disabled(watching)
            .accessibilityLabel(link.streaming ? "停止共享" : "共享取景")
    }

    private var watchButton: some View {
        Button {
            exitLineEdit()
            Haptics.tap()
            leaveOthers(keep: nil)
            link.listen()
            watching = true
        } label: { RoundIcon(systemName: "eye") }
            .disabled(link.active)
            .opacity(link.active ? 0.35 : 1)
            .accessibilityLabel("观看取景")
    }

    // MARK: - 快门行

    private var shutterRow: some View {
        HStack {
            Button { exitLineEdit(); historyPresented = true } label: {
                Group {
                    if let image = history.thumbnail {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Color.white.opacity(0.14).overlay(Image(systemName: "photo").foregroundStyle(.white.opacity(0.7)))
                    }
                }
                .frame(width: 50, height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .frame(maxWidth: .infinity)
            .accessibilityLabel("历史照片")
            Button {
                exitLineEdit()
                camera.capture(angle: angle, aspectRatio: captureRatio)
                flash = true
                withAnimation(.easeOut(duration: 0.3)) { flash = false }
            } label: {
                Circle().fill(.white).padding(5).overlay(Circle().stroke(.white, lineWidth: 3))
                    .frame(width: 70, height: 70)
            }
            .accessibilityLabel("拍照")
            .disabled(!canShoot)
            .opacity(canShoot ? 1 : 0.4)
            Button { exitLineEdit(); flip() } label: { RoundIcon(systemName: "arrow.triangle.2.circlepath", size: 50) }
                .frame(maxWidth: .infinity)
                .disabled(flipping || camera.busy)
                .accessibilityLabel("切换前后镜头")
        }
        .padding(.horizontal, 12)
    }

    // MARK: - 观看端

    private func watchScreen(_ image: CGImage) -> some View {
        VStack(spacing: 18) {
            Image(decorative: image, scale: 1)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay {
                    if link.stalled {
                        Text("画面暂停，等待摄影师…")
                            .font(.callout).padding(10)
                            .background(.black.opacity(0.65), in: Capsule())
                    }
                }
                .overlay(alignment: .topLeading) {
                    if showStats { ShareStatsPanel(stats: link.stats, clock: true) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 10)
                .padding(.top, 6)
            Button {
                link.stop()
                watching = false
            } label: {
                Text("退出共享").font(.headline)
                    .padding(.horizontal, 28).padding(.vertical, 12)
                    .background(Color.white.opacity(0.14), in: Capsule())
            }
            .padding(.bottom, 18)
        }
    }

    // MARK: - 动作

    /// 拍照裁切与取景框一致：线稿模式下固定画布用所选比例，否则跟随参考图比例。
    private var captureRatio: CGFloat? {
        (lineMode ? canvasMode.ratio(landscape: landscapeCanvas) : nil) ?? referenceRatio
    }

    private func setGuide(_ result: ReferenceGuide) {
        guide = result
        resetLineTransform()
        editingLine = false
        erased = []
        stroke = nil
        comparing = false
    }

    private func show(_ text: String) {
        toastTask?.cancel()
        withAnimation { toast = text }
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            withAnimation { toast = nil }
        }
    }

    /// 取景框绕竖轴转半圈：转到 90° 时切换镜头，再从 -90° 转回。
    private func flip() {
        guard !flipping else { return }
        flipping = true
        withAnimation(.easeIn(duration: 0.2)) { flipAngle = 90 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            camera.flip()
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { flipAngle = -90 }
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.24)) { flipAngle = 0 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.26) { flipping = false }
            }
        }
    }

    /// 共享用的变换：位移换成相对画布宽高的比例，观看端画面尺寸不同也能对上。
    private var sharedTransform: LineTransform {
        guard manualCanvas, canvasSize.width > 0, canvasSize.height > 0 else { return .identity }
        var t = lineTransform
        t.offset = CGSize(width: t.offset.width / canvasSize.width, height: t.offset.height / canvasSize.height)
        return t
    }

    @MainActor private func configureStream() {
        guard link.streaming, !watching else { return }
        var placement: CGRect?
        var ratio: CGFloat?
        if let guide = activeGuide, manualCanvas, canvasSize.width > 0 {
            ratio = canvasSize.width / canvasSize.height
            // 传基准矩形（不含变换），缩放和旋转由 SharedFrames 绕该矩形中心施加。
            let r = lineBase(guide, canvas: canvasSize)
            placement = CGRect(x: r.minX / canvasSize.width, y: r.minY / canvasSize.height,
                               width: r.width / canvasSize.width, height: r.height / canvasSize.height)
        }
        link.frames.configure(angle: angle, guide: activeGuide, erased: erased, canvasRatio: ratio, placement: placement,
                              transform: sharedTransform)
    }

    #if DEBUG
    @MainActor private func demoSetup() async {
        guard UIDemo.active else { return }
        if UIDemo.value("uiSeedHistory") != nil, history.items.isEmpty {
            for key in ["uiReference", "uiMockFrame"] {
                if let path = UIDemo.value(key), let data = FileManager.default.contents(atPath: path) { history.add(data) }
            }
        }
        let state = UIDemo.value("uiState") ?? "collapsed"
        if let path = UIDemo.value("uiReference"), let data = FileManager.default.contents(atPath: path),
           ["reference", "compare", "eraser", "share", "flip", "canvas", "r43", "r169", "r11",
             "moved", "slider", "preview", "edit", "turned", "turnerase"].contains(state) {
            if var result = try? await ReferenceGuide.analyze(data) {
                // 模拟器的 Vision 缺少人物分割，线稿为空；截图时可用 -uiGuide 传入在 Mac 上用同一 GuideV3 生成的线稿。
                if let path = UIDemo.value("uiGuide"), let image = UIImage(contentsOfFile: path)?.cgImage {
                    result = ReferenceGuide(image: result.image, outline: CGMutablePath(), learnedGuide: image,
                                            horizon: nil, hasPeople: true, poseCount: 1)
                }
                setGuide(result)
            }
        }
        lineMode = state != "collapsed" && state != "history"
        switch state {
        case "compare": comparing = true
        case "eraser":
            erasing = true
            erased = [EraseStroke(points: (0..<30).map { CGPoint(x: 0.2 + 0.02 * Double($0), y: 0.58 + 0.06 * sin(Double($0) / 4)) },
                                  width: GuideOverlay.eraserWidth)]
        case "share":
            sharePresented = true
            try? await Task.sleep(for: .seconds(1))
            link.peers = [MCPeerID(displayName: "iPhone 17"), MCPeerID(displayName: "设备 4821")]
        case "watch":
            watching = true
            link.image = UIDemo.mockFrame?.cgImage
        case "history": historyPresented = true
        case "flip":
            flipping = true
            flipAngle = 58
        case "canvas": canvasMenu = true
        case "r43": canvasMode = .r43
        case "r169": canvasMode = .r169
        case "r11": canvasMode = .r11
        case "moved":
            canvasMode = .r169
            lineTransform.offset = CGSize(width: 0, height: 170)
        case "slider", "preview":
            erasing = true
            eraserSize = state == "preview" ? 64 : 40
            sizePreview = state == "preview"
            erased = [EraseStroke(points: (0..<30).map { CGPoint(x: 0.2 + 0.02 * Double($0), y: 0.58 + 0.06 * sin(Double($0) / 4)) },
                                  width: GuideOverlay.eraserWidth)]
        case "edit":
            canvasMode = .r169
            editingLine = true
        case "turned":
            canvasMode = .r169
            lineTransform = LineTransform(offset: CGSize(width: 10, height: 60), scale: 0.7, rotation: 30 * .pi / 180)
        case "turnerase":
            canvasMode = .r169
            lineTransform = LineTransform(offset: CGSize(width: 10, height: 60), scale: 0.7, rotation: 30 * .pi / 180)
            erasing = true
            // 演示：屏幕上的水平擦痕换算到线稿坐标，应随线稿一起倾斜。
            do {
                let base = CGRect(x: 0, y: 0, width: 382, height: 679)
                let t = lineTransform
                let pts = (0..<30).map { i -> CGPoint in
                    LinePlacement.normalized(CGPoint(x: 60 + 9 * CGFloat(i), y: 330), base: base, t)
                }
                erased = [EraseStroke(points: pts, width: 26 / (base.width * t.scale))]
            }
        default: break
        }
    }
    #endif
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
    @Published var denied = false
    /// 当前是否为前置镜头。主线程读写；会话队列使用 position。
    @Published var front = false
    private var position: AVCaptureDevice.Position = .back
    /// 拍好的照片先存入应用内历史（左下角缩略图），再写入系统相册。
    var history: PhotoHistory?

    @MainActor func activate() async {
        var status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .video)
            status = AVCaptureDevice.authorizationStatus(for: .video)
        }
        guard !Task.isCancelled else { return }
        guard status == .authorized else {
            denied = true
            return
        }
        denied = false
        queue.async { [self] in
            if session.inputs.isEmpty {
                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
                      let input = try? AVCaptureDeviceInput(device: device),
                      session.canAddInput(input) else {
                    DispatchQueue.main.async { self.message = "相机不可用" }
                    return
                }
                session.beginConfiguration()
                session.sessionPreset = .photo
                session.addInput(input)
                guard session.canAddOutput(output) else {
                    session.removeInput(input)
                    session.commitConfiguration()
                    DispatchQueue.main.async { self.message = "无法启动拍照功能" }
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
        queue.async { [self] in
            guard session.isRunning, let connection = output.connection(with: .video) else {
                finish("相机尚未就绪")
                return
            }
            if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
            // 前置照片与预览一致（镜像），和系统相机的“镜像前置镜头”效果相同。
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = position == .front
            }
            captureRatio = aspectRatio
            capturing = true
            output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation() else {
            finish("拍摄失败，请重试")
            return
        }
        queue.async { [self] in
            do {
                let result = try captureRatio.map { try Self.crop(data, to: $0) } ?? data
                save(result)
            } catch { finish("照片裁切失败，请重试") }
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
        history?.add(data)
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                finish("未存入系统相册，请在设置中允许添加照片")
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
                }
                finish(nil)
            } catch { finish("存入系统相册失败，请检查权限与可用空间") }
        }
    }

    /// 成功时不提示（快门闪白和左下角缩略图更新即反馈），失败时短暂提示。
    private func finish(_ text: String?) {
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
        normalizeStream()
    }

    /// 只在会话队列调用。共享帧统一按传感器方向（0°、不镜像）输出，由 SharedFrames 旋转。
    private func normalizeStream() {
        guard let c = streamOutput?.connection(with: .video) else { return }
        if c.isVideoRotationAngleSupported(0) { c.videoRotationAngle = 0 }
        if c.isVideoMirroringSupported {
            c.automaticallyAdjustsVideoMirroring = false
            c.isVideoMirrored = false
        }
    }

    /// 切换前后镜头。拍照进行中不切换，实际切换成功后再更新 position 与 front，避免失败后镜头状态与镜像反转。
    @MainActor func flip() {
        guard !busy else { return }
        queue.async { [self] in
            guard !capturing, !session.inputs.isEmpty else { return }
            let next: AVCaptureDevice.Position = position == .front ? .back : .front
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: next),
                  let input = try? AVCaptureDeviceInput(device: device) else {
                DispatchQueue.main.async { self.message = "无法切换镜头" }
                return
            }
            session.beginConfiguration()
            let old = session.inputs
            old.forEach { session.removeInput($0) }
            let switched: Bool
            if session.canAddInput(input) {
                session.addInput(input)
                position = next
                switched = true
            } else {
                old.forEach { if session.canAddInput($0) { session.addInput($0) } }
                switched = false
            }
            session.commitConfiguration()
            normalizeStream()
            DispatchQueue.main.async {
                if switched {
                    self.front = next == .front
                } else {
                    self.message = "无法切换镜头"
                }
            }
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
    /// 切换镜头后预览连接会重建，借此触发 updateUIView 重新设置方向。
    let front: Bool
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


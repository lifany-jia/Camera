import SwiftUI
import MultipeerConnectivity
import ImageIO
import QuartzCore

struct ShareControls: View {
    @ObservedObject var link: PreviewLink
    var onWatch: () -> Void = {}

    var body: some View {
        if link.streaming {
            Button("停止共享", role: .destructive) { link.stop() }.foregroundStyle(.red)
        } else if link.active {
            if let code = link.code {
                Button("核对 " + code) { link.confirming = true }
                    .alert("两台手机都显示 " + code + "？", isPresented: $link.confirming) {
                        Button("一致，开始共享") { link.confirm() }
                        Button("取消", role: .cancel) { link.stop() }
                    } message: { Text("共享实时取景和线稿。查看参考原图时仍共享相机画面。") }
            } else if !link.peers.isEmpty {
                Menu("选择模特") {
                    ForEach(link.peers, id: \.self) { peer in
                        Button(peer.displayName) { link.invite(peer) }
                    }
                }
            } else {
                Text(link.connecting ? "连接中" : "搜索中").font(.caption)
            }
            Button("取消") { link.stop() }
        } else {
            HStack(spacing: 8) {
                Button("共享取景") { link.browse() }
                Button("观看取景") {
                    link.listen()
                    onWatch()
                }
            }
        }
    }
}

struct ViewerSheet: View {
    @ObservedObject var link: PreviewLink
    var onStop: () -> Void = {}
    @AppStorage("shareStats") private var showStats = false

    var body: some View {
        VStack(spacing: 14) {
            // 长按标题 1 秒开关调试统计（帧率、大小、毫秒时钟）。
            Text("观看取景").font(.headline)
                .onLongPressGesture(minimumDuration: 1) { showStats.toggle() }
            Text("本机名称：" + link.identity.displayName).font(.caption).foregroundStyle(.secondary)
            if link.failed {
                Spacer()
                Text(link.notice).multilineTextAlignment(.center)
                Button("重新等待连接") { link.listen() }
                    .buttonStyle(.borderedProminent)
                Spacer()
            } else if let inviter = link.inviter {
                Spacer()
                Text(inviter.displayName + " 请求共享取景")
                Button("接受") { link.accept() }
                    .buttonStyle(.borderedProminent)
                Spacer()
            } else if let image = link.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            } else if let code = link.code {
                Spacer()
                Text("请与摄影师核对号码")
                Text(code).font(.system(size: 44, weight: .bold, design: .monospaced))
                Text("两台手机号码一致时，由摄影师点“一致，开始共享”。").font(.footnote)
                    .multilineTextAlignment(.center)
                Spacer()
            } else {
                Spacer()
                Text(link.active ? "等待摄影师邀请…\n请摄影师在“选择模特”中选择“" + link.identity.displayName + "”"
                                 : "正在准备连接…")
                    .multilineTextAlignment(.center)
                if showStats { ShareStatsPanel(stats: link.stats, clock: true) }
                Spacer()
            }
            Button("停止观看") {
                link.stop()
                onStop()
            }
                .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .foregroundStyle(.white)
        .preferredColorScheme(.dark)
    }
}

/// 调试统计浮层，默认隐藏；摄影师长按“构图相机”、模特长按“观看取景”1 秒开关。
struct ShareStatsPanel: View {
    @ObservedObject var stats: ShareStats
    var clock = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if clock {
                // 测量端到端延迟：摄影师把相机对准这块屏幕，画面里的时钟与实时时钟之差即为延迟。
                TimelineView(.animation) { context in
                    Text(ShareStats.clock(context.date))
                        .font(.system(size: 22, weight: .semibold, design: .monospaced))
                }
            }
            ForEach(stats.lines, id: \.self) { Text($0) }
        }
        .font(.system(size: 11, design: .monospaced))
        .padding(6)
        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))
        .foregroundStyle(.green)
        .allowsHitTesting(false)
        .padding(6)
    }
}

/// 只在主队列更新。
final class ShareStats: ObservableObject {
    @Published private(set) var lines: [String] = []
    private var stamps: [CFTimeInterval] = []
    private var rtts: [Double] = []
    private(set) var count = 0

    func reset() {
        stamps = []; rtts = []; count = 0; lines = []
    }

    private func tick() -> Double {
        let now = CACurrentMediaTime()
        count += 1
        stamps.append(now)
        stamps.removeAll { now - $0 > 3 }
        guard stamps.count > 1, let first = stamps.first, now > first else { return 0 }
        return Double(stamps.count - 1) / (now - first)
    }

    private static func ms(_ value: Double) -> String {
        value < 0 || value > 10_000 ? "—" : String(format: "%.0f", value)
    }

    /// 摄影师端：收到确认时记录一次往返。
    func sent(_ frame: SharedFrame, rttMs: Double) {
        let fps = tick()
        rtts.append(rttMs)
        if rtts.count > 30 { rtts.removeFirst(rtts.count - 30) }
        let average = rtts.reduce(0, +) / Double(rtts.count)
        lines = [
            "发送 #\(count) · " + String(format: "%.1f fps", fps),
            "往返 \(Self.ms(rttMs)) ms · 均值 \(Self.ms(average)) ms",
            "曝光→编码 \(Self.ms(frame.pipelineMs)) ms · 编码 \(Self.ms(frame.encodeMs)) ms",
            String(format: "大小 %.0f KB", Double(frame.data.count) / 1024)
        ]
    }

    /// 模特端：每显示一帧记录一次。
    func received(bytes: Int, decodeMs: Double, gapMs: Double) {
        let fps = tick()
        lines = [
            "接收 #\(count) · " + String(format: "%.1f fps", fps),
            "帧间隔 \(Self.ms(gapMs)) ms · 解码 \(Self.ms(decodeMs)) ms",
            String(format: "大小 %.0f KB", Double(bytes) / 1024)
        ]
    }

    static func clock(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
        return String(format: "%02d:%02d:%02d.%03d", c.hour ?? 0, c.minute ?? 0, c.second ?? 0, (c.nanosecond ?? 0) / 1_000_000)
    }
}

// 所有状态都在主队列修改。每次新连接都创建独立的 MCSession。
// 协议：观看端连上后发送 6 位数字号码，并发送 [0xA1, 1] 声明支持新协议。摄影师确认后发送 [序号 + JPEG] 帧；
// 观看端显示后立即回复 [0xA2, 序号]；摄影师收到确认才编码下一帧，最多一帧在途，并限制在 maxFPS 以内。
// 与旧版互通时退回旧格式：裸 JPEG，观看端延迟约 100 ms 回复 [1]。
final class PreviewLink: NSObject, ObservableObject, MCSessionDelegate,
                         MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate {
    static let service = "pose-view"
    let identity = MCPeerID(displayName: "设备 " + String(Int.random(in: 1000...9999)))
    let frames = SharedFrames()
    let stats = ShareStats()
    @Published var image: CGImage?
    @Published var peers: [MCPeerID] = []
    @Published var code: String?
    @Published var active = false
    @Published var streaming = false
    @Published var connecting = false
    @Published var failed = false
    @Published var confirming = false
    /// 观看端超过 1.5 秒没有新画面。
    @Published var stalled = false
    var notice = ""
    @Published var inviter: MCPeerID?
    private var invitation: ((Bool, MCSession?) -> Void)?
    private var session: MCSession?
    private var host: MCNearbyServiceAdvertiser?
    private var search: MCNearbyServiceBrowser?
    private var selected: MCPeerID?
    private var timeout: DispatchWorkItem?
    private var stall: DispatchWorkItem?
    /// 观看端协议：nil 表示还没收到观看端的协议声明（旧版观看端），1 表示支持帧序号和立即回执。
    private(set) var viewerProtocol: Int?
    private var seq: UInt8 = 0
    private var lastSentAt: CFTimeInterval = 0
    private var pace: DispatchWorkItem?
    private var waitingAck = false
    private var inFlight: (frame: SharedFrame, sentAt: CFTimeInterval)?
    private var lastFrameAt: CFTimeInterval?

    private func begin(_ seconds: Double) {
        stop()
        active = true
        let s = MCSession(peer: identity, securityIdentity: nil, encryptionPreference: .required)
        s.delegate = self
        session = s
        watch(seconds)
    }

    private func watch(_ seconds: Double) {
        timeout?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.fail("连接超时，请检查本地网络权限和另一台手机。") }
        timeout = item
        DispatchQueue.main.asyncAfter(deadline: .now()+seconds, execute: item)
    }

    func listen() {
        // 模特通常先打开观看端，等待时间放宽到 2 分钟。
        begin(120)
        let ad = MCNearbyServiceAdvertiser(peer: identity, discoveryInfo: nil, serviceType: Self.service)
        host = ad
        ad.delegate = self
        ad.startAdvertisingPeer()
    }

    func browse() {
        begin(60)
        let browser = MCNearbyServiceBrowser(peer: identity, serviceType: Self.service)
        search = browser
        browser.delegate = self
        browser.startBrowsingForPeers()
    }

    func invite(_ peer: MCPeerID) {
        guard let session, let search, selected == nil, peers.contains(peer) else { return }
        selected = peer
        peers = []
        connecting = true
        search.invitePeer(peer, to: session, withContext: nil, timeout: 15)
        watch(20)
    }

    func confirm() {
        guard let session, search != nil, code != nil, !streaming else { return }
        streaming = true
        watch(8)
        frames.start { [weak self, weak session] frame in
            DispatchQueue.main.async {
                guard let self, let session, self.session === session, self.streaming else { return }
                guard let frame else { self.fail("无法读取相机画面。"); return }
                self.waitingAck = true
                self.inFlight = (frame, CACurrentMediaTime())
                self.lastSentAt = CACurrentMediaTime()
                if self.viewerProtocol == 1 {
                    self.seq &+= 1
                    self.send(Data([self.seq]) + frame.data)
                } else {
                    self.send(frame.data)
                }
            }
        }
    }

    static let hello: UInt8 = 0xA1
    static let ack: UInt8 = 0xA2
    static let protocolVersion: UInt8 = 1
    /// 发送帧率上限，与相机帧率一致。网络慢时一帧在途的背压会自动降低帧率。
    static let maxFPS = 30.0

    /// 收到确认后请求下一帧；距上次发送不足 1/maxFPS 时稍后再请求，期间的相机帧直接丢弃。
    private func scheduleNext() {
        // 从计划开始编码的时刻算间隔；编码本身约几毫秒，留 4 ms 余量。
        let wait = 1/Self.maxFPS - (CACurrentMediaTime() - lastSentAt) - 0.004
        guard wait > 0.002 else { frames.next(); return }
        pace?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.streaming, !self.waitingAck else { return }
            self.frames.next()
        }
        pace = item
        DispatchQueue.main.asyncAfter(deadline: .now()+wait, execute: item)
    }

    private func send(_ bytes: Data) {
        guard let session, let selected else { return }
        do { try session.send(bytes, toPeers: [selected], with: .reliable) }
        catch { fail("无法发送，请重新连接。") }
    }

    func accept() {
        guard let handler = invitation, let session else { return }
        invitation = nil
        inviter = nil
        watch(20)
        handler(true, session)
    }

    /// 进入后台等情况主动断开，并给出原因。未连接时什么也不做。
    func suspend(_ text: String) {
        guard active else { return }
        fail(text)
    }

    func stop() {
        invitation?(false, nil)
        invitation = nil
        inviter = nil
        timeout?.cancel()
        timeout = nil
        stall?.cancel()
        stall = nil
        frames.stop()
        host?.stopAdvertisingPeer()
        search?.stopBrowsingForPeers()
        host = nil
        search = nil
        let old = session
        session = nil
        old?.disconnect()
        selected = nil
        peers = []
        code = nil
        image = nil
        stalled = false
        active = false
        connecting = false
        streaming = false
        confirming = false
        failed = false
        waitingAck = false
        inFlight = nil
        lastFrameAt = nil
        viewerProtocol = nil
        seq = 0
        pace?.cancel()
        pace = nil
        stats.reset()
    }

    private func fail(_ text: String) {
        stop()
        notice = text
        failed = true
    }

    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peer: MCPeerID,
                 withDiscoveryInfo info: [String: String]?) {
        DispatchQueue.main.async {
            guard browser === self.search, self.selected == nil, !self.peers.contains(peer) else { return }
            self.peers.append(peer)
        }
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peer: MCPeerID) {
        DispatchQueue.main.async { if browser === self.search { self.peers.removeAll { $0 == peer } } }
    }

    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        DispatchQueue.main.async { if browser === self.search { self.fail("搜索失败，请允许本地网络访问。") } }
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        DispatchQueue.main.async { if advertiser === self.host { self.fail("发现服务启动失败，请检查本地网络权限。") } }
    }

    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peer: MCPeerID,
                    withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        DispatchQueue.main.async {
            guard advertiser === self.host, self.selected == nil else { invitationHandler(false, nil); return }
            self.selected = peer
            advertiser.stopAdvertisingPeer()
            self.watch(14)
            self.inviter = peer
            self.invitation = invitationHandler
        }
    }

    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            guard session === self.session, peerID == self.selected else { return }
            if state == .notConnected { self.fail("连接已断开。"); return }
            guard state == .connected else { return }
            self.connecting = false
            self.search?.stopBrowsingForPeers()
            self.watch(60)
            if self.host != nil {
                let number = String(Int.random(in: 100000...999999))
                self.code = number
                self.send(Data(number.utf8))
                // 告知摄影师本端支持新协议；旧版摄影师会忽略这条消息。
                self.send(Data([PreviewLink.hello, PreviewLink.protocolVersion]))
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            guard session === self.session, peerID == self.selected else { return }
            if self.search != nil {
                if data.count == 2, data.first == PreviewLink.hello {
                    self.viewerProtocol = Int(data.last!)
                    return
                }
                if self.code == nil, data.count == 6, data.allSatisfy({ (48...57).contains($0) }) {
                    self.code = String(decoding: data, as: UTF8.self)
                } else if self.streaming, self.waitingAck,
                          data == Data([1]) || (data.count == 2 && data.first == PreviewLink.ack) {
                    self.waitingAck = false
                    if let sent = self.inFlight {
                        self.stats.sent(sent.frame, rttMs: (CACurrentMediaTime() - sent.sentAt) * 1000)
                        self.inFlight = nil
                    }
                    self.watch(8)
                    self.scheduleNext()
                }
            } else {
                guard self.code != nil else { return }
                let begin = CACurrentMediaTime()
                guard let frame = ShareGeometry.decode(data) else { return }
                let now = CACurrentMediaTime()
                self.stats.received(bytes: data.count, decodeMs: (now - begin) * 1000,
                                    gapMs: self.lastFrameAt.map { (now - $0) * 1000 } ?? -1)
                self.lastFrameAt = now
                self.image = frame
                self.stalled = false
                self.markStall()
                self.watch(8)
                // 新协议在帧前带 1 字节序号，显示后立即回执；旧版摄影师发的是裸 JPEG（FF D8 开头），
                // 它只认单字节 [1]，保持原来的 100 ms 延迟。
                let start = data.startIndex
                if data.count > 2, data[start] == 0xFF, data[start+1] == 0xD8 {
                    DispatchQueue.main.asyncAfter(deadline: .now()+0.1) {
                        if session === self.session { self.send(Data([1])) }
                    }
                } else {
                    self.send(Data([PreviewLink.ack, data[start]]))
                }
            }
        }
    }

    private func markStall() {
        stall?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.stalled = true }
        stall = item
        DispatchQueue.main.asyncAfter(deadline: .now()+1.5, execute: item)
    }

    func session(_ session: MCSession, didReceive stream: InputStream, withName name: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName name: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName name: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

import Foundation
import MultipeerConnectivity
import CoreMedia
import CoreVideo
import QuartzCore

// macOS 回环测试：同一进程内两个 PreviewLink 走真实 MultipeerConnectivity（本机网络），
// 检查邀请、号码核对、帧传输与背压、停顿提示、断开清屏、重连和后台断开。不涉及相机硬件。
let viewer = PreviewLink()
let shooter = PreviewLink()
var log: [String] = []
var failures = 0
func check(_ ok: Bool, _ text: String) {
    print((ok ? "通过 " : "失败 ") + text)
    if !ok { failures += 1 }
}

var pool: CVPixelBuffer?
CVPixelBufferCreate(nil, 1920, 1080, kCVPixelFormatType_32BGRA,
                    [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &pool)
let buffer = pool!
var feeding = false
var pushed = 0
var delivered = 0
// 30 fps 模拟相机帧
Timer.scheduledTimer(withTimeInterval: 1.0/30, repeats: true) { _ in
    guard feeding else { return }
    pushed += 1
    let stamp = CMClockGetTime(CMClockGetHostTimeClock())
    shooter.frames.queue.async { shooter.frames.push(buffer, stamp: stamp) }
}

enum Step { case connect, streaming, stall, resume, disconnect, background, done }
var step = Step.connect
var round = 1
var mark = CACurrentMediaTime()
var connectStart = CACurrentMediaTime()
var receivedAtStart = 0

func startPair() {
    viewer.listen()
    shooter.browse()
    connectStart = CACurrentMediaTime()
}

@MainActor func tick() {
    let now = CACurrentMediaTime()
    switch step {
    case .connect:
        if let peer = shooter.peers.first(where: { $0 == viewer.identity }), !shooter.connecting { shooter.invite(peer) }
        if viewer.inviter != nil { viewer.accept() }
        if let code = shooter.code, viewer.code == code, !shooter.streaming {
            check(code.count == 6, "第 \(round) 轮：两端号码一致 \(code)，连接用时 \(Int((now-connectStart)*1000)) ms")
            shooter.frames.configure(angle: 90, guide: nil)
            shooter.confirm()
            feeding = true
            step = .streaming
            mark = now
        }
        if now - connectStart > 40 { check(false, "第 \(round) 轮：40 秒内未完成连接"); step = .done }
        if viewer.failed || shooter.failed { check(false, "连接失败：" + viewer.notice + shooter.notice); step = .done }
    case .streaming:
        if now - mark > 4 {
            let received = viewer.stats.count
            let acked = shooter.stats.count
            check(viewer.image != nil, "观看端显示画面 \(viewer.image.map { "\($0.width)x\($0.height)" } ?? "无")")
            check(received > 10, "4 秒收到 \(received) 帧（相机推送 \(pushed) 帧）")
            check(acked >= received - 1 && acked <= received, "背压：确认 \(acked) 帧，接收 \(received) 帧，最多一帧在途")
            print("摄影师统计：" + shooter.stats.lines.joined(separator: " | "))
            print("观看端统计：" + viewer.stats.lines.joined(separator: " | "))
            if round == 2 { step = .background; mark = now; viewer.suspend("已进入后台") ; return }
            feeding = false
            step = .stall
            mark = now
        }
    case .stall:
        if now - mark > 2.2 {
            check(viewer.stalled && viewer.image != nil, "相机停 2 秒：观看端显示“画面暂停”且保留最后一帧")
            check(!viewer.failed && !shooter.failed, "短暂停顿不断开")
            feeding = true
            receivedAtStart = viewer.stats.count
            step = .resume
            mark = now
        }
    case .resume:
        if now - mark > 1.5 {
            check(!viewer.stalled && viewer.stats.count > receivedAtStart, "恢复推帧后暂停提示消失")
            shooter.stop()
            feeding = false
            step = .disconnect
            mark = now
        }
    case .disconnect:
        if viewer.failed {
            check(viewer.image == nil && !viewer.streaming, "摄影师停止后观看端清空画面，用时 \(Int((now-mark)*1000)) ms，提示：" + viewer.notice)
            check(!shooter.failed, "摄影师主动停止不弹失败提示")
            round = 2
            step = .connect
            startPair()
        } else if now - mark > 15 {
            check(false, "15 秒内观看端未检测到断开")
            step = .done
        }
    case .background:
        if shooter.failed {
            check(viewer.image == nil && viewer.failed && !viewer.active, "观看端后台断开：本机清屏并提示“" + viewer.notice + "”")
            check(!shooter.streaming, "摄影师端检测到断开并停止共享，用时 \(Int((now-mark)*1000)) ms，提示：" + shooter.notice)
            step = .done
        } else if now - mark > 15 {
            check(false, "15 秒内摄影师端未检测到观看端断开")
            step = .done
        }
    case .done:
        print(failures == 0 ? "回环测试全部通过" : "回环测试失败 \(failures) 项")
        exit(failures == 0 ? 0 : 1)
    }
}

startPair()
Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in MainActor.assumeIsolated { tick() } }
Timer.scheduledTimer(withTimeInterval: 120, repeats: false) { _ in print("总超时"); exit(2) }
RunLoop.main.run()

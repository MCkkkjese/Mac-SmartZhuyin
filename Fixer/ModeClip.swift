// 用法卡片裡的示範影片：靜音、循環播放。系統開了「減少動態效果」就停在結果畫面
import AVFoundation
import SwiftUI

struct ModeClip: NSViewRepresentable {
    let mode: UsageMode

    func makeNSView(context: Context) -> ClipView { ClipView(name: mode.rawValue) }
    func updateNSView(_ view: ClipView, context: Context) {}

    final class ClipView: NSView {
        private let player = AVQueuePlayer()
        private var looper: AVPlayerLooper?

        init(name: String) {
            super.init(frame: .zero)
            let playerLayer = AVPlayerLayer(player: player)
            playerLayer.videoGravity = .resizeAspect
            layer = playerLayer
            wantsLayer = true
            player.isMuted = true
            player.preventsDisplaySleepDuringVideoPlayback = false
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp4") else { return }
            let item = AVPlayerItem(url: url)
            if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                player.replaceCurrentItem(with: item)
                player.actionAtItemEnd = .pause
                player.seek(to: CMTime(seconds: 5.5, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
            } else {
                looper = AVPlayerLooper(player: player, templateItem: item)
            }
        }

        required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window == nil || looper == nil ? player.pause() : player.play()
        }
    }
}

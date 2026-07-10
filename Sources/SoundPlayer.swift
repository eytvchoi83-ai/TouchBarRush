import AVFoundation
import Foundation

final class SoundPlayer {
    private var bgm: AVAudioPlayer?
    private var record: AVAudioPlayer?
    private var wrong: AVAudioPlayer?

    init() {
        bgm = make("tension", loops: -1, volume: 0.26)
        bgm?.enableRate = true
        record = make("record", loops: 0, volume: 0.75)
        wrong = make("wrong", loops: 0, volume: 0.55)
        Log.info("sounds loaded: bgm \(bgm != nil), record \(record != nil), wrong \(wrong != nil)")
    }

    func setBGM(active: Bool, fever: Bool = false) {
        guard let bgm else { return }
        guard UserDefaults.standard.object(forKey: "bgmEnabled") as? Bool ?? true else {
            bgm.stop()
            return
        }
        bgm.rate = fever ? 1.18 : 1.0
        if active {
            if !bgm.isPlaying {
                bgm.currentTime = 0
                bgm.play()
            }
        } else {
            bgm.stop()
            bgm.currentTime = 0
        }
    }

    func playRecord() {
        guard UserDefaults.standard.object(forKey: "sfxEnabled") as? Bool ?? true else { return }
        record?.currentTime = 0
        record?.play()
    }

    func playWrong() {
        guard UserDefaults.standard.object(forKey: "sfxEnabled") as? Bool ?? true else { return }
        wrong?.currentTime = 0
        wrong?.play()
    }

    private func make(_ name: String, loops: Int, volume: Float) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds"),
              let player = try? AVAudioPlayer(contentsOf: url)
        else { return nil }
        player.numberOfLoops = loops
        player.volume = volume
        player.prepareToPlay()
        return player
    }
}

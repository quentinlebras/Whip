import AVFoundation
import Foundation

class WhipSound {
    private var players: [AVAudioPlayer] = []
    private var lastPlayTime: TimeInterval = 0
    private let cooldown: TimeInterval = 0.5

    init() {
        loadSounds()
    }

    private func loadSounds() {
        let bundle = Bundle.main
        guard let resourcePath = bundle.resourcePath else {
            print("No resource path found")
            return
        }

        let soundsDir = resourcePath + "/sounds"
        let fileManager = FileManager.default

        guard let files = try? fileManager.contentsOfDirectory(atPath: soundsDir) else {
            print("No sounds directory found at \(soundsDir)")
            return
        }

        for file in files.sorted() where file.hasSuffix(".wav") {
            let path = soundsDir + "/" + file
            let url = URL(fileURLWithPath: path)
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.prepareToPlay()
                player.volume = 0.8
                players.append(player)
            } catch {
                print("Failed to load \(file): \(error)")
            }
        }

        print("Loaded \(players.count) whip sounds")
    }

    func playCrack() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastPlayTime > cooldown else { return }
        lastPlayTime = now

        guard !players.isEmpty else { return }

        let index = Int.random(in: 0..<players.count)
        let player = players[index]

        if player.isPlaying {
            player.stop()
        }
        player.currentTime = 0
        player.play()
    }
}

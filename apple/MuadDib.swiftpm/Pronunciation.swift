import SwiftUI
import AVFoundation

let dialogueClip = "STILGAR_DUNE2_157"

@MainActor
final class Pronunciation: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var active: String?
    @Published private(set) var loading = false
    @Published private(set) var failed: String?
    private var player: AVAudioPlayer?
    private var request: Task<Void, Never>?
    private let network = URLSession(configuration: .ephemeral)

    func stop() {
        request?.cancel()
        request = nil
        player?.stop()
        if player != nil {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        player = nil
        active = nil
        failed = nil
        loading = false
    }

    func play(_ id: String, speed: Float) {
        stop()
        guard id == dialogueClip || id.range(of: "^CCE_([1-9]|1[0-9]|20)$", options: .regularExpression) != nil else {
            failed = id
            return
        }
        let folder = id == dialogueClip ? "audio" : "misc/audio"
        let url = URL(string: "https://dedalvs.com/work/dune-part-two/\(folder)/\(id).mp3")!
        active = id
        loading = true
        request = Task {
            do {
                let (data, response) = try await network.data(for: URLRequest(url: url, timeoutInterval: 15))
                try Task.checkCancellation()
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let clip = try AVAudioPlayer(data: data)
                player = clip
                clip.delegate = self
                clip.enableRate = true
                clip.rate = speed
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio)
                try session.setActive(true)
                guard clip.play() else { throw URLError(.cannotDecodeContentData) }
                loading = false
            } catch {
                guard !Task.isCancelled else { return }
                stop()
                failed = id
            }
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ clip: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            guard clip === self.player else { return }
            let id = self.active
            self.stop()
            if !flag { self.failed = id }
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ clip: AVAudioPlayer, error: Error?) {
        audioPlayerDidFinishPlaying(clip, successfully: false)
    }
}

struct Listen: View {
    @ObservedObject var voice: Pronunciation
    let id: String
    var body: some View {
        let current = voice.active == id
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    if current { voice.stop() } else { voice.play(id, speed: 1) }
                } label: {
                    Text(!current ? "Listen" : (voice.loading ? "Cancel" : "Stop"))
                        .frame(maxWidth: .infinity, minHeight: 36)
                }.buttonStyle(.borderedProminent).tint(Color(red: 1, green: 0.81, blue: 0.59)).foregroundColor(.black)
                Button { voice.play(id, speed: 0.75) } label: {
                    Text("Slow 0.75×").frame(maxWidth: .infinity, minHeight: 36)
                }.buttonStyle(.bordered)
            }
            if voice.failed == id {
                Text("Couldn’t load the recording. Check your connection and tap Listen to retry.").font(.callout)
            }
        }.onDisappear { if voice.active == id || voice.failed == id { voice.stop() } }
    }
}

import SwiftUI
import AVFoundation

let dialogueClip = "STILGAR_DUNE2_157"
let myVoice = "my-take"

@MainActor
final class Pronunciation: NSObject, ObservableObject, AVAudioPlayerDelegate, AVAudioRecorderDelegate {
    @Published private(set) var active: String?
    @Published private(set) var loading = false
    @Published private(set) var failed: String?
    @Published private(set) var saved = Set<String>()
    @Published private(set) var syncing = false
    @Published private(set) var status: String?
    @Published private(set) var recording = false
    @Published private(set) var seconds = 0
    @Published private(set) var take: Data?
    @Published private(set) var warning: String?
    private var player: AVAudioPlayer?
    private var request: Task<Void, Never>?
    private var batch: Task<Void, Never>?
    private var timer: Task<Void, Never>?
    private var recorder: AVAudioRecorder?
    private var compare = false
    private let store: AudioStore
    private let ids: [String]
    private let session = AVAudioSession.sharedInstance()
    private let temp = FileManager.default.temporaryDirectory.appendingPathComponent("MuadDib-Take.m4a")

    init(course: Course) {
        ids = course.items.map(\.id) + [dialogueClip]
        store = AudioStore(hashes: course.audio)
        super.init()
        try? FileManager.default.removeItem(at: temp)
        sync(checkOnly: true)
    }

    func sync(remove: Bool = false, checkOnly: Bool = false) {
        guard !syncing else { return }
        syncing = true
        status = nil
        batch = Task {
            defer { syncing = false }
            do {
                if remove { try await store.remove() }
                saved = await store.available()
                if !remove && !checkOnly {
                    for id in ids where !saved.contains(id) {
                        try Task.checkCancellation()
                        _ = try await store.load(id, save: true)
                        saved.insert(id)
                    }
                }
            } catch {
                if Task.isCancelled { status = "Download paused. Tap Download audio to resume." }
                else if remove { status = "Couldn’t remove the pack. Try again." }
                else { status = "Check your connection and free space, then resume. Completed clips stay available." }
            }
        }
    }

    func pauseDownload() { batch?.cancel() }

    func stop() {
        request?.cancel()
        request = nil
        player?.stop()
        if player != nil { try? session.setActive(false, options: .notifyOthersOnDeactivation) }
        player = nil
        active = nil
        failed = nil
        loading = false
        compare = false
    }

    func leave() {
        stop()
        finish(discard: true)
        take = nil
        warning = nil
    }

    func play(_ id: String, speed: Float, compareBoth: Bool = false) {
        guard !recording else { return }
        stop()
        active = id
        loading = true
        compare = compareBoth
        request = Task {
            do {
                let data: Data
                if id == myVoice {
                    guard let take else { throw URLError(.zeroByteResource) }
                    data = take
                } else { data = try await store.load(id) }
                try Task.checkCancellation()
                let clip = try AVAudioPlayer(data: data)
                player = clip
                clip.delegate = self
                clip.enableRate = true
                clip.rate = speed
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
            let id = self.active, next = self.compare
            self.stop()
            if !flag { self.failed = id }
            else if next && self.take != nil {
                self.active = myVoice
                self.request = Task {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    if !Task.isCancelled { self.play(myVoice, speed: 1) }
                }
            }
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ clip: AVAudioPlayer, error: Error?) {
        audioPlayerDidFinishPlaying(clip, successfully: false)
    }

    func record() {
        leave()
        guard session.recordPermission == .granted else {
            session.requestRecordPermission { [weak self] granted in
                Task { @MainActor in
                    self?.warning = granted ? "Microphone ready. Tap Record when you’re ready."
                        : "Allow microphone access in Settings to record. Listening still works."
                }
            }
            return
        }
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let mic = try AVAudioRecorder(url: temp, settings: [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 96000
            ])
            mic.delegate = self
            recorder = mic
            guard mic.record(forDuration: 12) else { throw CocoaError(.fileWriteUnknown) }
            recording = true
            seconds = 0
            timer = Task {
                while !Task.isCancelled && recording {
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    if !Task.isCancelled { seconds = Int(mic.currentTime) }
                }
            }
        } catch {
            finish(discard: true)
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? FileManager.default.removeItem(at: temp)
            warning = "Microphone unavailable. Check permission or close other recording apps."
        }
    }

    func finish(discard: Bool = false) {
        guard let mic = recorder else { return }
        recorder = nil
        timer?.cancel()
        timer = nil
        recording = false
        mic.delegate = nil
        mic.stop()
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        defer { try? FileManager.default.removeItem(at: temp) }
        if !discard {
            if let data = try? Data(contentsOf: temp), let clip = try? AVAudioPlayer(data: data), clip.duration > 0.15 {
                take = data
            } else { warning = "Try recording again for at least one second." }
        }
    }

    nonisolated func audioRecorderDidFinishRecording(_ mic: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            guard mic === self.recorder else { return }
            self.finish(discard: !flag)
            if !flag { self.warning = "Recording stopped. Please try again." }
        }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ mic: AVAudioRecorder, error: Error?) {
        audioRecorderDidFinishRecording(mic, successfully: false)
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
            .disabled(voice.recording)
            if voice.failed == id {
                Text("Couldn’t play the reference. Check your connection or download the pack in Speak.").font(.callout)
            }
        }.onDisappear { if voice.active == id || voice.failed == id { voice.stop() } }
    }
}

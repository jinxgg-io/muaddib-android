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
    private var didHear: (() -> Void)?
    private var vowelMode = false
    private var focusWord = false
    private var analysis: Task<Void, Never>?
    @Published var rated = false
    @Published private(set) var report: SoundReport?
    private let store: AudioStore
    private let ids: [String]
    private let session = AVAudioSession.sharedInstance()
    private let temp = FileManager.default.temporaryDirectory.appendingPathComponent("MuadDib-Take.m4a")

    init(course: Course) {
        ids = course.audio.keys.sorted()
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
        didHear = nil
    }

    func leave() {
        stop()
        finish(discard: true)
        analysis?.cancel()
        analysis = nil
        report = nil
        rated = false
        take = nil
        warning = nil
    }

    func play(_ id: String, speed: Float, compareBoth: Bool = false,
              sample: Practice? = nil, heard: (() -> Void)? = nil) {
        guard !recording else { return }
        stop()
        active = id
        loading = true
        compare = compareBoth
        didHear = heard
        request = Task {
            do {
                let data: Data
                if id == myVoice {
                    guard let take else { throw URLError(.zeroByteResource) }
                    data = take
                } else {
                    let bytes = try await store.load(id)
                    try Task.checkCancellation()
                    if let sample {
                        data = try await Task.detached(priority: .userInitiated) {
                            try AudioSamples.excerpt(bytes, sample)
                        }.value
                    } else { data = bytes }
                }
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
            let id = self.active, next = self.compare, heard = self.didHear
            self.stop()
            guard flag else { self.failed = id; return }
            heard?()
            if next && self.take != nil {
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

    func record(vowel: Bool = false, focus: Bool = false) {
        leave()
        vowelMode = vowel
        focusWord = focus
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
                let checkVowel = vowelMode, checkWord = focusWord
                if let pcm = try? AudioSamples.read(temp, endMs: 13000) {
                    analysis = Task {
                        let result = await Task.detached(priority: .userInitiated) {
                            VoiceLab.analyse(pcm.samples, rate: pcm.rate, listenForVowel: checkVowel, focusWord: checkWord)
                        }.value
                        if !Task.isCancelled { report = result }
                    }
                } else {
                    report = SoundReport(durationMs: 0, levels: [], vowel: nil, warning: "Analysis unavailable. Compare by ear or try another take.")
                }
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
    var sample: Practice?
    var heard: (() -> Void)?
    var body: some View {
        let current = voice.active == id
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    if current { voice.stop() } else { voice.play(id, speed: 1, sample: sample, heard: heard) }
                } label: {
                    Text(!current ? "Listen" : (voice.loading ? "Cancel" : "Stop"))
                        .frame(maxWidth: .infinity, minHeight: 36)
                }.buttonStyle(.borderedProminent).tint(Color(red: 1, green: 0.81, blue: 0.59)).foregroundColor(.black)
                Button { voice.play(id, speed: 0.75, sample: sample, heard: heard) } label: {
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

// Sequential decoding avoids time drift when seeking in a variable bit rate production take.
private struct AudioSamples: Sendable {
    let samples: [Float]
    let rate: Int

    static func read(_ url: URL, endMs: Int) throws -> AudioSamples {
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        let format = file.processingFormat
        let rate = Int(format.sampleRate)
        guard (8000...96000).contains(rate), (1...90000).contains(endMs),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate*endMs/1000))
        else { throw URLError(.cannotDecodeContentData) }
        try file.read(into: buffer)
        let count = Int(buffer.frameLength)
        guard let channels = buffer.floatChannelData, count > 0 else { throw URLError(.zeroByteResource) }
        let mono = Array(UnsafeBufferPointer(start: channels[0], count: count))
        return AudioSamples(samples: mono, rate: rate)
    }

    static func excerpt(_ data: Data, _ p: Practice) throws -> Data {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp3")
        defer { try? FileManager.default.removeItem(at: url) }
        try data.write(to: url)
        let pcm = try read(url, endMs: p.endMs)
        let start = p.startMs*pcm.rate/1000
        guard start >= 0, start < pcm.samples.count else { throw URLError(.cannotDecodeContentData) }
        let count = (pcm.samples.count-start)*2
        var wav = Data()
        wav.reserveCapacity(count+44)
        func append<T: FixedWidthInteger>(_ n: T) {
            var value = n.littleEndian
            withUnsafeBytes(of: &value) { wav.append(contentsOf: $0) }
        }
        wav.append(contentsOf: "RIFF".utf8)
        append(UInt32(count+36))
        wav.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(pcm.rate)); append(UInt32(pcm.rate*2))
        append(UInt16(2)); append(UInt16(16))
        wav.append(contentsOf: "data".utf8)
        append(UInt32(count))
        let values = pcm.samples[start...].map { Int16(clamping: Int($0*32768)).littleEndian }
        values.withUnsafeBufferPointer { ptr in
            wav.append(contentsOf: UnsafeRawBufferPointer(ptr))
        }
        return wav
    }
}

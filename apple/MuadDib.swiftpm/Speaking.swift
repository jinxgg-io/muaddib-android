import SwiftUI

struct Speaking: View {
    let course: Course
    @ObservedObject var voice: Pronunciation
    @Binding var index: Int
    @Binding var study: Study
    let words: [Term]
    let terms: [String:Term]
    @State private var mode: String
    @State private var word: Int
    @State private var sound = "a"
    @State private var search = ""
    @State private var hide = false
    @State private var show = false
    @State private var confirm = false
    @State private var clearVotes = false

    init(course: Course, voice: Pronunciation, index: Binding<Int>, initialWord: String?, study: Binding<Study>) {
        self.course = course
        self.voice = voice
        _index = index
        _study = study
        let deck = course.words
        words = deck
        terms = Dictionary(uniqueKeysWithValues: course.dictionary.map { ($0.id,$0) })
        _word = State(initialValue: deck.firstIndex { $0.id == initialWord } ?? 0)
        _mode = State(initialValue: initialWord == nil ? "Phrases" : "Words")
    }

    private var entry: Entry { course.spoken[index] }
    private var target: Term {
        switch mode {
        case "Words": return words[word]
        case "Vowels": return terms[soundExamples[sound]!]!
        default: return terms[entry.id]!
        }
    }

    var body: some View {
        Text("SPEAK").font(.custom("SandsDisplay-Regular", size: 24, relativeTo: .title2)).tracking(1)
        Picker("Practice",selection: $mode) {
            ForEach(["Phrases","Words","Quiz","Vowels"],id: \.self) { Text($0) }
        }.pickerStyle(.segmented)
        if mode == "Quiz" {
            EarTraining(course: course,voice: voice,study: $study)
        } else {
            selector
            if let clip = target.clip, let sample = course.practice[target.id] {
                practiceCard(target,clip,sample)
            }
            if mode != "Vowels" { navigation }
        }
        if let votes = study.cueVotes, !votes.counts.isEmpty {
            VStack(alignment: .leading,spacing: 10) {
                Text("Your cue feedback · this device").foregroundColor(sand)
                ForEach(CueVotes.kinds,id: \.self) { kind in
                    Text(kind)
                    Text(votes.summary(kind)).foregroundColor(.secondary)
                }
                Button("Clear cue feedback") { clearVotes = true }
            }.card().alert("Clear your cue feedback?",isPresented: $clearVotes) {
                Button("Clear",role: .destructive) { study.cueVotes = nil }
                Button("Cancel",role: .cancel) {}
            } message: { Text("Your learning progress stays saved.") }
        }
        offline
            .onChange(of: mode) { _ in voice.leave(); show = false; search = "" }
            .onChange(of: target.id) { _ in voice.leave(); show = false }
    }

    @ViewBuilder private var selector: some View {
        switch mode {
        case "Words":
            HStack {
                TextField("Find a word or meaning",text: $search)
                    .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                if !search.isEmpty { Button("Clear") { search = "" } }
            }
            Menu("Vowel focus · experimental") {
                ForEach(course.vowelFocus) { anchor in
                    if let term = terms[anchor.id] {
                        Button("\(term.text)  ·  \(anchor.vowel)") {
                            word = words.firstIndex { $0.id == anchor.id } ?? word
                            search = ""
                            hide = false
                        }
                    }
                }
            }.accessibilityIdentifier("vowelFocusMenu").frame(minHeight: 44)
            Menu("Consonant timing · experimental") {
                ForEach(course.timingFocus) { anchor in
                    if let term = terms[anchor.id] {
                        Button(term.text) {
                            word = words.firstIndex { $0.id == anchor.id } ?? word
                            search = ""
                            hide = false
                        }
                    }
                }
            }.accessibilityIdentifier("timingFocusMenu").frame(minHeight: 44)
            if !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let hits = Array(words.lookup(search,"Film").prefix(5))
                if hits.isEmpty { Text("No isolated word found. Try the full Dictionary.").foregroundColor(.secondary) }
                ForEach(hits) { item in
                    Button(item.text + " · " + item.meaning) {
                        word = words.firstIndex { $0.id == item.id } ?? word
                        search = ""
                        hide = false
                    }.frame(minHeight: 40)
                }
            }
        case "Vowels":
            Text("ISOLATED VOWELS · EXPERIMENTAL").font(.caption.bold()).foregroundColor(sand)
            Picker("Vowel",selection: $sound) {
                ForEach(["a","e","i","o","u"],id: \.self) { Text($0) }
            }.pickerStyle(.segmented)
            Text(soundTips[sound] ?? "")
            Text("Listen to the example, then record only “\(sound)” for one second. The five-vowel estimate can vary by voice and microphone.").foregroundColor(.secondary)
        default:
            let lessons = course.lessons.filter { $0.track == nil || $0.track == "Dialogue" }
            let lesson = lessons.first { l in l.steps.contains { $0.id == entry.id } }
            Menu {
                ForEach(lessons.indices,id: \.self) { i in
                    let l = lessons[i]
                    Button(l.title) {
                        if let first = course.spoken.firstIndex(where: { $0.id == l.steps.first?.id }) { index = first }
                    }
                }
            } label: {
                HStack { Text(lesson?.title ?? "Choose a lesson"); Spacer(); Image(systemName: "chevron.down") }
                    .frame(minHeight: 40)
            }.buttonStyle(.bordered)
        }
    }

    private var counter: String {
        if mode == "Words" { return "WORD \(word+1) / \(words.count)" }
        if mode == "Vowels" { return "EXAMPLE FOR " + sound.uppercased() }
        return "PHRASE \(index+1) / \(course.spoken.count)"
    }

    private func practiceCard(_ term: Term, _ clip: String, _ sample: Practice) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(counter + "  ·  " + (voice.saved.contains(clip) ? "OFFLINE" : "ONLINE"))
                .font(.caption.bold()).tracking(1.3).foregroundColor(sand)
            if mode == "Phrases" { Text(entry.cue).font(.title3).foregroundColor(.secondary) }
            if mode == "Vowels" || !hide || show {
                Text(term.text.trimmingCharacters(in: CharacterSet(charactersIn: ".!?"))).heading()
                Text(term.meaning).font(.title2).foregroundColor(sand)
                Text(term.stress ?? "")
            } else {
                if mode == "Words" { Text(term.meaning) }
                Button(mode == "Words" ? "Reveal word" : "Reveal phrase") { show = true }.frame(minHeight: 44)
            }
            Listen(voice: voice, id: clip, sample: sample)
            Divider()
            let focus = course.vowelFocus.first { $0.id == term.id && mode != "Vowels" }
            if let focus, !hide || show {
                Text("VOWEL FOCUS · EXPERIMENTAL").font(.caption.bold()).foregroundColor(sand)
                Text("Say the whole word once. Listen for “\(focus.vowel)”. Leave a short silence at each end.")
                    .foregroundColor(.secondary)
            }
            let timing = course.timingFocus.first { $0.id == term.id && mode != "Vowels" }
            if timing != nil, !hide || show {
                Text("Consonant timing · experimental").foregroundColor(sand)
                Text("Listen for the dip around the doubled letters. This measures a quiet interval only.")
            }
            PracticeRecorder(voice: voice,study: $study,id: clip,sample: sample,
                             sound: mode == "Vowels" ? sound : nil,focus: focus,timing: timing)
            if let warning = voice.warning { Text(warning).foregroundColor(sand) }
            if voice.failed == myVoice { Text("Couldn’t play your take. Please record again.").foregroundColor(sand) }
            Text("One private take, up to 12 seconds. Leaving this exercise or the app clears it.")
                .font(.footnote).foregroundColor(.secondary)
        }.card()
    }

    private var navigation: some View {
        let isWord = mode == "Words"
        let current = isWord ? word : index
        let count = isWord ? words.count : course.spoken.count
        return HStack {
            Button("Previous") {
                if isWord { word -= 1 } else { index -= 1 }
                search = ""
            }.disabled(current == 0)
            Spacer()
            Button(hide ? "Show text" : "From memory") { hide.toggle(); show = false }
            Spacer()
            Button(current == count-1 ? "Start over" : (isWord ? "Next word" : "Next phrase")) {
                if isWord { word = (word+1) % count } else { index = (index+1) % count }
                search = ""
            }
        }.frame(minHeight: 44)
    }

    private var offline: some View {
        let n = voice.saved.count, count = course.audio.count
        return VStack(alignment: .leading, spacing: 12) {
            Text("OFFLINE AUDIO").font(.caption.bold()).tracking(1.3).foregroundColor(sand)
            Text(n == count ? "Ready offline · \(n) recordings" : "\(n) of \(count) recordings saved")
            ProgressView(value: Double(n), total: Double(count))
            if n < count {
                Text("Save missing clips from dedalvs.com for lessons, dictionary examples and Explore. About \(course.audioBytes / 1000000) MB in total.")
                    .foregroundColor(.secondary)
            }
            if let status = voice.status { Text(status).foregroundColor(sand) }
            if voice.syncing {
                Button("Pause download") { voice.pauseDownload() }.frame(minHeight: 44)
            } else {
                if n < count { Action("Download audio") { voice.sync() } }
                if n > 0 { Button("Remove downloads") { confirm = true }.frame(minHeight: 44) }
            }
        }.card()
        .alert("Remove offline audio?", isPresented: $confirm) {
            Button("Remove", role: .destructive) { voice.sync(remove: true) }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Your lesson progress stays on this device.") }
    }
}

private struct EarTraining: View {
    let course: Course
    @ObservedObject var voice: Pronunciation
    @Binding var study: Study
    @State private var round: ListeningRound?
    @State private var played = false
    @State private var retry = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let active = round, let q = active.current {
                Text("LISTEN   \(active.position+1) / \(active.questions.count)").font(.caption.bold()).foregroundColor(sand)
                Text("What did you hear?").font(.title2)
                Listen(voice: voice,id: q.id,sample: course.practice[q.id],heard: { played = true })
                if let answer = active.choice {
                    Text(answer == q.meaning ? "Correct" : "You chose · " + answer).foregroundColor(sand)
                    Text(q.text).heading()
                    Text(q.meaning)
                    Text(q.stress ?? "").foregroundColor(.secondary)
                    Action(active.position+1 == active.questions.count ? "See results" : "Next question") {
                        voice.stop()
                        played = false
                        round?.next()
                    }
                } else if played {
                    ForEach(active.options[active.position],id: \.self) { value in
                        Button {
                            if round?.answer(value) == true && !retry {
                                study.heard = (study.heard ?? 0)+1
                                study.understood = (study.understood ?? 0) + (value == q.meaning ? 1 : 0)
                            }
                        } label: {
                            Text(value).frame(maxWidth: .infinity,minHeight: 42)
                        }.buttonStyle(.bordered)
                    }
                } else { Text("Play the clip through to reveal three meanings.").foregroundColor(.secondary) }
                Button("End round") { voice.stop(); round = nil }.frame(minHeight: 44)
            } else {
                summary
            }
        }.card()
    }

    @ViewBuilder private var summary: some View {
        Text("LISTENING COMPREHENSION").font(.caption.bold()).foregroundColor(sand)
        if let active = round {
            Text("\(active.questions.count-active.missed.count) / \(active.questions.count) correct").heading()
            if !active.missed.isEmpty {
                ForEach(active.missed) { Text($0.text + " · " + $0.meaning) }
                Button("Retry missed") {
                    retry = true
                    played = false
                    round = ListeningRound(course,saved: voice.saved,retry: active.missed)
                }.frame(minHeight: 44)
            }
        }
        Text("Listen before choosing a meaning. Replay at either speed. No microphone needed.")
        let count = course.spoken.filter { voice.saved.contains($0.id) }.count
        Text(count == 0 ? "Online · Save the audio pack to play offline."
             : "\(count) phrases available offline. This round uses saved clips only.").foregroundColor(.secondary)
        if let heard = study.heard, heard > 0 {
            Text("First attempts · \(study.understood ?? 0) of \(heard) correct")
        }
        Action(round == nil ? "Start listening" : "New round") {
            retry = false
            played = false
            round = ListeningRound(course,saved: voice.saved)
        }
    }
}

struct PracticeRecorder: View {
    @ObservedObject var voice: Pronunciation
    @Binding var study: Study
    let id: String
    let sample: Practice
    let sound: String?
    let focus: VowelFocus?
    let timing: TimingFocus?
    var body: some View {
        if voice.recording {
            Text("Recording   \(voice.seconds) / 12 s").foregroundColor(sand)
            ProgressView(value: Double(voice.seconds), total: 12)
            Action("Stop recording") { voice.finish() }
        } else {
            Action(voice.take == nil ? "Record" : "Record again") { voice.record(vowel: sound != nil, focus: focus != nil) }
            if voice.take != nil {
                if let result = voice.report {
                    if result.durationMs > 0 {
                        if sound == nil { signal("Example",sample.durationMs,sample.levels,sand) }
                        signal("Your take",result.durationMs,result.levels,.mint)
                    }
                    let vowelCue = focus.flatMap { result.vowelAdvice($0) }
                    Text(vowelCue ?? result.advice(sample.durationMs,sound: sound)).foregroundColor(sand)
                    if sound == nil && result.warning == nil {
                        if let timing, let cue = result.gapAdvice(timing) { Text(cue) }
                        if focus == nil, timing == nil, let rhythm = result.rhythm(sample) { Text(rhythm) }
                        Text("Experimental · These cues can vary by voice and microphone. They never affect mastery.")
                            .foregroundColor(.secondary).font(.footnote)
                    }
                } else { Text("Checking your take…").foregroundColor(.secondary) }
                Button { voice.play(id, speed: 1, compareBoth: true, sample: sample) } label: {
                    Text("Compare both").frame(maxWidth: .infinity, minHeight: 38)
                }.buttonStyle(.bordered)
                HStack {
                    Button(voice.active == myVoice ? "Stop playback" : "Play mine") {
                        if voice.active == myVoice { voice.stop() } else { voice.play(myVoice, speed: 1) }
                    }
                    Spacer()
                    Button("Delete take") { voice.leave() }
                }.frame(minHeight: 44)
                if let result = voice.report, result.warning == nil, !voice.rated {
                    Menu("Rate this cue") {
                        ForEach(CueVotes.options,id: \.self) { label in
                            Button(label) {
                                guard voice.take != nil, !voice.rated else { return }
                                let kind = (sound != nil || focus != nil) ? "Vowel" : timing != nil ? "Interval" : "Pacing"
                                var votes = study.cueVotes ?? CueVotes()
                                votes.vote(kind,label)
                                study.cueVotes = votes
                                voice.rated = true
                            }
                        }
                    }.frame(minHeight: 44)
                    Text("Optional · Only counts stay on this device.").font(.footnote)
                }
            }
        }
    }

    @ViewBuilder private func signal(_ label: String, _ ms: Int, _ levels: [Int], _ color: Color) -> some View {
        Text("\(label) · \(ms) ms").foregroundColor(color)
        HStack(spacing: 4) {
            ForEach(levels.indices,id: \.self) { i in
                Capsule().fill(color).frame(maxWidth: .infinity)
                    .frame(height: 38 * CGFloat(max(6,levels[i])) / 100)
            }
        }.frame(height: 38).accessibilityHidden(true)
    }

}

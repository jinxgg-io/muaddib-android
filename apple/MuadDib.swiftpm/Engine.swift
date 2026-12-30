import Foundation

struct Entry: Codable, Identifiable {
    let id, text, meaning, stress, cue, usage: String
    let revision: Int
    let reviewed: Bool
    let page: Int?
    let document: String?
    var isGrammar: Bool { id.hasPrefix("G_") }
    func source(_ course: Course) -> String {
        guard let page else { return course.source }
        if let document { return "https://dedalvs.com/work/\(document)#page=\(page)" }
        let part = id.contains("_DUNE2_") ? "dune-part-two/master_dune2_dialogue" : "dune/master_dune_dialogue"
        return "https://dedalvs.com/work/\(part).pdf#page=\(page)"
    }
    func credits(_ course: Course) -> String {
        guard let page else { return course.credits }
        if isGrammar { return "Chakobsa Reference Grammar · David J. Peterson · PDF p. \(page)" }
        if let document {
            let name = document.hasPrefix("dune/") ? "Fremen battle cries · David J. Peterson" : "Dune Part Two · Background dialogue"
            return "\(name) · PDF p. \(page)"
        }
        let book = id.contains("_DUNE2_") ? "Dune Part Two · David J. Peterson & Jessie Sams" : "Dune · David J. Peterson"
        return "\(book) · p. \(page)"
    }
}

struct Step: Codable, Equatable {
    let id, kind: String
    var options: [String]?
    var slot: Int?
    var prompt: String?
    var isTyped: Bool { typedKinds.contains(kind) }
    var isBank: Bool { kind == "order" || kind == "build" }
    func words(_ e: Entry) -> [String] { e.text.lowercased().split(separator: " ").map(String.init) }
    func gap(_ e: Entry) -> String {
        words(e).enumerated().map { $0.offset == slot ? "____" : $0.element }.joined(separator: " ")
    }
    func instruction(_ e: Entry) -> String? {
        switch kind {
        case "gap": return "Complete the line"
        case "build": return "Use \(words(e).count) words · one spare"
        case "translate": return "Translate into Chakobsa"
        case "transform": return "Change the form"
        case "inflect": return "Write the form"
        default: return nil
        }
    }
    func question(_ e: Entry) -> String {
        switch kind {
        case "read": return "What does this mean?"
        case "stress": return "Which syllables carry the stress?"
        case "transform", "inflect": return prompt ?? e.cue
        case "translate", "gap", "build": return e.meaning
        default: return e.cue
        }
    }
    func matches(_ e: Entry, _ value: String) -> Bool {
        switch kind {
        case "type": return normalized(value) == normalized(e.text)
        case "translate", "inflect": return sentenceKey(value) == sentenceKey(e.text)
        default: return value == answer(e)
        }
    }
    func answer(_ e: Entry) -> String {
        switch kind {
        case "gap": return words(e)[slot!]
        case "build": return words(e).joined(separator: " ")
        case "stress": return e.stress
        case "read": return e.meaning
        default: return e.text
        }
    }
    func key(_ e: Entry) -> String { "\(id)/\(e.revision)/\(kind)" }
}

let typedKinds = ["type","translate","inflect"]
private func sentenceKey(_ text: String) -> String {
    let value = text.precomposedStringWithCanonicalMapping.lowercased()
        .trimmingCharacters(in: .whitespacesAndNewlines)
    return value.replacingOccurrences(of: "[.!?]+$", with: "", options: .regularExpression)
        .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
}

let tracks = ["Foundations","Dialogue","Grammar","Build"]
struct Lesson: Codable {
    let track: String?
    let table: [String]?
    let title, goal: String
    let steps: [Step]
}

struct ScreenCredit: Codable {
    let cut, timecode, speaker: String
}

struct Term: Codable, Identifiable {
    let id, text, meaning, category, location, url, note: String
    let stress, clip: String?
    var family: String?
    var aliases: [String]?
    var screen: ScreenCredit?
    var evidence: String? {
        guard category == "Film" else { return nil }
        if let screen { return "On screen · \(screen.cut) · \(screen.timecode) · \(screen.speaker)" }
        if id.hasPrefix("CCE_") { return "Creator phrase guide" }
        return clip == nil ? "Written source · screen use unchecked" : "Production recording · screen use unchecked"
    }
    var isLesson: Bool { !id.hasPrefix("ref_") }
    var isBook: Bool { category == "Literary" || category == "Fremen" || category == "Novel" }
    var isDialogue: Bool { url.contains("/walla/") || url.contains("/battlecries.pdf") }
    var label: String {
        if category == "Grammar" { return "Grammar · written" }
        if id.hasPrefix("ref_written_") { return clip == nil ? "Film · written" : "Film · phrase" }
        if isDialogue && !isLesson { return "Film · dialogue" }
        if isLesson { return "Film · lesson" }
        if category == "Film" { return "Film · word" }
        if category == "Novel" { return "Novel vocabulary" }
        return category == "Literary" ? "Literary Chakobsa" : "Fremen terminology"
    }
}

let collections = ["All","Film","Books","Lessons","Dialogue","Grammar","Literary","Fremen"]

// Keep forgiving dictionary search separate from scored spelling.
private func lookupKey(_ text: String) -> String {
    text.folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        .lowercased().filter { $0.isLetter || $0.isNumber }
}

extension Array where Element == Term {
    var families: [String] {
        var seen = Set<String>()
        return compactMap(\.family).filter { seen.insert($0).inserted }
    }
    func lookup(_ query: String, _ collection: String, saved: Set<String>? = nil, book: Book? = nil, family: String? = nil) -> [Term] {
        let q = lookupKey(query)
        var hits: [(rank: Int, form: String, term: Term)] = []
        for term in self {
            guard collection == "All" || term.category == collection ||
                    (collection == "Lessons" && term.isLesson) ||
                    (collection == "Dialogue" && term.isDialogue) ||
                    (collection == "Books" && term.isBook && (book?.includes(term) ?? true)) else { continue }
            if let saved, !saved.contains(term.id) { continue }
            if collection == "Grammar", let family, term.family != family { continue }
            let form = lookupKey(term.text), meaning = lookupKey(term.meaning)
            let rank: Int
            if q.isEmpty && collection == "Books" {
                rank = term.category == "Literary" ? 0 : (term.category == "Fremen" ? 1 : 2)
            } else if q.isEmpty || form == q { rank = 0 }
            else if term.aliases?.contains(where: { lookupKey($0) == q }) == true { rank = 1 }
            else if term.family.map(lookupKey) == q { rank = 1 }
            else if meaning == q { rank = 1 }
            else if form.hasPrefix(q) { rank = 2 }
            else if meaning.hasPrefix(q) { rank = 3 }
            else if form.contains(q) || meaning.contains(q) { rank = 4 }
            else if term.category == "Literary" && q == "chakobsa" { rank = 5 }
            else { continue }
            hits.append((rank, form, term))
        }
        hits.sort { a, b in a.rank == b.rank ? a.form < b.form : a.rank < b.rank }
        return hits.map { $0.term }
    }
}

struct Passage: Codable {
    let page, mentions: Int
    let note: String
}

struct Book: Codable {
    let number: Int
    let title, url, focus, isbn: String
    let passages: [Passage]
    let scenes: [String:String]

    var mentions: Int { passages.reduce(0) { $0 + $1.mentions } }
    func includes(_ term: Term) -> Bool { scenes[term.id] != nil }
}

struct Course: Codable {
    let books: [Book]
    let version: Int
    let credits, source, category: String
    let lessons: [Lesson]
    let items: [Entry]
    let audio: [String:String]
    let audioBytes: Int
    let spellings: [String:[String]]
    let reference: [Term]
    let practice: [String:Practice]
    let listening: [[String]]
    let expeditions: [TutorScene]
    let tutor: [TutorScene]
    let timingFocus: [TimingFocus]
    let vowelFocus: [VowelFocus]
    let conversations: [Conversation]
    let expanded: [ExpandedSource]
    var words: [Term] {
        dictionary.filter { practice[$0.id] != nil && !$0.text.contains(" ") }
            .sorted { $0.text.lowercased() < $1.text.lowercased() }
    }
    var spoken: [Entry] { items.filter { !$0.isGrammar } }
    var dictionary: [Term] {
        spoken.map { e in
            Term(id: e.id, text: e.text, meaning: e.meaning, category: "Film",
                 location: e.credits(self) + " · " + e.id, url: e.source(self),
                 note: e.usage, stress: e.stress, clip: e.id, aliases: spellings[e.id])
        } + reference
    }
    func entry(_ id: String) -> Entry { items.first { $0.id == id }! }
    static func load(_ data: Data) throws -> Course {
        let c = try JSONDecoder().decode(Self.self, from: data)
        guard c.version == 1, c.category == "Creator documented",
              c.expanded.map(\.number) == Array(7...27),
              c.tutor.count >= 8, Set(c.tutor.map(\.id)).count == c.tutor.count,
              c.expeditions.count >= 6,
              Set((c.tutor + c.expeditions).map(\.id)).count == c.tutor.count + c.expeditions.count,
              c.expeditions.allSatisfy({ $0.role != nil && $0.goalCount >= 2 && $0.nodes.allSatisfy { $0.stage != nil } }),
              (c.tutor + c.expeditions).allSatisfy({ $0.valid(Set(c.spoken.map(\.id))) }),
              c.timingFocus.count >= 5, Set(c.timingFocus.map(\.id)).isSubset(of: c.words.map(\.id)),
              c.timingFocus.allSatisfy({ (50...500).contains($0.gapMs) }),
              c.conversations.count >= 10,
              c.conversations.allSatisfy({ $0.isValid(in: Set(c.spoken.map(\.id))) }),
              c.books.map(\.number) == Array(1...6),
              c.books.allSatisfy({ !$0.scenes.isEmpty && $0.url.hasPrefix("https://www.penguinrandomhouse.com/books/") }),
              Set(c.listening.joined()) == Set(c.spoken.map(\.id)),
              Set(c.spoken.map(\.id)).isSubset(of: c.practice.keys),
              Set(soundExamples.values).isSubset(of: c.practice.keys),
              Set(c.vowelFocus.map(\.vowel)) == Set(soundExamples.keys),
              Set(c.vowelFocus.map(\.id)).isSubset(of: Set(c.words.map(\.id))),
              c.practice.values.allSatisfy({ p in
                  p.durationMs > 0 && p.startMs >= 0 && p.endMs <= 90000 &&
                  p.endMs - p.startMs >= p.durationMs && !p.levels.isEmpty
              }),
              c.lessons.count >= 10, c.items.allSatisfy({ $0.reviewed }),
              Set(c.dictionary.map(\.id)).count == c.spoken.count + c.reference.count,
              c.reference.allSatisfy({ t in
                  !t.isLesson && !t.location.isEmpty && t.url.hasPrefix("https://") &&
                  (t.category == "Film" || (["Grammar","Literary","Fremen","Novel"].contains(t.category) && t.clip == nil))
              }),
              Set(c.audio.keys) == Set(c.spoken.map(\.id) + ["STILGAR_DUNE2_157"] + c.reference.compactMap(\.clip)),
              c.lessons.flatMap({ $0.steps }).filter({ $0.kind == "show" }).map(\.id) == c.items.map(\.id),
              c.lessons.flatMap({ $0.steps }).allSatisfy({ s in
                  guard let e = c.items.first(where: { $0.id == s.id }) else { return false }
                  if s.kind == "gap" { return s.slot.map { s.words(e).indices.contains($0) } ?? false }
                  return true
              }) else { throw CocoaError(.fileReadCorruptFile) }
        return c
    }
}

func normalized(_ text: String) -> String {
    var result = text.precomposedStringWithCanonicalMapping.lowercased().filter { !$0.isWhitespace }
    while let last = result.last, ".!?".contains(last) { result.removeLast() }
    return result
}

// Store calendar days rather than elapsed 24-hour periods.
func dayNumber(_ date: Date = Date()) -> Int {
    let cal = Calendar(identifier: .gregorian)
    let parts = cal.dateComponents([.year, .month, .day], from: date)
    var utc = cal
    utc.timeZone = TimeZone(secondsFromGMT: 0)!
    return Int(utc.date(from: parts)!.timeIntervalSince1970 / 86400)
}

struct Skill: Codable, Equatable {
    let stage, due: Int
}

struct Session: Codable, Equatable {
    let lesson: Int
    var steps: [Step]
    var index = 0
    var draft = ""
    var hinted = false
    var correct: Bool?
    var first = [String: Bool]()
    var step: Step? { steps.indices.contains(index) ? steps[index] : nil }
}

struct Study: Codable, Equatable {
    var progress = [String: Skill]()
    var completed = Set<Int>()
    // Optional counters let v0.5.0 snapshots decode without a migration.
    var coach: Coach?
    var cueVotes: CueVotes?
    var coaching: Coach {
        get { coach ?? Coach() }
        set { coach = newValue }
    }
    var journey: Journey?
    var heard: Int?
    var understood: Int?
    var saved = Set<String>()
    var session = Session(lesson: 0, steps: [])
    var nextDue: Int? { progress.values.map { $0.due }.min() }

    func due(_ c: Course, _ today: Int) -> [Step] {
        let questions = c.lessons.flatMap { $0.steps }.filter { s in
            (progress[s.key(c.entry(s.id))]?.due ?? Int.max) <= today
        }
        return questions.filter { $0.isTyped } + questions.filter { !$0.isTyped }
    }

    mutating func start(_ c: Course, _ lesson: Int, _ today: Int = dayNumber()) {
        var steps = lesson < 0 ? due(c, today) : c.lessons[lesson].steps
        guard !steps.isEmpty else { return }
        for i in steps.indices {
            guard let options = steps[i].options else { continue }
            var shuffled = options.shuffled()
            let e = c.entry(steps[i].id)
            if steps[i].isBank, shuffled.prefix(steps[i].words(e).count).joined(separator: " ") == steps[i].answer(e),
               let first = options.first {
                shuffled = Array(options.dropFirst()) + [first]
            }
            steps[i].options = shuffled
        }
        session = Session(lesson: lesson, steps: steps)
    }

    mutating func submit(_ c: Course, _ answer: String, _ today: Int = dayNumber()) {
        guard let s = session.step, s.kind != "show", session.correct == nil else { return }
        let e = c.entry(s.id)
        let key = s.key(e)
        let ok = s.matches(e, answer)
        session.correct = ok
        session.draft = answer
        guard session.first[key] == nil else { return }
        let independent = ok && !session.hinted
        session.first[key] = independent
        if !independent {
            let at = min(session.index + 2, session.steps.count)
            session.steps.insert(s, at: at)
        }
        if let prior = progress[key], prior.due > today { return }
        let stage = independent ? min((progress[key]?.stage ?? 0) + 1, 5) : 0
        progress[key] = Skill(stage: stage, due: today + [1,1,3,7,14,30][stage])
    }

    mutating func advance() {
        guard let current = session.step, current.kind == "show" || session.correct != nil else { return }
        session.index += 1
        session.correct = nil
        session.hinted = false
        session.draft = ""
        if session.step == nil && session.lesson >= 0 { completed.insert(session.lesson) }
    }
}

// MARK: - Offline speaking and listening
struct Practice: Codable {
    let startMs, endMs, durationMs: Int
    let levels: [Int]
}

let soundExamples = ["a":"ref_film_thaa", "e":"ref_film_e", "i":"CCE_14", "o":"ref_film_noqcho", "u":"ref_film_hu"]
let soundTips = [
    "a":"Open your jaw and keep your tongue forward. Hold aa longer than a.",
    "e":"Use a relaxed, open e as in get. Keep the sound steady.",
    "i":"Raise the front of your tongue. Keep your lips unrounded. Hold ii longer than i.",
    "o":"Round your lips for o. Keep your tongue lower than for u.",
    "u":"Round your lips and raise the back of your tongue. Hold uu longer than u."
]

struct ListeningRound {
    let questions: [Term]
    let options: [[String]]
    var position = 0
    var choice: String?
    var missed = [Term]()
    var current: Term? { questions.indices.contains(position) ? questions[position] : nil }

    init(_ course: Course, saved: Set<String>, retry: [Term]? = nil) {
        let all = course.dictionary.filter(\.isLesson)
        let offline = all.filter { saved.contains($0.id) }
        let pool = retry ?? (offline.isEmpty ? all : offline)
        let items = Array(pool.shuffled().prefix(5))
        questions = items
        options = items.map { q in
            let group = course.listening.first { $0.contains(q.id) } ?? []
            let others = group.filter { $0 != q.id }.shuffled().prefix(2)
            return (others.map { course.entry($0).meaning } + [q.meaning]).shuffled()
        }
    }

    @discardableResult
    mutating func answer(_ value: String) -> Bool {
        guard let q = current, choice == nil, options[position].contains(value) else { return false }
        choice = value
        if value != q.meaning { missed.append(q) }
        return true
    }

    mutating func next() {
        guard choice != nil else { return }
        position += 1
        choice = nil
    }
}

struct VowelFocus: Codable, Identifiable {
    let id, vowel: String
    let holdMs: Int?
}

struct CueVotes: Codable, Equatable {
    static let kinds = ["Vowel","Interval","Pacing"]
    static let options = ["Useful","Misleading","Unsure"]
    var counts = [String:Int]()
    mutating func vote(_ kind: String, _ result: String) {
        guard Self.kinds.contains(kind), Self.options.contains(result) else { return }
        counts[kind + "/" + result,default: 0] += 1
    }
    func summary(_ kind: String) -> String {
        Self.options.map { $0 + " " + String(counts[kind + "/" + $0] ?? 0) }.joined(separator: " · ")
    }
}

struct TimingFocus: Codable, Identifiable { let id: String; let gapMs: Int }
struct SoundReport {
    let durationMs: Int
    let levels: [Int]
    let vowel, warning: String?
    var holdMs: Int?
    var gapMs: Int?
    func gapAdvice(_ target: TimingFocus) -> String? {
        guard warning == nil else { return nil }
        guard let gapMs else { return "No single clear dip. Say the word once in a quiet room." }
        return "Quiet interval · \(gapMs) ms in your take · \(target.gapMs) ms in the example. Compare by ear."
    }
    func advice(_ expected: Int, sound: String?) -> String {
        if let warning { return warning }
        if let sound {
            guard let vowel else { return "No clear vowel. Hold one steady sound for about a second." }
            return vowel == sound ? "Closest vowel · \(vowel). That matches your target."
                : "Closest vowel · \(vowel). Try \(sound) again using the cue above."
        }
        if Double(durationMs) < Double(expected)*0.72 { return "Shorter than the example. Try slowing down and holding doubled sounds." }
        if Double(durationMs) > Double(expected)*1.38 { return "Longer than the example. Try one smooth repetition with shorter pauses." }
        return "Similar length. Compare where the strongest syllable falls."
    }
}

// Use the same fixed 8 kHz analysis rate, 10 ms level bins and vowel model as Android.
enum VoiceLab {
    private static let targets: [(Double,Double)] = [(740,1380),(505,1940),(310,2350),(465,880),(305,810)]
    private static let window: [Double] = (0..<319).map { 0.54 - 0.46*cos(2*Double.pi*Double($0)/318) }
    private static let cosine: [[Double]] = (0..<157).map { f in
        (0...10).map { j in cos(Double.pi*Double(f*j)/200.0) }
    }
    private static let sine: [[Double]] = (0..<157).map { f in
        (0...10).map { j in sin(Double.pi*Double(f*j)/200.0) }
    }

    static func analyse(_ raw: [Float], rate: Int, listenForVowel: Bool, focusWord: Bool = false) -> SoundReport {
        let quiet = SoundReport(durationMs: 0, levels: [], vowel: nil, warning: "Too little clear audio. Move closer and try again.")
        guard (8000...96000).contains(rate), raw.count >= rate/8, raw.count <= 14*rate, raw.allSatisfy(\.isFinite) else { return quiet }
        var samples = [Double](repeating: 0, count: raw.count*8000/rate)
        for i in samples.indices {
            let start = i*rate/8000, end = (i+1)*rate/8000
            var sum = 0.0
            for j in start..<end { sum += Double(raw[j]) }
            samples[i] = sum/Double(end-start)
        }
        var rms = [Double](repeating: 0, count: samples.count/80)
        for i in rms.indices {
            var sq = 0.0
            for j in 0..<80 { let s = samples[i*80+j]; sq += s*s }
            rms[i] = sqrt(sq/80)
        }
        guard let peak = rms.max(), peak.isFinite, peak >= 0.006 else { return quiet }
        let gate = max(0.002,0.095*peak)
        let active = rms.indices.filter { i in
            rms[i] >= gate && ((i > 0 && rms[i-1] >= gate) || (i+1 < rms.count && rms[i+1] >= gate))
        }
        guard active.count >= 10, let lo = active.first, let last = active.last else { return quiet }
        let hi = last+1, bins = min(24,hi-lo)
        var levels = [Int]()
        for i in 0..<bins {
            let from = lo + i*(hi-lo)/bins
            let to = lo + (i+1)*(hi-lo)/bins
            let top = rms[from..<to].max() ?? 0
            levels.append(Int((top*100/peak).rounded()))
        }
        var warning: String?
        if raw.filter({ abs($0) >= 0.995 }).count > rate*(hi-lo)/10000 {
            warning = "The sound is clipping. Move away from the microphone and try again."
        } else if !listenForVowel && rms.sorted()[rms.count/5] > peak*0.45 {
            warning = "Leave a short silence before and after the take in a quieter room."
        }
        let check = listenForVowel || (focusWord && hi-lo <= 200)
        let match = check && warning == nil ? recognise(samples,rms,lo,hi,peak) : nil
        let gap = !listenForVowel && warning == nil && hi-lo <= 200 ? quietGap(rms,lo,hi,peak) : nil
        return SoundReport(durationMs: (hi-lo)*10, levels: levels, vowel: match?.0, warning: warning, holdMs: match?.1, gapMs: gap)
    }

    // Single bounded dip with at least 40 ms of strong signal on either side.
    private static func quietGap(_ rms: [Double], _ lo: Int, _ hi: Int, _ peak: Double) -> Int? {
        var before = 0, run = 0
        var remaining = rms[lo..<hi].filter { $0 >= 0.25*peak }.count
        var found: Int?
        for i in lo..<hi {
            if rms[i] < 0.14*peak { run += 1; continue }
            if run >= 3 && before >= 4 && remaining >= 4 {
                if found != nil || run > 50 { return nil }
                found = run*10
            }
            run = 0
            if rms[i] >= 0.25*peak { before += 1; remaining -= 1 }
        }
        return found
    }

    private static func recognise(_ samples: [Double], _ rms: [Double], _ lo: Int, _ hi: Int, _ peak: Double) -> (String, Int?)? {
        var votes = [Int](repeating: 0, count: 5)
        var marks = [Int]()
        for i in stride(from: lo, through: min(hi-4,lo+196), by: 2) {
            let vote = rms[i+1] < peak*0.22 ? -2 : (classify(Array(samples[i*80..<(i*80+320)])) ?? -1)
            marks.append(vote)
            if vote >= 0 { votes[vote] += 1 }
        }
        let frames = marks.filter { $0 != -2 }.count
        guard let best = votes.indices.max(by: { votes[$0] < votes[$1] }),
              votes[best] >= 6, Double(votes[best]) >= 0.6*Double(frames) else { return nil }
        // Bridge up to two uncertain frames without crossing silence or another vowel.
        var start = -1, last = -1, longest = 0, count = 0
        for (index, mark) in marks.enumerated() {
            if mark == best {
                if start < 0 || index-last > 3 { start = index; count = 0 }
                last = index
                count += 1
                if count >= 5 { longest = max(longest,(index-start)*20+40) }
            } else if mark != -1 { start = -1 }
        }
        return (["a","e","i","o","u"][best],longest > 0 ? longest : nil)
    }

    private static func correlation(_ data: [Double], _ lag: Int) -> Double {
        var sum = 0.0
        for i in lag..<data.count { sum += data[i]*data[i-lag] }
        return sum
    }

    // Reject unvoiced frames, fit a tenth-order LPC envelope, then compare the two lowest resonances.
    private static func classify(_ frame: [Double]) -> Int? {
        let avg = frame.reduce(0,+)/320
        let x = frame.map { $0-avg }
        let energy = correlation(x,0)
        guard energy >= 0.001 else { return nil }
        let voiced = (20...119).contains { lag in
            correlation(x,lag)*320 >= 0.6*energy*Double(320-lag)
        }
        guard voiced else { return nil }
        var w = window
        for i in w.indices { w[i] *= x[i+1]-0.96*x[i] }
        let r = (0...10).map { correlation(w,$0) }
        var error = r[0]*1.0001
        var a = [Double](repeating: 0, count: 11)
        a[0] = 1
        for m in 1...10 {
            if error <= 1e-12 { return nil }
            var sum = 0.0
            for j in 0..<m { sum += a[j]*r[m-j] }
            let k = -sum/error
            let prev = a
            for j in 1..<m { a[j] += k*prev[m-j] }
            a[m] = k
            error *= 1-k*k
        }
        var spec = [Double](repeating: 0, count: 157)
        for f in spec.indices {
            var re = 0.0, im = 0.0
            for j in a.indices { re += a[j]*cosine[f][j]; im += a[j]*sine[f][j] }
            spec[f] = re*re+im*im
        }
        let peaks = (9...155).filter { spec[$0] < spec[$0-1] && spec[$0] < spec[$0+1] }
        guard peaks.count >= 2, peaks[0] <= 53 else { return nil }
        var distances = [Double]()
        for (f1,f2) in targets {
            let d1 = log(Double(peaks[0]*20)/f1)
            let d2 = log(Double(peaks[1]*20)/f2)
            distances.append(d1*d1+1.35*d2*d2)
        }
        let order = distances.indices.sorted { distances[$0] < distances[$1] }
        let d = distances[order[0]]
        return d < 0.16 && distances[order[1]]-d > 0.026 ? order[0] : nil
    }
}

struct Story: Codable {
    let title, url, note: String
    let terms: [String]
}
struct ExpandedSource: Codable {
    let story: Story?
    let number: Int
    let title, kind, series, focus, url: String
    let synopsis, excerpt: [String]
    let sample: String?

    func matches(_ text: String) -> Bool {
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let labels = synopsis + excerpt + (story?.terms ?? [])
        let fields = [title, kind, series, focus, story?.title ?? ""]
        return q.isEmpty || (fields + labels).contains { $0.localizedCaseInsensitiveContains(q) }
    }
}

struct Exchange: Codable, Equatable {
    let partner: String?
    let cue, answer: String
    var options: [String]
    func shuffled() -> Exchange {
        var copy = self
        copy.options.shuffle()
        return copy
    }
}
struct Route: Codable {
    let intent: String
    let steps: [Exchange]
    let outcome: String
}
struct Conversation: Codable, Identifiable {
    let id, title, setting: String
    let opening: Exchange
    let routes: [Route]
    func start() -> DialogueRun { DialogueRun(scene: id, turns: [opening.shuffled()]) }
}

struct DialogueRun: Codable, Equatable {
    let scene: String?
    var turns: [Exchange]
    var branch: Int?
    var words = false
    var index = 0
    var draft = ""
    var assisted = false
    var feedback: String?
    var correct = false
    var independent = 0
    var outcomes: [String:String]?
    var retry: Bool?
    var isRetry: Bool { retry == true }
    var turn: Exchange? { turns.indices.contains(index) ? turns[index] : nil }
    var choosing: Bool { turn == nil && scene != nil && branch == nil }
    var finished: Bool { turn == nil && !choosing }

    func result(_ n: Int) -> String? { outcomes?[String(n)] }

    func retryMissed() -> DialogueRun? {
        guard finished else { return nil }
        var seen = Set<String>()
        var missed = [Exchange]()
        for (i,step) in turns.enumerated() {
            if let outcome = result(i), ["Missed","Hint"].contains(outcome), seen.insert(step.answer).inserted {
                missed.append(step.shuffled())
            }
        }
        guard !missed.isEmpty else { return nil }
        return DialogueRun(scene: nil,turns: missed,words: words,retry: true)
    }

    func choose(_ c: Course, _ n: Int) -> DialogueRun {
        guard choosing, let s = c.conversations.first(where: { $0.id == scene }),
              s.routes.indices.contains(n) else { return self }
        var copy = self
        copy.branch = n
        copy.turns += s.routes[n].steps.map { $0.shuffled() }
        return copy
    }
}

private extension Entry {
    var recallKey: String { id.hasPrefix("ref_") ? "\(id)/\(text)" : "\(id)/\(revision)" }
}
struct PracticeStats: Codable, Equatable {
    var answered = 0
    var unaided = 0
    var best = [String:Int]()
    var recent = [String]()
}

struct Journey: Codable, Equatable {
    var stats: PracticeStats?
    var totals: PracticeStats { stats ?? PracticeStats() }
    var streaks = [String:Int]()
    var endings = Set<String>()
    var active: DialogueRun?
}

struct Recall {
    let entry: Entry
    let level: Int?
    let due, saved, recent: Bool
    var priority: Int {
        if level == 0 { return 0 }
        if recent { return 7 }
        if due { return 1 }
        if saved && level == nil { return 2 }
        if let level, level < 3 { return 3 }
        if saved { return 4 }
        return level == nil ? 5 : 6
    }
    var reason: String { ["Needs practice","Review due","Bookmarked","Learning","Bookmarked","New","Mastered","Recent"][priority] }
}

extension Array where Element == Recall {
    func revision(_ c: Course, words: Bool = false) -> DialogueRun? {
        let focus = filter { words || $0.level != nil || $0.saved }.shuffled().sorted { $0.priority < $1.priority }.prefix(5)
        guard !focus.isEmpty else { return nil }
        let turns = focus.map { item -> Exchange in
            let e = item.entry
            let group: [String]
            if words {
                group = self.filter { $0.entry.meaning.lowercased() != e.meaning.lowercased() }.map { $0.entry.id }
            } else {
                group = c.listening.first { $0.contains(e.id) }!
            }
            let others = group.filter { $0 != e.id }.shuffled().prefix(2)
            return Exchange(partner: nil, cue: "\(item.reason) · \(e.meaning)", answer: e.id,
                            options: [String](others) + [e.id]).shuffled()
        }
        return DialogueRun(scene: nil, turns: turns, words: words)
    }
}

extension Course {
    // Word practice reuses the recorded form without scheduling it as a new lesson.
    func prompt(_ id: String) -> Entry {
        if let e = items.first(where: { $0.id == id }) { return e }
        let t = reference.first { $0.id == id }!
        return Entry(id: id, text: t.text, meaning: t.meaning, stress: t.stress ?? "",
                     cue: t.meaning, usage: t.note, revision: 1, reviewed: true, page: nil, document: nil)
    }

    func recording(_ id: String) -> String { reference.first { $0.id == id }?.clip ?? id }
}

extension Study {
    var history: Journey { journey ?? Journey() }
    func recall(_ e: Entry) -> Int? {
        history.streaks[e.recallKey] ?? progress["\(e.recallKey)/type"]?.stage
    }
    func vocabulary(_ c: Course, _ today: Int, words: Bool = false) -> [Recall] {
        let deck = words ? c.words.map { c.prompt($0.id) } : c.spoken
        return deck.map { e in
            let typed = progress["\(e.recallKey)/type"]
            return Recall(entry: e, level: recall(e), due: (typed?.due ?? Int.max) <= today,
                          saved: saved.contains(e.id), recent: history.totals.recent.contains(e.recallKey))
        }
    }

    mutating func dialogue(_ r: DialogueRun?) {
        var h = history
        h.active = r
        journey = h
    }

    // One score per turn. Corrections can advance the story without
    // changing a failed attempt into an unaided answer.
    mutating func reply(_ c: Course, _ value: String?) {
        var h = history
        guard var r = h.active, let turn = r.turn, !r.correct else { return }
        let e = c.prompt(turn.answer)
        let correct = value.map { Step(id: e.id, kind: "translate").matches(e,$0) } ?? false
        let first = correct && !r.assisted
        // Old assisted turns have no individual outcome. Keep them out of the new counters.
        if !r.assisted {
            var marks = r.outcomes ?? [:]
            marks[String(r.index)] = first ? "Unaided" : (value == nil ? "Hint" : "Missed")
            r.outcomes = marks
            if !r.isRetry {
                h.streaks[e.recallKey] = first ? min(3,(recall(e) ?? 0) + 1) : 0
                var stats = h.totals
                stats.answered += 1
                if first { stats.unaided += 1 }
                stats.recent.removeAll { $0 == e.recallKey }
                stats.recent.append(e.recallKey)
                stats.recent = Array(stats.recent.suffix(5))
                h.stats = stats
            }
        }
        if correct { r.feedback = nil }
        else if value == nil { r.feedback = "Use the choices below." }
        else if let id = turn.options.first(where: { c.prompt($0).text == value }) {
            r.feedback = "That means “\(c.prompt(id).meaning)”. Try again."
        } else {
            r.feedback = "Check the spelling and word breaks. Try a choice below."
        }
        r.correct = correct
        r.assisted = !first
        if first { r.independent += 1 }
        h.active = r
        journey = h
    }

    mutating func nextReply() {
        var h = history
        guard var r = h.active, r.correct else { return }
        r.index += 1
        r.assisted = false
        r.feedback = nil
        r.correct = false
        r.draft = ""
        if r.finished, let scene = r.scene, let branch = r.branch {
            let path = "\(scene)/\(branch)"
            h.endings.insert(path)
            var stats = h.totals
            stats.best[path] = max(stats.best[path] ?? 0,r.independent)
            h.stats = stats
        }
        h.active = r
        journey = h
    }
}

private extension Conversation {
    func isValid(in ids: Set<String>) -> Bool {
        guard routes.count == 2, routes.allSatisfy({ $0.steps.count == 2 }) else { return false }
        let turns = [opening] + routes.flatMap { $0.steps }
        return turns.allSatisfy { t in
            ids.contains(t.partner ?? "") && t.options.contains(t.answer) &&
                Set(t.options).count == 3 && Set(t.options).isSubset(of: ids)
        }
    }
}

extension SoundReport {
    // Relative positions only. Each recording has its own gain and time scale.
    private func centre(_ bars: [Int]) -> Double {
        var energy = 0.0, moment = 0.0
        for (i,v) in bars.enumerated() {
            let square = Double(v*v)
            energy += square
            moment += (Double(i)+0.5)*square
        }
        return moment/(Double(bars.count)*energy)
    }

    private func valleyMs(_ bars: [Int], _ duration: Int) -> Int {
        var width = 0, best = 0
        for v in bars.dropFirst().dropLast() {
            width = v <= 14 ? width+1 : 0
            best = max(best,width)
        }
        return best*duration/bars.count
    }

    func rhythm(_ sample: Practice) -> String? {
        guard warning == nil, min(durationMs,sample.durationMs) >= 400,
              levels.count >= 8, sample.levels.count >= 8,
              levels.contains(where: { $0 > 0 }), sample.levels.contains(where: { $0 > 0 }) else { return nil }
        let pause = valleyMs(levels,durationMs) - valleyMs(sample.levels,sample.durationMs)
        let shift = centre(levels) - centre(sample.levels)
        if pause >= 180 { return "Your take has a longer quiet stretch. Listen for where the example joins sounds." }
        if pause <= -180 { return "The example has a longer quiet stretch. Listen for where it breaks." }
        if shift < -0.10 { return "Your louder sounds came earlier. Listen to the second half at slow speed." }
        if shift > 0.10 { return "Your louder sounds came later. Listen to the opening at slow speed." }
        return "The louder sounds fall at a similar point. Listen for differences in individual sounds."
    }

    func vowelAdvice(_ target: VowelFocus) -> String? {
        guard warning == nil else { return nil }
        let expected = target.vowel
        guard let vowel, let holdMs, durationMs <= 2000 else {
            return "No stable vowel estimate. Say the word once with a little silence on each side."
        }
        if vowel != expected {
            return "Closest sound · \(vowel). Listen for \(expected). " + (soundTips[expected] ?? "")
        }
        guard let example = target.holdMs else {
            return "Closest sound · \(vowel). Listen for it in both syllables."
        }
        let cue: String
        if Double(holdMs) < 0.72*Double(example) { cue = "Try holding \(expected) a little longer." }
        else if Double(holdMs) > 1.38*Double(example) { cue = "Try a shorter \(expected)." }
        else { cue = "Similar hold. Compare both by ear." }
        return "Closest sound · \(vowel). Steady portion ≈ \(holdMs) ms · example ≈ \(example) ms. \(cue)"
    }
}

// MARK: - Offline tutor. Only reviewed IDs enter a transcript.
struct TutorScene: Codable, Identifiable {
    let id, title, setting: String
    let nodes: [TutorNode]
    let role: String?
    var length: Int {
        var count = 0, index = 0
        while let pick = nodes[index].picks.first {
            index = pick.next
            count += 1
        }
        return count
    }
    var goalCount: Int { nodes.filter { $0.picks.isEmpty }.count }
    func valid(_ prompts: Set<String>) -> Bool {
        guard nodes.first?.picks.isEmpty == false else { return false }
        var reachable = Set([0])
        for (i,node) in nodes.enumerated() {
            guard reachable.contains(i), prompts.contains(node.partner),
                  !node.cue.isEmpty, node.picks.isEmpty || !node.why.isEmpty,
                  Set(node.picks.map(\.answer)).count == node.picks.count,
                  Set(node.corrections.keys).isSubset(of: prompts) else { return false }
            for pick in node.picks {
                guard prompts.contains(pick.answer), pick.next > i, pick.next < nodes.count else { return false }
                reachable.insert(pick.next)
            }
        }
        return true
    }
}
struct TutorNode: Codable {
    let partner, cue, why: String
    let stage: String?
    let picks: [Reply]
    let corrections: [String:String]
}
struct Reply: Codable { let answer: String; let next: Int }
struct Turn: Codable, Equatable {
    let node: Int
    let answer: String
    let assisted: Bool
    var spoken: Bool?
}
struct Chat: Codable, Equatable {
    let scene: String
    var node = 0
    var turns = [Turn]()
    var draft = ""
    var hint = false
    var feedback: String?
    var speaking: Bool?
    var intent: String?
    func topic(_ c: Course) -> TutorScene { (c.tutor + c.expeditions).first { $0.id == scene }! }
    mutating func select(_ c: Course, _ id: String) {
        guard speaking == true, prompt(c).picks.contains(where: { $0.answer == id }) else { return }
        intent = id
        hint = true
    }
    var summary: String {
        let typed = turns.filter { $0.spoken != true }
        var parts = [String]()
        if !typed.isEmpty { parts.append("\(typed.filter { !$0.assisted }.count) / \(typed.count) unaided") }
        if typed.count < turns.count { parts.append("\(turns.count-typed.count) spoken · self-reviewed") }
        return parts.joined(separator: "  ·  ")
    }
    func prompt(_ c: Course) -> TutorNode { topic(c).nodes[node] }
    func finished(_ c: Course) -> Bool { prompt(c).picks.isEmpty }
}

private extension Entry {
    func accepts(_ value: String) -> Bool { Step(id: id,kind: "translate").matches(self,value) }
}
struct DailyCard: Codable, Equatable { let id, reason: String }
struct Plan: Codable, Equatable {
    let day: Int
    let cards: [DailyCard]
    var answers = [Bool]()
    var draft = ""
    var showing = false
    var index: Int { answers.count - (showing ? 1 : 0) }
    var current: DailyCard? { cards.indices.contains(index) ? cards[index] : nil }
    var score: Int { answers.filter { $0 }.count }
}

struct Trails: Codable, Equatable {
    var games = [String:Chat]()
    var outcomes = Set<String>()
    func reached(_ id: String) -> Int { outcomes.filter { $0.hasPrefix(id + "/") }.count }
}

struct Coach: Codable, Equatable {
    private var checkpoints: Trails?
    var trails: Trails {
        get { checkpoints ?? Trails() }
        set { checkpoints = newValue }
    }
    var active: Chat?
    var history = [Chat]()
    var weak = Set<String>()
    var memory = [String:Skill]()
    var plan: Plan?
    var returns = 0, retained = 0
    var lastDay: Int?
    var streak = 0, best = 0, days = 0
    var perfect = false
    func currentStreak(_ day: Int) -> Int {
        guard let lastDay, (0...1).contains(day-lastDay) else { return 0 }
        return streak
    }
    var awards: [String] {
        [history.isEmpty ? nil : "First exchange", days > 0 ? "First day" : nil,
         perfect ? "Clean sweep" : nil, best >= 3 ? "Three days running" : nil].compactMap { $0 }
    }
    func needsWork(_ e: Entry) -> Bool { weak.contains(e.recallKey) }
    mutating func start(_ c: Course, _ scene: String) {
        guard active?.finished(c) != false, c.tutor.contains(where: { $0.id == scene }) else { return }
        active = Chat(scene: scene)
    }
    mutating func startTrip(_ c: Course, _ id: String) {
        guard c.expeditions.contains(where: { $0.id == id }),
              trails.games[id]?.finished(c) != false else { return }
        trails.games[id] = Chat(scene: id)
    }
    func chat(_ trip: String?) -> Chat? {
        if let trip { return trails.games[trip] }
        return active
    }
    mutating func store(_ chat: Chat) {
        if trails.games[chat.scene] != nil { trails.games[chat.scene] = chat }
        else if active?.scene == chat.scene { active = chat }
    }
    mutating func confirm(_ c: Course, _ expected: Chat, recorded: Bool) {
        guard recorded, let chat = trails.games[expected.scene] ?? active, chat == expected,
              chat.speaking == true, let id = chat.intent,
              let pick = chat.prompt(c).picks.first(where: { $0.answer == id }) else { return }
        progress(c,chat,pick,spoken: true)
    }
    mutating func reply(_ c: Course, _ value: String, trip: String? = nil) {
        guard var chat = self.chat(trip), chat.speaking != true,
              !chat.finished(c), !value.allSatisfy(\.isWhitespace) else { return }
        let node = chat.prompt(c)
        guard let pick = node.picks.first(where: { c.entry($0.answer).accepts(value) }) else {
            chat.draft = value
            if let known = c.items.first(where: { $0.accepts(value) }) {
                chat.feedback = node.corrections[known.id] ?? "“\(known.meaning)” is a different response. \(node.why)"
            } else {
                chat.feedback = "I can’t verify this wording. Check word breaks or show the documented replies."
            }
            store(chat)
            return
        }
        progress(c,chat,pick,spoken: false)
    }
    private mutating func progress(_ c: Course, _ chat: Chat, _ pick: Reply, spoken: Bool) {
        let assisted = !spoken && (chat.hint || chat.feedback != nil)
        let turn = Turn(node: chat.node,answer: pick.answer,assisted: assisted,spoken: spoken)
        let next = Chat(scene: chat.scene,node: pick.next,turns: chat.turns + [turn],speaking: spoken)
        store(next)
        if assisted { weak.insert(c.entry(pick.answer).recallKey) }
        guard next.finished(c) else { return }
        if trails.games[next.scene] != nil { trails.outcomes.insert("\(next.scene)/\(next.node)") }
        history = Array(([next] + history).prefix(10))
    }

    // Only first attempts on later calendar days count towards retention.
    mutating func grade(_ c: Course, _ day: Int, _ value: String, reveal: Bool = false) {
        guard var p = plan, let card = p.current, p.day == day, !p.showing,
              reveal || !value.allSatisfy(\.isWhitespace) else { return }
        let e = c.entry(card.id), key = e.recallKey
        let previous = memory[key]
        let correct = !reveal && e.accepts(value)
        let stage = correct ? min(5,(previous?.stage ?? 0)+1) : 0
        memory[key] = Skill(stage: stage,due: day + [1,1,3,7,14,30][stage])
        if correct { weak.remove(key) } else { weak.insert(key) }
        if previous != nil {
            returns += 1
            if correct { retained += 1 }
        }
        p.answers.append(correct)
        p.showing = true
        p.draft = value
        plan = p
        guard p.answers.count == p.cards.count else { return }
        streak = lastDay == day-1 ? streak+1 : 1
        lastDay = day
        best = max(best,streak)
        days += 1
        perfect = perfect || p.score == p.cards.count
    }
    mutating func advancePlan() {
        guard plan?.showing == true else { return }
        plan?.showing = false
        plan?.draft = ""
    }
}

extension Study {
    func dailyPlan(_ c: Course, _ day: Int) -> Plan {
        let coach = coaching
        if let plan = coach.plan, plan.day >= day { return plan }
        struct Pick { let card: DailyCard; let rank, due: Int }
        var choices = [Pick]()
        let reasons = ["Needs practice","Review due","Bookmarked","Conversation practice","New"]
        for e in c.items {
            let key = e.recallKey
            let scheduled = coach.memory[key], lesson = progress["\(key)/type"]
            if let scheduled, scheduled.due > day { continue }
            if scheduled == nil, let lesson, lesson.due > day, !coach.needsWork(e) { continue }
            let rank: Int
            if coach.needsWork(e) || (scheduled == nil && recall(e) == 0) { rank = 0 }
            else if scheduled != nil || lesson != nil { rank = 1 }
            else if saved.contains(e.id) { rank = 2 }
            else if recall(e) != nil { rank = 3 }
            else { rank = 4 }
            choices.append(Pick(card: DailyCard(id: e.id,reason: reasons[rank]),rank: rank,
                                due: scheduled?.due ?? lesson?.due ?? day))
        }
        choices.sort { ($0.rank,$0.due) < ($1.rank,$1.due) }
        return Plan(day: day,cards: choices.prefix(5).map(\.card))
    }
}

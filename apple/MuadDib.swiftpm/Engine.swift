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
              c.books.map(\.number) == Array(1...6),
              c.books.allSatisfy({ !$0.scenes.isEmpty && $0.url.hasPrefix("https://www.penguinrandomhouse.com/books/") }),
              Set(c.listening.joined()) == Set(c.spoken.map(\.id)),
              Set(c.spoken.map(\.id)).isSubset(of: c.practice.keys),
              Set(soundExamples.values).isSubset(of: c.practice.keys),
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

struct SoundReport {
    let durationMs: Int
    let levels: [Int]
    let vowel, warning: String?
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

    static func analyse(_ raw: [Float], rate: Int, listenForVowel: Bool) -> SoundReport {
        let quiet = SoundReport(durationMs: 0, levels: [], vowel: nil, warning: "Too little clear audio. Move closer and try again.")
        guard rate >= 8000, raw.count >= rate/8, raw.count <= 14*rate else { return quiet }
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
        let vowel = listenForVowel && warning == nil ? recognise(samples,rms,lo,hi,peak) : nil
        return SoundReport(durationMs: (hi-lo)*10, levels: levels, vowel: vowel, warning: warning)
    }

    private static func recognise(_ samples: [Double], _ rms: [Double], _ lo: Int, _ hi: Int, _ peak: Double) -> String? {
        var votes = [Int](repeating: 0, count: 5)
        var frames = 0
        for i in stride(from: lo, through: min(hi-4,lo+196), by: 2) {
            if rms[i+1] < peak*0.22 { continue }
            frames += 1
            if let vote = classify(Array(samples[i*80..<(i*80+320)])) { votes[vote] += 1 }
        }
        guard let best = votes.indices.max(by: { votes[$0] < votes[$1] }),
              votes[best] >= 6, Double(votes[best]) >= 0.6*Double(frames) else { return nil }
        return ["a","e","i","o","u"][best]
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

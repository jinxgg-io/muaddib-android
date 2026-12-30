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

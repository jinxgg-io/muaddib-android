import Foundation

struct Entry: Codable, Identifiable {
    let id, text, meaning, stress, cue, usage: String
    let revision: Int
    let reviewed: Bool
    let page: Int?
    func source(_ course: Course) -> String {
        guard let page else { return course.source }
        let part = id.contains("_DUNE2_") ? "dune-part-two/master_dune2_dialogue" : "dune/master_dune_dialogue"
        return "https://dedalvs.com/work/\(part).pdf#page=\(page)"
    }
    func credits(_ course: Course) -> String {
        guard let page else { return course.credits }
        let book = id.contains("_DUNE2_") ? "Dune Part Two · David J. Peterson & Jessie Sams" : "Dune · David J. Peterson"
        return "\(book) · p. \(page)"
    }
}

struct Step: Codable, Equatable {
    let id, kind: String
    var options: [String]?
    func answer(_ e: Entry) -> String {
        switch kind {
        case "stress": return e.stress
        case "read": return e.meaning
        default: return e.text
        }
    }
    func key(_ e: Entry) -> String { "\(id)/\(e.revision)/\(kind)" }
}

struct Lesson: Codable {
    let title, goal: String
    let steps: [Step]
}

struct Term: Codable, Identifiable {
    let id, text, meaning, category, location, url, note: String
    let stress, clip: String?
    var isLesson: Bool { !id.hasPrefix("ref_") }
    var label: String {
        if isLesson { return "Film · lesson" }
        if category == "Film" { return "Film · word" }
        return category == "Literary" ? "Literary Chakobsa" : "Fremen terminology"
    }
}

let collections = ["All","Film","Lessons","Literary","Fremen"]

// Keep forgiving dictionary search separate from scored spelling.
private func lookupKey(_ text: String) -> String {
    text.folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        .lowercased().filter { $0.isLetter || $0.isNumber }
}

extension Array where Element == Term {
    func lookup(_ query: String, _ collection: String, saved: Set<String>? = nil) -> [Term] {
        let q = lookupKey(query)
        var hits: [(rank: Int, form: String, term: Term)] = []
        for term in self {
            guard collection == "All" || term.category == collection ||
                    (collection == "Lessons" && term.isLesson) else { continue }
            if let saved, !saved.contains(term.id) { continue }
            let form = lookupKey(term.text), meaning = lookupKey(term.meaning)
            let rank: Int
            if q.isEmpty || form == q { rank = 0 }
            else if meaning == q { rank = 1 }
            else if form.hasPrefix(q) { rank = 2 }
            else if meaning.hasPrefix(q) { rank = 3 }
            else if form.contains(q) || meaning.contains(q) { rank = 4 }
            else { continue }
            hits.append((rank, form, term))
        }
        hits.sort { a, b in a.rank == b.rank ? a.form < b.form : a.rank < b.rank }
        return hits.map { $0.term }
    }
}

struct Course: Codable {
    let version: Int
    let credits, source, category: String
    let lessons: [Lesson]
    let items: [Entry]
    let audio: [String:String]
    let audioBytes: Int
    let reference: [Term]
    var dictionary: [Term] {
        items.map { e in
            Term(id: e.id, text: e.text, meaning: e.meaning, category: "Film",
                 location: e.credits(self) + " · " + e.id, url: e.source(self),
                 note: e.usage, stress: e.stress, clip: e.id)
        } + reference
    }
    func entry(_ id: String) -> Entry { items.first { $0.id == id }! }
    static func load(_ data: Data) throws -> Course {
        let c = try JSONDecoder().decode(Self.self, from: data)
        guard c.version == 1, c.category == "Creator documented",
              c.lessons.count >= 10, c.items.allSatisfy({ $0.reviewed }),
              Set(c.dictionary.map(\.id)).count == c.items.count + c.reference.count,
              c.reference.allSatisfy({ t in
                  !t.isLesson && !t.location.isEmpty && t.url.hasPrefix("https://") &&
                  (t.category == "Film" || (["Literary","Fremen"].contains(t.category) && t.clip == nil))
              }),
              Set(c.audio.keys) == Set(c.items.map(\.id) + ["STILGAR_DUNE2_157"] + c.reference.compactMap(\.clip)),
              c.lessons.flatMap({ $0.steps }).filter({ $0.kind == "show" }).map(\.id) == c.items.map(\.id),
              c.lessons.flatMap({ $0.steps }).allSatisfy({ s in
                  c.items.contains { $0.id == s.id }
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
        return questions.filter { $0.kind == "type" } + questions.filter { $0.kind != "type" }
    }

    mutating func start(_ c: Course, _ lesson: Int, _ today: Int = dayNumber()) {
        var steps = lesson < 0 ? due(c, today) : c.lessons[lesson].steps
        guard !steps.isEmpty else { return }
        for i in steps.indices { steps[i].options?.shuffle() }
        session = Session(lesson: lesson, steps: steps)
    }

    mutating func submit(_ c: Course, _ answer: String, _ today: Int = dayNumber()) {
        guard let s = session.step, s.kind != "show", session.correct == nil else { return }
        let e = c.entry(s.id)
        let key = s.key(e)
        let ok = s.kind == "type" ? normalized(answer) == normalized(e.text) : answer == s.answer(e)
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

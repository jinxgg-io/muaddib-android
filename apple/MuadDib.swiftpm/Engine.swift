import Foundation

struct Entry: Codable, Identifiable {
    let id, text, meaning, stress, cue, usage: String
    let revision: Int
    let reviewed: Bool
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

struct Course: Codable {
    let version: Int
    let credits, source, category: String
    let lessons: [Lesson]
    let items: [Entry]
    func entry(_ id: String) -> Entry { items.first { $0.id == id }! }
    static func load(_ data: Data) throws -> Course {
        let c = try JSONDecoder().decode(Self.self, from: data)
        guard c.version == 1, c.category == "Creator documented",
              c.lessons.count >= 3, c.items.allSatisfy({ $0.reviewed }),
              c.lessons.flatMap({ $0.steps }).allSatisfy({ s in
                  c.items.contains { $0.id == s.id }
              }) else { throw CocoaError(.fileReadCorruptFile) }
        return c
    }
}

func normalized(_ text: String) -> String {
    text.precomposedStringWithCanonicalMapping.lowercased().filter { !$0.isWhitespace }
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

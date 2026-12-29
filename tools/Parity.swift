import Foundation

private struct Scenario: Decodable {
    let name, id, kind, input: String
    let stage, due, next, date: Int
    let hint, correct, retry: Bool
}

@main
struct Parity {
    static func main() throws {
        let c = try Course.load(Data(contentsOf: URL(fileURLWithPath: "apple/MuadDib.swiftpm/Resources/course.json")))
        let data = try Data(contentsOf: URL(fileURLWithPath: "tests/shared/scoring.json"))
        let cases = try JSONDecoder().decode([Scenario].self, from: data)
        precondition(!cases.isEmpty)
        for t in cases {
            let steps = c.lessons.flatMap { $0.steps }.filter { $0.id == t.id && $0.kind == t.kind }
            precondition(steps.count == 1, t.name)
            let s = steps[0], e = c.entry(t.id)
            let key = s.key(e)
            var study = Study()
            study.session = Session(lesson: 0, steps: [s, Step(id: "CCE_7", kind: "show")], hinted: t.hint)
            study.progress[key] = Skill(stage: t.stage, due: t.due)
            study.submit(c,t.input,100)
            precondition(study.session.correct == t.correct, t.name)
            precondition(study.progress[key] == Skill(stage: t.next,due: t.date), t.name)
            precondition((study.session.steps.count == 3 && study.session.steps[2] == s) == t.retry,t.name)
            let scored = study
            study.submit(c,"",100)
            precondition(study == scored, t.name)
            if t.retry {
                study.advance()
                study.advance()
                study.submit(c,s.answer(e),100)
                precondition(study.progress == scored.progress && study.session.first == scored.session.first,t.name)
            }
        }
        print("Passed \(cases.count) shared cases")
    }
}

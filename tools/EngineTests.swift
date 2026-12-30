import Foundation

@main
struct Tests {
    static func main() throws {
        let url = URL(fileURLWithPath: "apple/MuadDib.swiftpm/Resources/course.json")
        let data = try Data(contentsOf: url)
        let c = try Course.load(data)
        let invalid = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "true", with: "false")
        precondition((try? Course.load(Data(invalid.utf8))) == nil)
        precondition(normalized("Sa   FADla") == normalized("sa fadla"))
        precondition(normalized("Chivrassha") != normalized("Chivrasha"))
        var state = Study()
        for lesson in Array(c.lessons.indices) + [-1] {
            let day = lesson == -1 ? 3 : 2
            state.start(c, lesson, day)
            while let s = state.session.step {
                state.submit(c, s.answer(c.entry(s.id)), day)
                state = try JSONDecoder().decode(Study.self, from: JSONEncoder().encode(state))
                state.advance()
            }
        }
        precondition(state.progress.count == 126 && state.completed == Set(c.lessons.indices))
        precondition(c.items.count == 62 && c.audio.count == 160)
        let terms = c.dictionary
        precondition(terms.count == 457 && terms.lookup("", "Film").count == 404)
        precondition(terms.lookup("", "Lessons").count == 62)
        precondition(terms.lookup("", "Literary").count == 4 && terms.lookup("", "Fremen").count == 49)
        precondition(terms.lookup("water", "Film").first?.text == "ekkeri")
        let mouse = terms.lookup("MUAD-DIB", "Fremen").first!
        precondition(mouse.text == "Muad’Dib" && mouse.clip == nil)
        state.saved = ["CCE_1",mouse.id]
        let restored = try JSONDecoder().decode(Study.self, from: JSONEncoder().encode(state))
        precondition(terms.lookup("", "Fremen", saved: restored.saved).map(\.id) == [mouse.id])
        precondition(c.entry("STILGAR_DUNE_17").source(c).hasSuffix("dune_dialogue.pdf#page=8"))
        precondition(c.entry("ALIA_DUNE2_161").source(c).hasSuffix("dune2_dialogue.pdf#page=38"))
        precondition(state.progress.values.allSatisfy { $0.due == 6 && $0.stage == 2 })
        state.start(c,-1,6)
        let s = state.session.step!
        let e = c.entry(s.id)
        state.session.hinted = true
        state.submit(c, e.text, 6)
        precondition(state.progress[s.key(e)]?.stage == 0 && state.session.steps[2].id == s.id)
        precondition(state.nextDue == 6)
        print("Swift engine and shared course tests passed")
    }
}

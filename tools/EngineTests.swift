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
        precondition(state.progress.count == 526 && state.completed == Set(c.lessons.indices))
        precondition(c.lessons.count == 74 && c.items.count == 152 && c.spoken.count == 116 && c.audio.count == 433)
        let terms = c.dictionary
        precondition(terms.count == 1154 && terms.lookup("", "Film").count == 765)
        precondition(terms.lookup("", "Lessons").count == 116)
        precondition(terms.lookup("", "Dialogue").count == 256)
        let bank = c.lessons.filter { $0.track == "Build" }.flatMap(\.steps)
        for kind in ["gap","build","translate","transform","inflect"] {
            precondition(bank.filter { $0.kind == kind }.count == 36)
        }
        let first = bank[0], starter = c.entry(bank[0].id)
        precondition(first.gap(starter) == "____ omiith" && first.answer(starter) == "she")
        let tr = bank.first { $0.kind == "translate" && $0.id == starter.id }!
        precondition(!tr.matches(starter, "sheomiith") && tr.matches(starter, " She  OMIITH! "))
        var bankRun = Study()
        bankRun.start(c, 50, 1)
        for q in bankRun.session.steps where q.kind == "build" {
            let words = q.words(c.entry(q.id)), tiles = q.options!
            precondition(tiles.count == words.count + 1 && Array(tiles.prefix(words.count)) != words)
        }
        let legacy = try JSONDecoder().decode(Step.self, from: Data(#"{"kind":"type","id":"CCE_1"}"#.utf8))
        precondition(legacy.matches(c.entry(legacy.id), "sa fadla"))
        precondition(terms.lookup("", "Film").allSatisfy { $0.evidence != nil })
        precondition(terms.lookup("Qithlasha", "Film").first?.text == "Qithlas-ha")
        precondition(terms.lookup("Muad’Dib", "Film").first?.text == "Mwaddib")
        precondition(terms.families.count == 11)
        precondition(terms.lookup("", "Grammar", family: "ekkeri").count == 12)
        precondition(terms.lookup("shuna", "Grammar").filter { $0.family == "shuna" }.count == 46)
        precondition(terms.lookup("", "Grammar", family: "nakala").count == 49)
        let grammar = terms.lookup("", "Grammar")
        precondition(grammar.count == 196 && grammar.allSatisfy { $0.clip == nil })
        precondition(terms.lookup("un kairi", "Grammar").first?.text == "un-kairi")
        precondition(c.entry("G_ne").source(c).hasSuffix("chakobsa_tables.pdf#page=1"))
        precondition(c.entry("GROUP_ROYALTYADR_1").source(c).hasSuffix("battlecries.pdf#page=1"))
        var build = Study()
        let number = c.lessons.firstIndex { $0.steps.contains { $0.kind == "order" } }!
        build.start(c, number, 2)
        let step = build.session.steps.first { $0.kind == "order" }!
        let words = step.options!
        let assembled = step.answer(c.entry(step.id))
        precondition(words.joined(separator: " ") != assembled)
        build.session = Session(lesson: number, steps: [step], draft: words[0])
        let resumed = try JSONDecoder().decode(Study.self, from: JSONEncoder().encode(build))
        precondition(resumed == build)
        build.submit(c, words.joined(separator: " "), 2)
        precondition(build.session.correct == false && build.session.steps.count == 2)
        build.advance()
        build.submit(c, assembled, 2)
        precondition(build.session.correct == true && build.due(c, 3).count == 1)
        precondition(terms.lookup("", "Literary").count == 9 && terms.lookup("", "Fremen").count == 94)
        let books = terms.lookup("", "Books")
        precondition(books.count == 193 && books.allSatisfy { $0.clip == nil && $0.stress == nil && !$0.isLesson })
        precondition(terms.lookup("Chakobsa", "Books").map(\.id) == terms.lookup("", "Literary").map(\.id))
        let perBook = c.books.map { terms.lookup("", "Books", book: $0).count }
        precondition(perBook == [152,45,73,45,48,37])
        precondition(terms.lookup("", "Books", book: c.books[2]).first?.text == "Ghanima")
        precondition(terms.lookup("Ulot", "Books", book: c.books[3]).first?.category == "Fremen")
        precondition(terms.lookup("Ulot", "Literary").isEmpty)
        let spice = terms.lookup("melange", "Books", book: c.books[2]).first!
        precondition(terms.lookup("", "Books", saved: [spice.id], book: c.books[1]).first?.id == spice.id)
        precondition(terms.lookup("", "Books", saved: [spice.id], book: c.books[5]).first?.id == spice.id)
        precondition(terms.lookup("Sietch", "Books", book: c.books[0]).first?.text == "Sietch")
        precondition(terms.lookup("Ghanima", "Books", book: c.books[0]).first?.text == "Ghanima")
        precondition(c.books.map(\.mentions) == [12,2,6,0,5,0])
        precondition(c.books.flatMap(\.passages).count == 23 && c.books[2].passages.first?.page == 14)
        precondition(terms.lookup("Shadout", "Literary").first?.id == "ref_fremen_shadout")
        precondition(terms.lookup("Miseces prejia", "Literary").first?.id == "ref_literary_miseces_preja")
        precondition(terms.lookup("Kanawa", "Books", book: c.books[3]).first?.category == "Fremen")
        precondition(terms.lookup("Secher Nbiw", "Literary").isEmpty)
        precondition(terms.lookup("Scattering", "Books", book: c.books[2]).isEmpty)
        precondition(terms.lookup("water", "Film").first?.text == "ekkeri")
        let matches = terms.lookup("MUAD-DIB", "Fremen")
        precondition(matches.map(\.text) == ["Muad’Dib", "Quizara Tafwid"])
        let mouse = matches.first!
        precondition(mouse.clip == nil)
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

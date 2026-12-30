import Foundation

@main
struct Tests {
    static func checkConversations(_ c: Course) throws {
        var s = Study()
        s.start(c,0,1)
        let oldData = try JSONEncoder().encode(s)
        s = try JSONDecoder().decode(Study.self, from: oldData)
        let lesson = s.session
        precondition(s.journey == nil && s.vocabulary(c,1).revision(c) == nil)
        for scene in c.conversations {
            for (n,path) in scene.routes.enumerated() {
                s.dialogue(scene.start())
                s.nextReply()
                precondition(s.history.active?.index == 0)
                s.reply(c,c.entry(scene.opening.answer).text)
                s.nextReply()
                let run = s.history.active!
                precondition(run.choosing)
                s.dialogue(run.choose(c,n))
                s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
                for step in path.steps {
                    precondition(s.history.active?.turn?.answer == step.answer)
                    s.reply(c,c.entry(step.answer).text)
                    let saved = s
                    s.reply(c,"ignored")
                    precondition(s == saved)
                    s.nextReply()
                }
                precondition(s.history.active?.finished == true && s.history.active?.independent == 3)
            }
        }
        precondition(s.history.endings.count == 20 && s.session == lesson && s.progress.isEmpty)
        let scene = c.conversations[0]
        let e = c.entry(scene.opening.answer)
        let key = Step(id:e.id,kind:"type").key(e)
        s = Study()
        s.progress[key] = Skill(stage: 2,due: 7)
        precondition(s.recall(e) == 2)
        s.dialogue(scene.start())
        s.reply(c,"wrong")
        s.reply(c,e.text)
        precondition(s.history.active?.independent == 0 && s.recall(e) == 0)
        s.saved.insert("CCE_1")
        let revision = s.vocabulary(c,9).revision(c)!
        precondition(revision.turns.count == 2 && revision.turn?.answer == e.id)
        for _ in 0..<3 {
            s.dialogue(scene.start())
            s.reply(c,e.text + "!")
        }
        precondition(s.recall(e) == 3)
        s.dialogue(scene.start())
        s.reply(c,nil)
        s.reply(c,e.text)
        precondition(s.recall(e) == 0 && s.progress[key] == Skill(stage: 2,due: 7))
        let word = c.words.first { $0.id.hasPrefix("ref_") }!
        s = Study()
        s.saved.insert(word.id)
        let words = s.vocabulary(c,9,words: true)
        precondition(words.count == 292 && words.filter { !$0.entry.id.hasPrefix("ref_") }.count == 31)
        precondition(words.allSatisfy { c.audio[c.recording($0.entry.id)] != nil })
        let round = words.revision(c,words: true)!
        precondition(round.turn?.answer == word.id && round.turns.count == 5)
        s.dialogue(round)
        for turn in round.turns {
            precondition(Set(turn.options).count == 3 && turn.options.contains(turn.answer))
            s.reply(c,c.prompt(turn.answer).text)
            s.nextReply()
        }
        precondition(s.history.active?.independent == 5 && s.progress.isEmpty)
        precondition(c.expanded.first { $0.matches("Hulasikali Wala") }?.number == 14)
        precondition(c.expanded.first { $0.matches("Hadith") }?.number == 15)
        precondition(c.expanded.count == 21 && c.expanded.filter { $0.sample != nil }.count == 2)
        precondition(c.expanded.first { $0.matches("fremkit") }?.title == "House Harkonnen")
    }

    static func checkSpeaking(_ c: Course) throws {
        precondition(c.words.count == 292 && c.practice.count == 377)
        precondition(c.words.contains { $0.text == "ekkeri" })
        precondition(c.words.contains { $0.text == "Mwaddib" })
        precondition(ListeningRound(c,saved: []).questions.count == 5)
        let saved: Set<String> = ["CCE_1","CCE_3","STILGAR_DUNE2_157"]
        var r = ListeningRound(c,saved: saved)
        precondition(Set(r.questions.map(\.id)) == ["CCE_1","CCE_3"])
        let first = r.current!
        precondition(Set(r.options[0]).count == 3 && r.options[0].contains(first.meaning))
        r.next()
        precondition(r.position == 0 && !r.answer("not a choice"))
        let wrong = r.options[0].first { $0 != first.meaning }!
        precondition(r.answer(wrong) && !r.answer(first.meaning))
        r.next()
        let next = r.current!.meaning
        precondition(r.answer(next))
        r.next()
        precondition(r.current == nil && r.missed.map(\.id) == [first.id])
        precondition(ListeningRound(c,saved: saved,retry: r.missed).questions.map(\.id) == [first.id])
        let oldData = try JSONEncoder().encode(Study())
        var old = try JSONDecoder().decode(Study.self,from: oldData)
        precondition(old.heard == nil && old.understood == nil)
        old.heard = 2
        old.understood = 1
        let restored = try JSONDecoder().decode(Study.self, from: JSONEncoder().encode(old))
        precondition(restored == old)

        let examples = [(730,1370),(515,1900),(310,2280),(460,900),(260,810)]
        for (index,pair) in examples.enumerated() {
            for period in [68,61] {
                var x = (0..<6400).map { $0 % period == 0 ? 1.0 : 0.0 }
                for f in [pair.0,pair.1,2900] {
                    let a = 2.0*0.965*cos(2.0*Double.pi*Double(f)/8000.0)
                    for j in 1..<x.count {
                        let prev = a*x[j-1]
                        let prev2 = j > 1 ? 0.965*0.965*x[j-2] : 0
                        x[j] += prev-prev2
                    }
                }
                let gain = 0.7/x.map { abs($0) }.max()!
                let blank = [Float](repeating: 0,count: 1600)
                let signal = blank + x.map { Float($0*gain) } + blank
                let result = VoiceLab.analyse(signal, rate: 8000, listenForVowel: true)
                precondition(result.vowel == ["a","e","i","o","u"][index])
                precondition((760...810).contains(result.durationMs) && result.levels.count == 24)
                precondition(result.advice(220,sound: nil).hasPrefix("Longer"))
                precondition(result.advice(1800,sound: nil).hasPrefix("Shorter"))
                precondition(VoiceLab.analyse(signal,rate: 8000,listenForVowel: false).vowel == nil)
            }
        }
        let quiet = VoiceLab.analyse([Float](repeating: 0,count: 8000),rate: 8000,listenForVowel: true)
        precondition(quiet.vowel == nil && quiet.warning != nil)
        let loud = VoiceLab.analyse([Float](repeating: 1,count: 8000),rate: 8000,listenForVowel: true)
        precondition(loud.vowel == nil && loud.warning != nil)
        print("Speaking, listening and vowel checks passed")
    }

    static func main() throws {
        let url = URL(fileURLWithPath: "apple/MuadDib.swiftpm/Resources/course.json")
        let data = try Data(contentsOf: url)
        let c = try Course.load(data)
        try checkSpeaking(c)
        try checkConversations(c)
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

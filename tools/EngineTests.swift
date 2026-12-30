import Foundation

@main
struct Tests {
    static func checkExpeditions(_ c: Course) throws {
        var count = 0
        var endings = Set<String>()
        func walk(_ coach: Coach, _ trip: String?) throws {
            let chat = coach.chat(trip)!
            let node = chat.prompt(c)
            precondition(c.practice[node.partner] != nil)
            if chat.finished(c) {
                count += 1
                precondition(chat == coach.history.first)
                precondition(chat.turns.allSatisfy { $0.spoken == true && !$0.assisted })
                precondition(!chat.summary.contains("unaided") && coach.weak.isEmpty && coach.returns == 0)
                if let trip {
                    precondition(chat.turns.count == chat.topic(c).length && chat.turns.count >= 5)
                    precondition(coach.trails.outcomes.contains("\(trip)/\(chat.node)"))
                    endings.formUnion(coach.trails.outcomes)
                    precondition(coach.active?.scene == "dawn")
                }
                return
            }
            for p in node.picks {
                let e = c.entry(p.answer)
                precondition(c.practice[e.id] != nil)
                var target = chat
                target.speaking = true
                target.select(c,p.answer)
                var saved = coach
                saved.store(target)
                var next = try JSONDecoder().decode(Coach.self,from: JSONEncoder().encode(saved))
                next.confirm(c,target,recorded: false)
                next.reply(c,e.text,trip: trip)
                precondition(saved == next)
                next.confirm(c,target,recorded: true)
                precondition(next.chat(trip)?.node == p.next && next.chat(trip)?.intent == nil)
                let advanced = next
                next.confirm(c,target,recorded: true)
                precondition(advanced == next)
                var typed = coach, previous = chat
                previous.speaking = false
                typed.store(previous)
                typed.reply(c,e.text,trip: trip)
                precondition(typed.chat(trip)?.node == p.next)
                try walk(next,trip)
            }
        }
        for scene in c.tutor {
            var coach = Coach()
            coach.start(c,scene.id)
            try walk(coach,nil)
        }
        precondition(count == 50)
        for scene in c.expeditions {
            var coach = Coach()
            coach.start(c,"dawn")
            coach.startTrip(c,scene.id)
            try walk(coach,scene.id)
        }
        precondition(count == 125 && endings.count == 12)
        var s = Study()
        s.coaching.start(c,"dawn")
        s.coaching.active?.draft = "Sa"
        s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
        precondition(s.coaching.trails == Trails() && s.cueVotes == nil)
        s.coaching.startTrip(c,"market")
        s.coaching.startTrip(c,"worm")
        var market = s.coaching.trails.games["market"]!
        let pick = market.prompt(c).picks[0].answer
        market.speaking = true
        market.select(c,pick)
        market.intent = nil
        market.speaking = false
        s.coaching.store(market)
        s.coaching.reply(c,c.entry(pick).text,trip: "market")
        precondition(s.coaching.trails.games["market"]?.turns.first?.assisted == true)
        precondition(s.coaching.active?.draft == "Sa" && s.coaching.trails.games["worm"]?.node == 0)
        var votes = CueVotes()
        votes.vote("Vowel","Useful")
        votes.vote("unknown","Useful")
        votes.vote("Interval","arbitrary")
        precondition(votes.counts == ["Vowel/Useful":1])
        let written = c.reference.filter { $0.location.contains("PAUL_DUNE2_146B") }
        precondition(written.count == 7 && written.allSatisfy { $0.clip == nil && $0.screen == nil })
        precondition(c.expanded.first { $0.number == 13 }?.excerpt.count == 4)
        let anthology = c.expanded.first { $0.matches("Red Plague") }
        precondition(anthology?.story?.terms == ["Lampadas","Mentat"] && anthology?.sample == nil)
        precondition(c.expanded.reduce(0) { $0 + $1.excerpt.count } == 96)
        print("Verified 125 spoken paths, 12 expedition endings and isolated text scoring")
    }

    static func checkTutor(_ c: Course) throws {
        var count = 0
        func walk(_ coach: Coach) {
            let chat = coach.active!, node = chat.prompt(c)
            precondition(c.audio[node.partner] != nil)
            if chat.finished(c) {
                count += 1
                precondition(coach.history.first == chat)
                return
            }
            for pick in node.picks {
                var next = coach
                let value = c.entry(pick.answer).text.uppercased().replacingOccurrences(of: " ", with: "  ")
                next.reply(c,"  " + value + "?! ")
                precondition(next.active?.node == pick.next && next.active?.turns.last?.assisted == false)
                walk(next)
            }
        }
        for scene in c.tutor {
            var coach = Coach()
            coach.start(c,scene.id)
            walk(coach)
        }
        precondition(count == 50)
        var s = Study()
        s.start(c,0,1)
        let lesson = s.session
        s.coaching.start(c,"water")
        s.coaching.reply(c,"Fadilii ruk")
        precondition(s.coaching.active?.feedback?.contains("rush") == true)
        s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
        s.coaching.reply(c,"Fadiliirush")
        precondition(s.coaching.active?.feedback?.contains("verify") == true)
        s.coaching.reply(c,"Fadilii rush")
        s.coaching.active?.hint = true
        s.coaching.reply(c,"Chivrassha")
        precondition(s.coaching.history.first?.turns.allSatisfy(\.assisted) == true)
        precondition(s.dailyPlan(c,1).cards.first?.reason == "Needs practice")
        s.coach = nil
        let first = c.items[0], key = "\(first.id)/\(first.revision)"
        s.progress[key + "/type"] = Skill(stage: 2,due: 7)
        precondition(!s.dailyPlan(c,6).cards.contains { $0.id == first.id })
        for day in [7,8,9,12] {
            let plan = s.dailyPlan(c,day)
            precondition(Set(plan.cards.map(\.id)).count == 5)
            s.coaching.plan = plan
            for (i,card) in plan.cards.enumerated() {
                let value = c.entry(card.id).text
                s.coaching.grade(c,day,value,reveal: (day == 7 || day == 12) && i == 0)
                let saved = s
                s.coaching.grade(c,day,value)
                precondition(saved == s)
                s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
                s.coaching.advancePlan()
            }
            precondition(s.dailyPlan(c,day).current == nil && s.session == lesson)
            if day == 7 { precondition(s.coaching.returns == 0 && s.coaching.needsWork(first)) }
            if day == 8 { precondition(s.coaching.returns == 5 && s.coaching.retained == 5) }
            if day == 9 {
                precondition(s.coaching.memory[key] == Skill(stage: 2,due: 12))
                precondition(s.coaching.currentStreak(10) == 3 && s.coaching.currentStreak(11) == 0)
            }
        }
        precondition(s.coaching.best == 3 && s.coaching.streak == 1)
        precondition(s.coaching.returns == s.coaching.retained + 1)
        let tone = [Float](repeating: 0.1,count: 1600), dip = [Float](repeating: 0,count: 800)
        let once = dip + tone + dip + tone + dip
        precondition(VoiceLab.analyse(once,rate: 8000,listenForVowel: false).gapMs == 100)
        precondition(VoiceLab.analyse(once+tone+dip,rate: 8000,listenForVowel: false).gapMs == nil)
        print("Verified \(count) tutor paths, plan retention, streaks and timing")
    }

    static func checkRevision(_ c: Course) throws {
        let gate = c.conversations[0]
        let opening = c.entry(gate.opening.answer)
        let route = gate.routes[0].steps
        var s = Study()
        s.start(c,0,1)
        let lesson = s.session
        var active = gate.start()
        active.draft = "Sha"
        s.dialogue(active)
        // Missing optional counters and outcomes reproduce the previous snapshot shape.
        s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
        precondition(s.history.active?.draft == "Sha" && s.history.totals.answered == 0)
        s.reply(c,"wrong")
        s.reply(c,nil)
        s.reply(c,opening.text)
        s.nextReply()
        let choice = s.history.active!.choose(c,0)
        s.dialogue(choice)
        s.reply(c,nil)
        s.reply(c,c.entry(route[0].answer).text)
        s.nextReply()
        s.reply(c,c.entry(route[1].answer).text)
        s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
        s.nextReply()
        let done = s.history.active!
        precondition(done.turns.indices.compactMap { done.result($0) } == ["Missed","Hint","Unaided"])
        precondition(s.history.totals.answered == 3 && s.history.totals.unaided == 1)
        precondition(s.history.totals.best["gate/0"] == 1)
        let retry = done.retryMissed()!
        precondition(retry.turns.map(\.answer) == [opening.id,route[0].answer])
        let first = s.history
        s.dialogue(retry)
        s = try JSONDecoder().decode(Study.self,from: JSONEncoder().encode(s))
        for turn in retry.turns {
            s.reply(c,c.entry(turn.answer).text)
            s.nextReply()
        }
        precondition(s.history.active!.finished && s.history.active!.retryMissed() == nil)
        precondition(s.history.streaks == first.streaks && s.history.totals == first.totals)
        precondition(s.session == lesson && s.progress.isEmpty)
        for hint in [false,true] {
            s.dialogue(gate.start())
            if hint { s.reply(c,nil) }
            s.reply(c,opening.text)
            s.nextReply()
            let chosen = s.history.active!.choose(c,0)
            s.dialogue(chosen)
            for turn in route {
                s.reply(c,c.entry(turn.answer).text)
                s.nextReply()
            }
            precondition(s.history.totals.best["gate/0"] == 3)
        }
        precondition(s.history.endings.count == 1)
        s = Study()
        for e in c.spoken.prefix(10) {
            s.progress[Step(id: e.id,kind: "type").key(e)] = Skill(stage: 2,due: 2)
        }
        let scheduled = s.progress
        let r = s.vocabulary(c,4).revision(c)!
        s.dialogue(r)
        for turn in r.turns {
            s.reply(c,c.entry(turn.answer).text)
            s.nextReply()
        }
        let next = s.vocabulary(c,4).revision(c)!
        precondition(Set(next.turns.map(\.answer)).isDisjoint(with: r.turns.map(\.answer)))
        precondition(s.progress == scheduled && s.due(c,4).count == 10)
    }

    static func checkRhythm(_ c: Course) {
        precondition(c.vowelFocus.count == 11 && c.vowelFocus.filter { $0.holdMs != nil }.count == 10)
        let early = (0..<12).map { $0 < 4 ? 100 : 25 }
        let late = Array(early.reversed())
        let gap = (0..<12).map { (4...7).contains($0) ? 5 : 95 }
        func report(_ bars: [Int]) -> SoundReport {
            SoundReport(durationMs: 1200,levels: bars,vowel: nil,warning: nil)
        }
        let sample = Practice(startMs: 0,endMs: 1200,durationMs: 1200,levels: early)
        let end = Practice(startMs: 0,endMs: 1200,durationMs: 1200,levels: late)
        precondition(report(late).rhythm(sample)!.contains("later"))
        precondition(report(early).rhythm(end)!.contains("earlier"))
        precondition(report(early).rhythm(sample)!.contains("similar"))
        precondition(report(gap).rhythm(sample)!.contains("longer quiet"))
        let invalid = VoiceLab.analyse([Float](repeating: .nan,count: 8000),rate: 8000,listenForVowel: false,focusWord: true)
        precondition(invalid.rhythm(sample) == nil && invalid.vowelAdvice(c.vowelFocus[0]) == nil)
    }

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
        precondition(c.expanded.count == 21 && c.expanded.filter { $0.sample != nil }.count == 19)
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
                if index == 2 && period == 68 {
                    let i = c.vowelFocus.first { $0.id == "CCE_14" }!
                    let a = c.vowelFocus.first { $0.vowel == "a" }!
                    var word = VoiceLab.analyse(signal,rate: 8000,listenForVowel: false,focusWord: true)
                    precondition(word.vowel == "i" && (740...820).contains(word.holdMs!))
                    precondition(word.vowelAdvice(i)!.contains("shorter"))
                    precondition(word.vowelAdvice(a)!.contains("Listen for a"))
                    word.holdMs = 140
                    precondition(word.vowelAdvice(i)!.contains("longer"))
                    word.holdMs = nil
                    precondition(word.vowelAdvice(i)!.contains("No stable"))
                }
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
        try checkRevision(c)
        try checkTutor(c)
        try checkExpeditions(c)
        checkRhythm(c)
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
        precondition(terms.count == 1161 && terms.lookup("", "Film").count == 772)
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

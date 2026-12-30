import SwiftUI

struct TutorPage: Identifiable, Equatable {
    let mode: String
    var id: String { mode }
}

struct TutorView: View {
    let course: Course
    @Binding var study: Study
    @ObservedObject var voice: Pronunciation
    @State private var mode: String
    init(course: Course, study: Binding<Study>, voice: Pronunciation, mode: String) {
        self.course = course
        _study = study
        self.voice = voice
        _mode = State(initialValue: mode)
    }
    @Environment(\.dismiss) private var dismiss
    @State private var today = dayNumber()
    @FocusState private var typing: Bool
    private var coach: Coach { study.coaching }
    private var current: Chat? { coach.active.flatMap { $0.finished(course) ? nil : $0 } }
    private var trip: String? { mode.hasPrefix("trip/") ? String(mode.dropFirst(5)) : nil }
    private var location: String {
        if mode == "plan" { return "plan\(coach.plan?.index ?? 0)" }
        if mode == "chat" || trip != nil { return mode + "/\(coach.chat(trip)?.node ?? 0)" }
        return mode
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 16) {
                HStack {
                    if trip != nil { Button("Expeditions") { mode = "trips" } }
                    else if mode != "hub" { Button("Daily overview") { mode = "hub" } }
                    Spacer()
                    Button("Save and close") { dismiss() }
                }.frame(minHeight: 44)
                switch mode {
                case "hub": dashboard(study.dailyPlan(course,today))
                case "topics": topics
                case "trips": expeditions
                case "plan": drill
                case "chat":
                    if let chat = coach.active { conversation(chat) }
                default:
                    if let trip, let chat = coach.trails.games[trip] { conversation(chat) }
                    else if let i = Int(mode), coach.history.indices.contains(i) { conversation(coach.history[i]) }
                }
            }.padding(22).frame(maxWidth: 660)
        }
        .id(location)
        .onChange(of: location) { _ in typing = false; voice.leave() }
        .onReceive(Timer.publish(every: 30,on: .main,in: .common).autoconnect()) { _ in today = dayNumber() }
        .scrollDismissesKeyboard(.interactively)
        .tint(sand)
    }

    @ViewBuilder private func dashboard(_ plan: Plan) -> some View {
        Text("Daily plan").heading()
        Text("\(coach.currentStreak(today)) day streak   ·   best \(coach.best)   ·   \(coach.days) days complete").foregroundColor(sand)
        VStack(alignment: .leading,spacing: 12) {
            if plan.day > today { Text("Check your calendar. Your last plan is dated later than today.") }
            else if plan.cards.isEmpty { Text("All caught up. Check back tomorrow.") }
            else if plan.current == nil {
                Text("\(plan.score) / \(plan.cards.count) from memory").heading()
                Text("Plan complete. Your next plan opens tomorrow.")
            } else {
                Text("\(plan.answers.count) of \(plan.cards.count) checked")
                ProgressView(value: Double(plan.answers.count),total: Double(plan.cards.count))
                Text(reasons(plan)).foregroundColor(.secondary)
                Action(coach.plan?.day == today ? "Resume plan" : "Start plan") {
                    study.coaching.plan = plan
                    mode = "plan"
                }
            }
        }.card()
        if let current {
            Button("Resume · \(current.topic(course).title)") { mode = "chat" }.buttonStyle(.bordered)
        } else {
            Button("Conversation tutor") { mode = "topics" }.buttonStyle(.bordered)
        }
        Button("Expeditions") { mode = "trips" }.buttonStyle(.bordered)
        stats
        if !coach.history.isEmpty {
            Text("Recent conversations · last 10").foregroundColor(sand)
            ForEach(coach.history.indices,id: \.self) { i in
                let chat = coach.history[i]
                Button("\(i+1) · \(chat.topic(course).title) · \(chat.summary)") { mode = String(i) }
                    .buttonStyle(.bordered)
            }
        }
    }

    private func reasons(_ plan: Plan) -> String {
        let groups = Dictionary(grouping: plan.cards,by: \.reason)
        return groups.keys.sorted().map { "\(groups[$0]!.count) \($0.lowercased())" }.joined(separator: "  ·  ")
    }

    private var stats: some View {
        VStack(alignment: .leading,spacing: 12) {
            Text("Retention · daily plan").foregroundColor(sand)
            if coach.returns == 0 { Text("Measured when a card returns on a later day.") }
            else { Text("\(100*coach.retained/coach.returns)%   ·   \(coach.retained) of \(coach.returns) returns recalled unaided") }
            Text("A miss or reveal schedules another try tomorrow. Unaided recall spaces reviews up to 30 days apart. Lesson dates stay separate.").foregroundColor(.secondary)
            let weak = course.items.filter { coach.needsWork($0) }
            if !weak.isEmpty {
                Text("Needs practice · \(weak.count)").foregroundColor(sand)
                Text(weak.prefix(5).map(\.meaning).joined(separator: "  ·  "))
            }
            Text("Achievements").foregroundColor(sand)
            Text(coach.awards.isEmpty ? "Complete a plan or finish a conversation to earn your first." : coach.awards.joined(separator: "  ·  "))
        }.card()
    }

    @ViewBuilder private var drill: some View {
        if let plan = coach.plan, plan.day == today, let card = plan.current {
            let e = course.entry(card.id)
            Text("\(plan.index+1) / \(plan.cards.count)   ·   \(card.reason)").foregroundColor(sand)
            Text(e.meaning).heading()
            if plan.showing {
                Text(plan.answers.last == true ? "Recalled" : "Practise again tomorrow").foregroundColor(sand)
                if !plan.draft.isEmpty { Text("Your answer · \(plan.draft)") }
                VStack(alignment: .leading,spacing: 12) {
                    line(e)
                    Text(e.usage).foregroundColor(.secondary)
                }.card()
                let end = plan.answers.count == plan.cards.count
                Action(end ? "View results" : "Next card") {
                    study.coaching.advancePlan()
                    if end { mode = "hub" }
                }
            } else {
                input(Binding(get: { coach.plan?.draft ?? "" },set: { study.coaching.plan?.draft = String($0.prefix(160)) }))
                Action("Check recall") {
                    typing = false
                    study.coaching.grade(course,dayNumber(),plan.draft)
                }.disabled(plan.draft.allSatisfy(\.isWhitespace))
                Button("Reveal and review tomorrow") {
                    typing = false
                    study.coaching.grade(course,dayNumber(),plan.draft,reveal: true)
                }.buttonStyle(.bordered)
            }
        } else { Text("Open the overview for today’s plan.") }
    }

    @ViewBuilder private var topics: some View {
        Text("Conversation tutor").heading()
        Text("Type or speak a reply. Your choices shape the next turn. Each scene uses documented lines.").foregroundColor(.secondary)
        if let current {
            Button("Resume · \(current.topic(course).title)") { mode = "chat" }.buttonStyle(.bordered)
        } else {
            ForEach(course.tutor) { scene in
                VStack(alignment: .leading,spacing: 10) {
                    Button(scene.title) {
                        study.coaching.start(course,scene.id)
                        mode = "chat"
                    }.buttonStyle(.bordered)
                    Text(scene.setting).foregroundColor(.secondary)
                }.card()
            }
        }
    }

    @ViewBuilder private var expeditions: some View {
        Text("Expeditions").heading()
        let count = course.expeditions.reduce(0) { $0 + $1.goalCount }
        Text("\(coach.trails.outcomes.count) / \(count) endings").foregroundColor(sand)
        Text("Take a role and make decisions over five or six turns. Each expedition remembers where you stopped.").foregroundColor(.secondary)
        ForEach(course.expeditions) { scene in
            tripCard(scene)
        }
    }

    private func tripCard(_ scene: TutorScene) -> some View {
        let game = coach.trails.games[scene.id]
        let verb = game == nil ? "Start" : game?.finished(course) == true ? "Replay" : "Resume"
        return VStack(alignment: .leading,spacing: 12) {
            Text("\(scene.role ?? "") · \(coach.trails.reached(scene.id)) / \(scene.goalCount) endings").foregroundColor(sand)
            Text(scene.title).heading()
            Text(scene.setting).foregroundColor(.secondary)
            if let game { Text(game.prompt(course).stage ?? "").foregroundColor(sand) }
            Button(verb + " · " + scene.title) {
                study.coaching.startTrip(course,scene.id)
                mode = "trip/" + scene.id
            }.buttonStyle(.bordered)
        }.card()
    }

    @ViewBuilder private func conversation(_ chat: Chat) -> some View {
        let scene = chat.topic(course), node = chat.prompt(course), done = chat.finished(course)
        Text(scene.title).heading()
        if let role = scene.role, let stage = node.stage {
            Dunes(stops: scene.length,reached: chat.turns.count,theme: scene.id)
            Text("\(role)   /   \(stage)   ·   \(chat.turns.count) / \(scene.length)").foregroundColor(sand)
        }
        Text(scene.setting).foregroundColor(.secondary)
        if done { Text(chat.summary).foregroundColor(sand) }
        VStack(alignment: .leading,spacing: 10) {
            Text(done ? "Closing line" : "Partner · turn \(chat.turns.count+1)").foregroundColor(sand)
            line(course.entry(node.partner))
        }.card()
        Text(node.cue)
        if !done {
            if chat.speaking == true { spokenReply(chat,node) }
            else { answer(chat,node) }
        }
        else if scene.role != nil { Button("More expeditions") { mode = "trips" }.buttonStyle(.bordered) }
        else if current == nil { Button("Choose a scene") { mode = "topics" }.buttonStyle(.bordered) }
        if !chat.turns.isEmpty { Text("Transcript").foregroundColor(sand) }
        ForEach(chat.turns,id: \.node) { turn in
            let prior = scene.nodes[turn.node]
            VStack(alignment: .leading,spacing: 10) {
                Text(prior.stage ?? "Partner").foregroundColor(sand)
                line(course.entry(prior.partner))
                Text(turn.spoken == true ? "You · spoken · self-reviewed" : turn.assisted ? "You · with help" : "You · unaided").foregroundColor(sand)
                line(course.entry(turn.answer))
                Text(prior.why).foregroundColor(.secondary)
            }.card()
        }
    }

    @ViewBuilder private func answer(_ chat: Chat, _ node: TutorNode) -> some View {
        Button("Speak reply") {
            typing = false
            voice.leave()
            var next = chat
            next.speaking = true
            study.coaching.store(next)
        }.buttonStyle(.bordered)
        input(Binding(get: { coach.chat(trip)?.draft ?? "" },set: { text in
            guard var live = coach.chat(trip), live.node == chat.node, live.speaking != true else { return }
            live.draft = String(text.prefix(160))
            study.coaching.store(live)
        }))
        if let feedback = chat.feedback { Text(feedback).foregroundColor(sand) }
        Action("Send reply") {
            typing = false
            study.coaching.reply(course,chat.draft,trip: trip)
        }.disabled(chat.draft.allSatisfy(\.isWhitespace))
        if chat.hint {
            Text(node.why).foregroundColor(.secondary)
            ForEach(node.picks,id: \.answer) { pick in
                let e = course.entry(pick.answer)
                Button("\(e.text)  ·  \(e.meaning)") { study.coaching.reply(course,e.text,trip: trip) }.buttonStyle(.bordered)
                    .accessibilityIdentifier("tutorReply-" + e.id)
            }
        } else {
            Button("Show replies · with help") {
                typing = false
                var next = chat
                next.hint = true
                study.coaching.store(next)
            }.buttonStyle(.bordered)
        }
    }

    @ViewBuilder private func spokenReply(_ chat: Chat, _ node: TutorNode) -> some View {
        if let intent = chat.intent, node.picks.contains(where: { $0.answer == intent }) {
            recording(chat,course.entry(intent))
            if node.picks.count > 1 {
                Button("Change reply") { clearChoice(chat,speaking: true) }.buttonStyle(.bordered)
            }
        } else {
            Text("What do you want to say?").foregroundColor(sand)
            Text("Choose the meaning, then record and compare. You decide when to continue. Speech is ungraded.").foregroundColor(.secondary)
            ForEach(node.picks,id: \.answer) { pick in
                Button(course.entry(pick.answer).meaning) {
                    voice.leave()
                    var next = chat
                    next.select(course,pick.answer)
                    study.coaching.store(next)
                }.buttonStyle(.bordered).accessibilityIdentifier("intent-" + pick.answer)
            }
        }
        Button("Type instead") { clearChoice(chat,speaking: false) }.buttonStyle(.bordered)
    }

    private func clearChoice(_ chat: Chat, speaking: Bool) {
        voice.leave()
        var next = chat
        next.intent = nil
        next.speaking = speaking
        study.coaching.store(next)
    }

    @ViewBuilder private func recording(_ chat: Chat, _ e: Entry) -> some View {
        if let sample = course.practice[e.id] {
            VStack(alignment: .leading,spacing: 12) {
                Text(voice.saved.contains(e.id) ? "Your line · offline" : "Your line · online example").foregroundColor(sand)
                line(e)
                Text(e.stress).foregroundColor(.secondary)
                PracticeRecorder(voice: voice,study: $study,id: e.id,sample: sample,sound: nil,
                                 focus: course.vowelFocus.first { $0.id == e.id },
                                 timing: course.timingFocus.first { $0.id == e.id })
                if let warning = voice.warning { Text(warning).foregroundColor(sand) }
                if voice.failed == myVoice { Text("Couldn’t play your take. Please record again.").foregroundColor(sand) }
                Text("One private take, up to 12 seconds. Leaving this turn or the app clears it.").font(.footnote)
                if voice.take != nil && !voice.recording {
                    Text("Listen back. Confirm the line you practised or record it again. Your take will be deleted.").foregroundColor(.secondary)
                    Action("Confirm my reply") {
                        study.coaching.confirm(course,chat,recorded: voice.take != nil && !voice.recording)
                        voice.leave()
                    }
                }
            }.card()
        }
    }

    private func input(_ value: Binding<String>) -> some View {
        TextField("Write in Chakobsa",text: value)
            .focused($typing).textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
    }
    @ViewBuilder private func line(_ e: Entry) -> some View {
        Text(e.text).font(.title2).foregroundColor(sand)
        Text(e.meaning)
        if !e.isGrammar { Listen(voice: voice,id: e.id,sample: course.practice[e.id]) }
        if let url = URL(string: e.source(course)) { Link(e.credits(course)+" ↗",destination: url).font(.caption) }
    }
}

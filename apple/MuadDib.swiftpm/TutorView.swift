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
    private var location: String {
        if mode == "plan" { return "plan\(coach.plan?.index ?? 0)" }
        if mode == "chat" { return "chat\(coach.active?.node ?? 0)" }
        return mode
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 16) {
                HStack {
                    if mode != "hub" { Button("Daily overview") { mode = "hub" } }
                    Spacer()
                    Button("Save and close") { dismiss() }
                }.frame(minHeight: 44)
                switch mode {
                case "hub": dashboard(study.dailyPlan(course,today))
                case "topics": topics
                case "plan": drill
                case "chat":
                    if let chat = coach.active { conversation(chat) }
                default:
                    if let i = Int(mode), coach.history.indices.contains(i) { conversation(coach.history[i]) }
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
        stats
        if !coach.history.isEmpty {
            Text("Recent conversations · last 10").foregroundColor(sand)
            ForEach(coach.history.indices,id: \.self) { i in
                let chat = coach.history[i]
                Button("\(i+1) · \(chat.topic(course).title) · \(score(chat))") { mode = String(i) }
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
        Text("Choose a situation and type a reply. Your words decide the next turn. These are practice scenes using documented lines.").foregroundColor(.secondary)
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

    private func score(_ chat: Chat) -> String {
        "\(chat.turns.filter { !$0.assisted }.count) / \(chat.turns.count) unaided"
    }

    @ViewBuilder private func conversation(_ chat: Chat) -> some View {
        let scene = chat.topic(course), node = chat.prompt(course), done = chat.finished(course)
        Text(scene.title).heading()
        Text(scene.setting).foregroundColor(.secondary)
        if done { Text(score(chat)).foregroundColor(sand) }
        VStack(alignment: .leading,spacing: 10) {
            Text(done ? "Closing line" : "Partner · turn \(chat.turns.count+1)").foregroundColor(sand)
            line(course.entry(node.partner))
        }.card()
        Text(node.cue)
        if !done { answer(chat,node) }
        else if current == nil { Button("Choose a scene") { mode = "topics" }.buttonStyle(.bordered) }
        if !chat.turns.isEmpty { Text("Transcript").foregroundColor(sand) }
        ForEach(chat.turns,id: \.node) { turn in
            let prior = scene.nodes[turn.node]
            VStack(alignment: .leading,spacing: 10) {
                Text("Partner").foregroundColor(sand)
                line(course.entry(prior.partner))
                Text(turn.assisted ? "You · with help" : "You · unaided").foregroundColor(sand)
                line(course.entry(turn.answer))
                Text(prior.why).foregroundColor(.secondary)
            }.card()
        }
    }

    @ViewBuilder private func answer(_ chat: Chat, _ node: TutorNode) -> some View {
        input(Binding(get: { coach.active?.draft ?? "" },set: { study.coaching.active?.draft = String($0.prefix(160)) }))
        if let feedback = chat.feedback { Text(feedback).foregroundColor(sand) }
        Action("Send reply") {
            typing = false
            study.coaching.reply(course,chat.draft)
        }.disabled(chat.draft.allSatisfy(\.isWhitespace))
        if chat.hint {
            Text(node.why).foregroundColor(.secondary)
            ForEach(node.picks,id: \.answer) { pick in
                let e = course.entry(pick.answer)
                Button("\(e.text)  ·  \(e.meaning)") { study.coaching.reply(course,e.text) }.buttonStyle(.bordered)
                    .accessibilityIdentifier("tutorReply-" + e.id)
            }
        } else {
            Button("Show replies · with help") {
                typing = false
                study.coaching.active?.hint = true
            }.buttonStyle(.bordered)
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

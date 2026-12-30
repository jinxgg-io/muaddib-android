import SwiftUI
import CoreText

@main
struct MuadDibApp: App {
    private let course: Course? = {
        #if SWIFT_PACKAGE
        let assets = Bundle.module
        #else
        let assets = Bundle.main
        #endif
        if let font = assets.url(forResource: "SandsDisplay", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        guard let url = assets.url(forResource: "course", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? Course.load(data)
    }()
    var body: some Scene {
        WindowGroup {
            if let course {
                Guide(course: course).preferredColorScheme(.dark)
            } else {
                Text("The study pack could not be loaded. Open the complete MuadDib.swiftpm package.")
            }
        }
    }
}

let sand = Color(red: 1, green: 0.81, blue: 0.59)
private let night = Color(red: 0.08, green: 0.08, blue: 0.13)
private let panel = Color(red: 0.15, green: 0.15, blue: 0.22)
private let storageKey = "io.jinxgg.study.session.v1"

struct Dunes: View {
    var stops = 0
    var reached = 0
    var theme = ""
    private var sky: Color {
        switch theme {
        case "patrol": return .indigo
        case "survival": return .brown
        case "water-share": return .teal
        case "council-fire": return .red
        case "worm": return Color(red: 0.75,green: 0.40,blue: 0.12)
        default: return .orange
        }
    }
    private func trail(_ g: inout GraphicsContext, _ size: CGSize) {
        guard stops > 0 else { return }
        var previous: CGPoint?
        for i in 0...stops {
            let x = size.width * (0.08 + 0.84 * CGFloat(i) / CGFloat(stops))
            let y = size.height * (i.isMultiple(of: 2) ? 0.80 : 0.69)
            let p = CGPoint(x: x, y: y)
            if let previous {
                var segment = Path()
                segment.move(to: previous)
                segment.addLine(to: p)
                g.stroke(segment,with: .color(i <= reached ? Color.mint : Color.white.opacity(0.45)),lineWidth: 2)
            }
            previous = p
        }
        for i in 0...stops {
            let x = size.width * (0.08 + 0.84 * CGFloat(i) / CGFloat(stops))
            let y = size.height * (i.isMultiple(of: 2) ? 0.80 : 0.69)
            let r: CGFloat = i == reached ? 6 : 3
            let dot = CGRect(x: x-r,y: y-r,width: 2*r,height: 2*r)
            g.fill(Path(ellipseIn: dot.insetBy(dx: -3,dy: -3)),with: .color(night))
            g.fill(Path(ellipseIn: dot),with: .color(i <= reached ? Color.mint : Color.white))
        }
    }
    var body: some View {
        Canvas { g, size in
            let w = size.width, h = size.height
            g.fill(Path(ellipseIn: CGRect(x: w*0.72-h*0.23, y: h*0.22,
                                         width: h*0.5, height: h*0.5)), with: .color(sand))
            let stars: [CGPoint] = [
                .init(x: 0.1, y: 0.4), .init(x: 0.19, y: 0.25), .init(x: 0.25, y: 0.31),
                .init(x: 0.27, y: 0.11), .init(x: 0.33, y: 0.18), .init(x: 0.32, y: 0.35),
                .init(x: 0.39, y: 0.4), .init(x: 0.22, y: 0.45)
            ]
            var constellation = Path()
            for (i,p) in stars.enumerated() {
                let v = CGPoint(x: p.x*w, y: p.y*h)
                if i == 0 { constellation.move(to: v) } else { constellation.addLine(to: v) }
                g.fill(Path(ellipseIn: CGRect(x: v.x-2, y: v.y-2, width: 4, height: 4)), with: .color(.white))
            }
            constellation.closeSubpath()
            g.stroke(constellation, with: .color(.white.opacity(0.55)), lineWidth: 1)
            let ridges: [(CGFloat,CGFloat,CGFloat,CGFloat,Color)] = [
                (0.63,0.22,1.08,0.51,Color(red: 0.87, green: 0.58, blue: 0.41)),
                (0.52,1.17,0.36,0.69,Color(red: 0.61, green: 0.34, blue: 0.31)),
                (0.94,0.33,1.25,0.65,Color(red: 0.29, green: 0.20, blue: 0.28)),
                (0.74,1.19,0.89,0.83,panel)
            ]
            for (start, a, b, end, color) in ridges {
                var dune = Path()
                dune.move(to: .init(x: 0,y: h*start))
                dune.addCurve(to: .init(x: w,y: h*end), control1: .init(x: w*0.37,y: h*a),
                              control2: .init(x: w*0.62,y: h*b))
                dune.addLine(to: .init(x: w,y: h))
                dune.addLine(to: .init(x: 0,y: h))
                dune.closeSubpath()
                g.fill(dune,with: .color(color))
            }
            trail(&g,size)
        }
        .frame(height: stops > 0 ? 116 : 155)
        .background(LinearGradient(colors: [Color.indigo.opacity(0.48), sky.opacity(0.85)],
                                   startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .accessibilityHidden(true)
    }
}

struct Action: View {
    let title: String
    let perform: () -> Void
    init(_ title: String, _ perform: @escaping () -> Void) {
        self.title = title
        self.perform = perform
    }
    var body: some View {
        Button(action: perform) {
            Text(title).bold().frame(maxWidth: .infinity, minHeight: 40)
        }.buttonStyle(.borderedProminent).tint(sand).foregroundColor(night)
    }
}

extension View {
    func card() -> some View {
        self.frame(maxWidth: .infinity, alignment: .leading).padding(20)
            .background(panel, in: RoundedRectangle(cornerRadius: 20))
    }
    func heading() -> some View {
        self.font(.system(.largeTitle, design: .serif))
    }
}

struct Guide: View {
    let course: Course
    @State private var state: Study
    @StateObject private var voice: Pronunciation
    @State private var phrase = 0
    @State private var wordID: String?
    @State private var speakRequest = UUID()
    @State private var tab = 0
    @State private var source: Entry?
    @State private var explore = false
    @State private var tutor: TutorPage?
    @State private var talk = false
    @State private var showStats = false
    @State private var reviewCollection = "All"
    @State private var reviewVolume = 0
    @State private var track = tracks[0]
    @State private var buildForms = false
    @State private var reviewFamily: String?
    @State private var bookmarked = false
    @State private var flipped = false
    @State private var card = 0
    @State private var day = dayNumber()
    @State private var pending: Int?
    @Environment(\.scenePhase) private var phase

    init(course: Course) {
        self.course = course
        _voice = StateObject(wrappedValue: Pronunciation(course: course))
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(Study.self, from: data) {
            _state = State(initialValue: saved)
        } else {
            var first = Study()
            first.start(course, 0)
            _state = State(initialValue: first)
        }
    }

    func speak(_ e: Entry) {
        guard let i = course.spoken.firstIndex(where: { $0.id == e.id }) else { return }
        speakRequest = UUID()
        wordID = nil
        phrase = i
        tab = 4
    }

    var session: Session { state.session }
    var title: String { session.lesson < 0 ? "Daily review" : course.lessons[session.lesson].title }
    var due: Int { state.due(course,day).count }
    var nextDate: String {
        guard let next = state.nextDue else { return "Your first review appears after a question." }
        let date = Calendar.current.date(byAdding: .day, value: next - day, to: Date()) ?? Date()
        return "Next review · " + date.formatted(date: .abbreviated, time: .omitted)
    }
    func begin(_ n: Int) {
        day = dayNumber()
        state.start(course,n,day)
        pending = nil
        tab = 0
    }
    func open(_ n: Int) {
        if session.step != nil && session.lesson == n { tab = 0 }
        else if session.step != nil && (session.index > 0 || !session.draft.isEmpty || session.correct != nil) {
            pending = n
        } else { begin(n) }
    }

    var body: some View {
        TabView(selection: $tab) {
            page { today }.id("\(session.lesson)-\(session.index)")
                .tabItem { Label("Today",systemImage: "sun.max") }.tag(0)
            page { learn }.tabItem { Label("Learn",systemImage: "map") }.tag(1)
            page { Speaking(course: course, voice: voice, index: $phrase, initialWord: wordID, study: $state).id(speakRequest) }
                .tabItem { Label("Speak", systemImage: "waveform") }.tag(4)
            page { review }.tabItem { Label("Review",systemImage: "arrow.clockwise") }.tag(2)
            page { dictionary }.tabItem { Label("Dictionary",systemImage: "book") }.tag(3)
        }
        .tint(sand)
        .onChange(of: phase) { value in
            if value != .active { voice.leave() }
            day = dayNumber()
        }
        .onChange(of: tab) { _ in voice.leave(); day = dayNumber() }
        .onChange(of: explore) { _ in voice.leave() }
        .onChange(of: session.index) { _ in voice.leave() }
        .onChange(of: state) { snapshot in
            if let data = try? JSONEncoder().encode(snapshot) { UserDefaults.standard.set(data, forKey: storageKey) }
        }
        .sheet(item: $source) { e in
            VStack(alignment: .leading,spacing: 20) {
                Text(e.text).heading()
                Text(course.category).foregroundColor(sand)
                Text(e.credits(course))
                if !e.isGrammar && e.page != nil {
                    Text("Production recording · screen use unchecked").foregroundColor(.secondary)
                }
                Text("\(e.id) · revision \(e.revision)")
                Link("Open reference PDF ↗",destination: URL(string: e.source(course))!)
                Action("Close") { source = nil }
            }.padding(28).presentationDetents([.medium,.large])
        }
        .sheet(isPresented: $explore) { article }
        .sheet(item: $tutor) { page in
            TutorView(course: course, study: $state, voice: voice, mode: page.mode)
        }
        .onChange(of: tutor) { _ in voice.leave() }
        .sheet(isPresented: $talk) {
            Conversations(course: course, study: $state, voice: voice, today: day, showStats: $showStats) { id,asWord in
                talk = false
                if asWord || id.hasPrefix("ref_") {
                    speakRequest = UUID()
                    wordID = id
                    tab = 4
                } else { speak(course.entry(id)) }
            }
        }
        .onChange(of: talk) { _ in voice.leave() }
        .alert("Switch sessions?", isPresented: Binding(get: { pending != nil },
            set: { if !$0 { pending = nil } }), presenting: pending) { n in
                Button("Switch") { begin(n) }
                Button("Cancel", role: .cancel) {}
            } message: { _ in Text("Recorded answers stay saved. This replaces the unfinished question queue.") }
    }

    func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 18) {
                HStack {
                    Text("MUAD’DIB").font(.custom("SandsDisplay-Regular", size: 21, relativeTo: .title3)).tracking(1.5).lineLimit(1).minimumScaleFactor(0.65).foregroundColor(sand)
                    Spacer()
                    Button("Explore ↗") { explore = true }.frame(minHeight: 48)
                }
                content()
            }.padding(22).frame(maxWidth: 660)
        }.frame(maxWidth: .infinity).background(night.ignoresSafeArea())
    }

    @ViewBuilder var today: some View {
        Button("Daily plan") { tutor = TutorPage(mode: "hub") }.buttonStyle(.bordered)
        if let s = session.step {
            let e = course.entry(s.id)
            if session.index == 0 && s.kind == "show" { Dunes() }
            Text("\(title)   ·   \(session.index+1) / \(session.steps.count)").foregroundColor(sand)
            ProgressView(value: Double(session.index+1),total: Double(session.steps.count))
            if s.kind == "show" {
                Text(e.usage).font(.title3)
                VStack(alignment: .leading,spacing: 10) {
                    Text(e.text).heading()
                    Text(e.meaning).font(.title2).foregroundColor(sand)
                    if e.isGrammar { Text("Grammar · written practice").foregroundColor(sand) } else {
                        Text(e.stress).font(.title3)
                        Text("Capitals mark stress. Listen, then repeat aloud.").foregroundColor(.secondary)
                        Listen(voice: voice, id: e.id)
                        Text(voice.saved.contains(e.id) ? "Saved for offline listening" : "Online · Save all audio in Speak")
                            .font(.caption).foregroundColor(.secondary)
                        Button("Practise speaking") { speak(e) }.frame(minHeight: 44)
                    }
                }.card()
            } else { exercise(s,e) }
            if s.kind == "show" || session.correct != nil {
                Action(session.index+1 == session.steps.count ? "Finish" : "Continue") { state.advance() }
                Button("Source · " + e.id) { source = e }.frame(minHeight: 48)
            }
        } else if due > 0 {
            Dunes()
            Text("WELCOME BACK").font(.custom("SandsDisplay-Regular", size: 24, relativeTo: .title2)).tracking(1)
            Text("Start with what you remember. You can revisit your cards afterwards.")
            Action("Review due skills") { open(-1) }
        } else {
            Dunes()
            Text("Session complete").foregroundColor(sand)
            Text(title).heading()
            let recalls = session.first.filter { key, _ in typedKinds.contains { key.hasSuffix("/" + $0) } }
            if recalls.isEmpty {
                Text("\(session.first.values.filter { $0 }.count) of \(session.first.count) correct on the first try.")
            } else {
                Text("\(recalls.values.filter { $0 }.count) of \(recalls.count) typed from memory on the first try.")
            }
            ForEach(course.items.filter { e in session.steps.contains { $0.id == e.id } }) { e in
                Text(e.text + " · " + e.meaning)
            }
            Text(nextDate)
            if let n = course.lessons.indices.first(where: { !state.completed.contains($0) }) {
                Action(course.lessons[n].title) { open(n) }
            }
            if session.lesson >= 0 { Action("Practise again") { open(session.lesson) } }
            Button("Explore film dialogue") { explore = true }
        }
    }

    @ViewBuilder func exercise(_ s: Step, _ e: Entry) -> some View {
        if s.kind == "read" || s.kind == "stress" { Text(e.text).heading() }
        if let instruction = s.instruction(e) {
            Text(instruction).foregroundColor(sand)
        }
        Text(s.question(e)).font(.title2)
        if s.kind == "gap" && session.correct == nil {
            Text(s.gap(e)).heading().card()
        }
        if let ok = session.correct {
            VStack(alignment: .leading,spacing: 12) {
                Text(ok ? (session.hinted ? "Correct with a hint" : "Correct") : "Try this one again later")
                    .foregroundColor(ok ? Color.mint : sand)
                if !ok { Text("Your answer · " + (session.draft.isEmpty ? "Skipped" : session.draft)) }
                if s.kind == "gap" { Text("Missing word · " + s.answer(e)).foregroundColor(sand) }
                Text(e.text).heading()
                Text(e.isGrammar ? e.meaning : e.meaning + " · " + e.stress)
                Text(e.usage)
                if !e.isGrammar { Listen(voice: voice, id: e.id) }
            }.card()
        } else if s.isBank {
            sentence(s.options ?? [], needed: s.words(e).count)
        } else if s.isTyped {
            TextField("Type in Chakobsa",text: $state.session.draft)
                .textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
            Action("Check") {
                let answer = session.draft
                state.submit(course,answer)
            }.disabled(normalized(session.draft).isEmpty)
            HStack {
                if session.hinted { Text("Starts with " + String(e.text.prefix(1)) + "…") }
                else { Button("Hint") { state.session.hinted = true } }
                Spacer()
                Button("Show me") { state.submit(course,"") }
            }.frame(minHeight: 48)
        } else {
            ForEach(s.options ?? [], id: \.self) { option in
                Button { state.submit(course,option) } label: {
                    Text(option).frame(maxWidth: .infinity,minHeight: 42)
                }.buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder func sentence(_ words: [String], needed: Int) -> some View {
        let chosen = session.draft.split(separator: " ").map(String.init)
        if needed == words.count { Text("Build the sentence").foregroundColor(sand) }
        VStack(alignment: .leading) {
            Text(session.draft.isEmpty ? "Tap the words in order" : session.draft).font(.title3)
            HStack {
                Button("Undo") { state.session.draft = chosen.dropLast().joined(separator: " ") }
                Button("Clear words") { state.session.draft = "" }
                Spacer()
                Text("\(chosen.count) / \(needed)").foregroundColor(.secondary)
            }.disabled(chosen.isEmpty).frame(minHeight: 44)
        }.card()
        if chosen.count < needed {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 132))], spacing: 10) {
                ForEach(words.filter { !chosen.contains($0) }, id: \.self) { word in
                    Button { state.session.draft = (chosen + [word]).joined(separator: " ") } label: {
                        Text(word).frame(maxWidth: .infinity,minHeight: 42)
                    }.buttonStyle(.bordered)
                }
            }
        }
        Action("Check order") {
            let answer = session.draft
            state.submit(course, answer)
        }.disabled(chosen.count != needed)
    }

    private var lessonIndices: [Int] {
        course.lessons.indices.filter { index in
            let lesson = course.lessons[index]
            guard (lesson.track ?? "Foundations") == track else { return false }
            return track != "Build" || (lesson.steps.first?.kind == "transform") == buildForms
        }
    }

    @ViewBuilder var learn: some View {
        Dunes()
        Text("YOUR PATH").font(.custom("SandsDisplay-Regular", size: 24, relativeTo: .title2)).tracking(1)
        HStack {
            Button("Expeditions") { tutor = TutorPage(mode: "trips") }
            Button("Conversation tutor") { tutor = TutorPage(mode: "topics") }
            Button("Conversations") { showStats = false; talk = true }
        }.buttonStyle(.bordered)
        Picker("Track", selection: $track) {
            ForEach(tracks, id: \.self) { name in Text(name).tag(name) }
        }.pickerStyle(.segmented)
        if track == "Grammar" {
            Text("Compare the forms, then practise from memory. These lessons use written examples.")
        } else if track == "Dialogue" {
            Text("Practise production dialogue and rebuild sentences one word at a time.")
        }
        if track == "Build" {
            Picker("Practice", selection: $buildForms) {
                Text("Sentences").tag(false)
                Text("Forms").tag(true)
            }.pickerStyle(.segmented)
            Text(buildForms
                ? "Change the form to fit the new role. Then recall the spelling without choices."
                : "Fill the gap, build with one spare word, then translate from memory.")
                .foregroundColor(.secondary)
        }
        ForEach(lessonIndices,id: \.self) { i in
            let l = course.lessons[i]
            VStack(alignment: .leading,spacing: 14) {
                Text(String(format: "%02d · ", i+1) + (state.completed.contains(i) ? "Complete" : "Encounter")).foregroundColor(sand)
                Text(l.title).font(.title)
                Text(l.goal)
                if let forms = l.table {
                    DisclosureGroup(track == "Build" ? "Preview examples" : "Compare forms") {
                        ForEach(forms, id: \.self) { form in
                            Text(form).frame(maxWidth: .infinity,alignment: .leading).padding(.vertical,4)
                        }
                    }
                }
                Action(session.lesson == i && session.step != nil ? "Continue" : "Start") { open(i) }
            }.card()
        }
    }

    @ViewBuilder var review: some View {
        Text("REVIEW").font(.custom("SandsDisplay-Regular", size: 24, relativeTo: .title2)).tracking(1)
        Text("\(due) skills due · " + nextDate)
        if session.lesson == -1 && session.step != nil { Action("Resume review") { tab = 0 } }
        else if due > 0 { Action("Start review") { open(-1) } }
        Button("Vocabulary mastery") { showStats = true; talk = true }.buttonStyle(.bordered)
        Text("Flashcards").font(.title2)
        Toggle("Bookmarks only",isOn: $bookmarked).onChange(of: bookmarked) { _ in card = 0; flipped = false }
        CollectionPicker(selected: $reviewCollection)
            .onChange(of: reviewCollection) { _ in card = 0; flipped = false }
        let book = reviewCollection == "Books" ? course.books.first { $0.number == reviewVolume } : nil
        if reviewCollection == "Books" {
            BookPicker(books: course.books, volume: $reviewVolume)
                .onChange(of: reviewVolume) { _ in card = 0; flipped = false }
        }
        if reviewCollection == "Grammar" {
            FamilyPicker(terms: course.reference, selected: $reviewFamily)
                .onChange(of: reviewFamily) { _ in card = 0; flipped = false }
        }
        let deck = course.dictionary.lookup("", reviewCollection, saved: bookmarked ? state.saved : nil, book: book, family: reviewFamily)
        if deck.isEmpty { Text("Save a word in the dictionary first.") }
        else {
            let e = deck[card % deck.count]
            VStack(alignment: .leading,spacing: 16) {
                Text("\(e.label) · \(card % deck.count + 1) / \(deck.count)").foregroundColor(sand)
                Text(flipped ? e.text : e.meaning).heading()
                if flipped {
                    if let stress = e.stress { Text(stress).foregroundColor(sand) }
                    if !e.isLesson { Text(e.note) }
                    if e.isBook { Text(book?.scenes[e.id] ?? e.location).foregroundColor(.secondary) }
                    if let clip = e.clip { Listen(voice: voice, id: clip) }
                }
                Button(flipped ? "Hide" : "Flip") { flipped.toggle() }.frame(minHeight: 48)
                Action("Next card") { flipped = false; card += 1 }
            }.card()
        }
    }

    var dictionary: some View {
        Vocabulary(terms: course.dictionary, books: course.books, sources: course.expanded, saved: $state.saved, voice: voice, practice: course.practice) { id in
            if let e = course.spoken.first(where: { $0.id == id }) {
                speak(e)
            } else if course.practice[id] != nil {
                speakRequest = UUID()
                wordID = id
                tab = 4
            }
        }
    }

    var article: some View {
        ScrollView {
            VStack(alignment: .leading,spacing: 20) {
                Dunes()
                Text("What’s in a name?").heading()
                Text("Charra, e Mwaddib.").font(.title2).foregroundColor(sand)
                Text("Yes, Muad’Dib. Listen for Charra, the word for yes, then the short e used to address someone. The dialogue notes gloss Mwaddib as desert mouse.")
                Listen(voice: voice, id: dialogueClip)
                Text("Production reference · Stilgar, line 157").font(.caption)
                Link("See page 52 ↗",destination: URL(string:"https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=52")!)
                Text("Film, novels and lore").font(.headline).foregroundColor(sand)
                Text("Lessons use the film language documented by David J. Peterson and Jessie Sams. Frank Herbert’s glossary describes Chakobsa as a hunting language. Words in the original novels or later books need separate evidence before we use them in a film lesson.")
                Link("Pronunciation guide ↗",destination: URL(string:"https://dedalvs.com/work/dune/misc/chakobsa_pronunciation.pdf")!)
                Text("Desert vocabulary").font(.headline).foregroundColor(sand)
                Text("lekis   ·   dune\nnoqij   ·   sandworm\nmahdi   ·   messiah").lineSpacing(8)
                Text("Reading only · outside the scored lessons").font(.caption)
                Link("Vocabulary sheet ↗",destination: URL(string:"https://dedalvs.com/work/dune-part-two/misc/some_vocab.pdf")!)
                Text("Listening library").font(.headline).foregroundColor(sand)
                Text("Follow along with all 20 reference recordings. The numbers on the phrase sheet match the audio filenames.")
                Link("Phrase sheet ↗",destination: URL(string:course.source)!)
                Link("All 20 recordings ↗",destination: URL(string:"https://dedalvs.com/work/dune-part-two/misc/audio/")!)
                Group {
                    Text("How do you say your age?").font(.headline).foregroundColor(sand)
                    Text("The creators describe age as years walked. In the council passage, wadzih marks elapsed time. Compare vadzih, which means now. Search the Film dictionary for wadzih or twelve to see the written examples.")
                    Link("Scene 112 · page 49 ↗",destination: URL(string:"https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=49")!)
                    Link("Creator interview · page 15 ↗",destination: URL(string:"https://static1.squarespace.com/static/5f9f06c44dd1ed19b7080797/t/65fdcee38396e65a1e391bf3/1711132387986/When%2BAll%2BIs%2BSaid%2Bin%2BDune%2Btranscript.pdf#page=15")!)
                }
                Text("What does the chant mean?").heading()
                Text("What we can check").font(.headline).foregroundColor(sand)
                Text("A transcription records one reading of the sounds. Music can stretch a vowel across several beats. The written form alone cannot settle the meaning.")
                Link("Read the reporting ↗",destination: URL(string:"https://www.classicfm.com/composers/zimmer/dune-3-chant-lyrics-explained-lsd/")!)
                Text("Community interpretation").font(.headline).foregroundColor(sand)
                Text("Some listeners hear an invocation of a holy figure. Others divide the sounds into different words. These interpretations are ungraded.")
                Link("Compare interpretations ↗",destination: URL(string:"https://www.reddit.com/r/Chakobsa/comments/1yl2jti/official_chant_promotional_material/")!)
                Text("Independent fan project · Film Chakobsa · 0.9.0").font(.caption)
                Action("Close") { explore = false }
            }.padding(24)
        }
    }
}

private struct CollectionPicker: View {
    @Binding var selected: String
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(collections, id: \.self) { name in
                    Button(name) { selected = name }
                        .buttonStyle(.bordered)
                        .tint(selected == name ? sand : Color.secondary)
                        .accessibilityAddTraits(selected == name ? .isSelected : [])
                }
            }
        }
    }
}

private struct FamilyPicker: View {
    let terms: [Term]
    @Binding var selected: String?

    private func title(_ name: String) -> String {
        guard name != "Pronouns", let term = terms.first(where: { $0.family == name }),
              let gloss = term.meaning.split(separator: "·").first else { return name }
        return name + " · " + gloss.trimmingCharacters(in: .whitespaces)
    }

    var body: some View {
        Picker("Word family", selection: $selected) {
            Text("All word families").tag(String?.none)
            ForEach(terms.families, id: \.self) { name in
                Text(title(name)).tag(Optional(name))
            }
        }.pickerStyle(.menu).frame(minHeight: 44)
    }
}

private struct BookPicker: View {
    let books: [Book]
    @Binding var volume: Int

    var body: some View {
        Picker("Novel", selection: $volume) {
            Text("All six novels").tag(0)
            ForEach(books, id: \.number) { book in
                Text("\(book.number) · \(book.title)").tag(book.number)
            }
        }.pickerStyle(.menu).frame(minHeight: 44)
    }
}

private struct BookNotes: View {
    let book: Book
    var body: some View {
        Text("\(book.mentions) mentions of Chakobsa · \(book.scenes.count) cards")
            .font(.subheadline).foregroundColor(sand)
        Text(book.focus).foregroundColor(.secondary)
        DisclosureGroup("Source notes") {
            VStack(alignment: .leading, spacing: 10) {
                Text("EPUB · ISBN \(book.isbn)").foregroundColor(sand)
                Text("Pages refer to this edition. A text match locates a spelling. The publisher preview may omit the page.")
                    .foregroundColor(.secondary)
                if book.passages.isEmpty {
                    Text("No explicit mention of the language by name. Unlabelled speech is still possible.")
                }
                ForEach(book.passages.indices, id: \.self) { i in
                    Text("p. \(book.passages[i].page) · \(book.passages[i].note)")
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct Vocabulary: View {
    let terms: [Term]
    let books: [Book]
    let sources: [ExpandedSource]
    @State private var library = false
    @Binding var saved: Set<String>
    @ObservedObject var voice: Pronunciation
    let practice: [String:Practice]
    let speak: (String) -> Void
    @State private var search = ""
    @State private var collection = "All"
    @State private var volume = 0
    @State private var family: String?
    @State private var onlySaved = false
    @State private var expanded: String?
    @State private var limit = 15

    private func reset() {
        expanded = nil
        limit = 15
        voice.leave()
    }

    var body: some View {
        let book = collection == "Books" ? books.first { $0.number == volume } : nil
        let hits = terms.lookup(search, collection, saved: onlySaved ? saved : nil, book: book, family: family)
        VStack(alignment: .leading, spacing: 14) {
            Text("DICTIONARY").font(.custom("SandsDisplay-Regular", size: 24, relativeTo: .title2)).tracking(1)
            Button("Expanded universe") { reset(); library = true }
                .sheet(isPresented: $library) {
                    ExpandedLibrary(sources: sources) { word in
                        collection = "Books"
                        volume = 0
                        onlySaved = false
                        search = word
                        library = false
                    }
                }
            TextField("English or Chakobsa", text: $search)
                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
            CollectionPicker(selected: $collection)
            if collection == "Grammar" {
                FamilyPicker(terms: terms, selected: $family)
                    .onChange(of: family) { _ in search = ""; reset() }
            }
            if collection == "Books" {
                BookPicker(books: books, volume: $volume)
                if let book {
                    BookNotes(book: book).id(book.number)
                } else {
                    Text("Six novels · \(books.reduce(0) { $0 + $1.mentions }) mentions of Chakobsa")
                        .font(.subheadline).foregroundColor(sand)
                    Text("Pick a novel for page notes. Literary cards cover Chakobsa in context. Fremen terms and other vocabulary have separate labels.")
                        .foregroundColor(.secondary)
                }
            }
            HStack {
                Text("\(hits.count) of \(terms.count) entries").foregroundColor(.secondary)
                Spacer()
                Toggle("Bookmarks", isOn: $onlySaved).fixedSize()
            }
            if hits.isEmpty { Text("No matches. Try a different collection or search.") }
            ForEach(Array(hits.prefix(limit))) { e in
                row(e, selected: book)
            }
            if limit < hits.count {
                Action("Show more · \(hits.count - limit) remaining") { limit += 15 }
            }
        }
        .onChange(of: search) { _ in reset() }
        .onChange(of: collection) { _ in reset() }
        .onChange(of: volume) { _ in reset() }
        .onChange(of: onlySaved) { _ in reset() }
    }

    private func row(_ e: Term, selected: Book?) -> some View {
        let open = expanded == e.id
        return VStack(alignment: .leading, spacing: 10) {
            Button { expanded = open ? nil : e.id } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(e.label.uppercased()).font(.caption).foregroundColor(sand)
                        Text(e.text).font(.title2)
                        Text(e.meaning).foregroundColor(.secondary)
                    }.multilineTextAlignment(.leading)
                    Spacer()
                    if saved.contains(e.id) { Image(systemName: "star.fill").foregroundColor(sand) }
                    Image(systemName: open ? "chevron.up" : "chevron.down")
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if open {
                if let stress = e.stress { Text(stress).foregroundColor(sand) }
                if let evidence = e.evidence { Text(evidence).font(.subheadline).foregroundColor(sand) }
                if let aliases = e.aliases {
                    Text("Related spellings · " + aliases.joined(separator: " · ")).foregroundColor(.secondary)
                }
                if let name = e.family, name != family || collection != "Grammar" {
                    Button("Compare forms · " + name) {
                        family = name
                        collection = "Grammar"
                        search = ""
                        onlySaved = false
                    }
                }
                Text(e.note)
                if let clip = e.clip { Listen(voice: voice, id: clip) }
                if !e.isBook {
                    Text(e.location).font(.footnote).foregroundColor(.secondary)
                    if let url = URL(string: e.url) {
                        Link("Open source PDF ↗", destination: url)
                    }
                } else {
                    if let selected, selected.url != e.url {
                        Text("Source · " + e.location).font(.footnote).foregroundColor(.secondary)
                    }
                    ForEach(selected.map { [$0] } ?? books, id: \.number) { book in
                        if let scene = book.scenes[e.id], let url = URL(string: book.url) {
                            Text(book.title + " · " + scene).font(.footnote).foregroundColor(.secondary)
                            Link("Publisher sample · \(book.number) ↗", destination: url)
                        }
                    }
                }
                HStack {
                    if practice[e.id] != nil {
                        Button(e.isLesson ? "Speak" : "Practise word") { speak(e.id) }
                    }
                    Spacer()
                    Button(saved.contains(e.id) ? "Remove bookmark" : "Bookmark") {
                        if saved.contains(e.id) { saved.remove(e.id) }
                        else { saved.insert(e.id) }
                    }
                }.frame(minHeight: 48)
            }
        }.card()
    }
}

private struct Conversations: View {
    let course: Course
    @Binding var study: Study
    @ObservedObject var voice: Pronunciation
    let today: Int
    @Binding var showStats: Bool
    let practise: (String,Bool) -> Void
    @State private var unfinished = false
    @Environment(\.dismiss) private var dismiss
    private var pending: Bool { study.history.active?.finished == false }

    var body: some View {
        let run = study.history.active
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Button(pending ? "Save and close" : "Close") { dismiss() }
                    Spacer()
                    Button(!showStats ? "Progress" : (pending ? "Resume practice" : "Scenes")) {
                        if showStats && run?.finished == true { study.dialogue(nil) }
                        showStats.toggle()
                    }
                }.frame(minHeight: 44)
                if showStats { progress }
                else if let run { play(run) }
                else { menu }
            }.padding(22).frame(maxWidth: 660)
        }
        .id("\(showStats)/\(run?.turns.count ?? 0)/\(run?.index ?? 0)")
        .frame(maxWidth: .infinity).background(night.ignoresSafeArea()).tint(sand)
    }

    private var menu: some View {
        let h = study.history
        let total = course.conversations.reduce(0) { $0 + $1.routes.count }
        let scenes = course.conversations.filter { scene in
            !unfinished || scene.routes.indices.contains { !h.endings.contains("\(scene.id)/\($0)") }
        }
        return VStack(alignment: .leading, spacing: 16) {
            Text("Conversations").heading()
            Text("\(h.endings.count) / \(total) endings").foregroundColor(sand)
            Text("Choose a direction after the first reply. These scenes combine recorded lines in new situations.")
                .foregroundColor(.secondary)
            Toggle("Unfinished scenes",isOn: $unfinished)
            if scenes.isEmpty { Text("You found every ending. Show all scenes to improve a result.") }
            ForEach(scenes) { s in sceneCard(s) }
        }
    }

    private func sceneCard(_ s: Conversation) -> some View {
        let h = study.history
        let count = s.routes.indices.filter { h.endings.contains("\(s.id)/\($0)") }.count
        return VStack(alignment: .leading, spacing: 12) {
            Text(s.title).heading()
            Text(s.setting)
            ForEach(s.routes.indices,id: \.self) { i in
                let path = "\(s.id)/\(i)"
                if h.endings.contains(path) {
                    let best = h.totals.best[path].map { " · best \($0)/3 unaided" } ?? ""
                    Text("✓ \(s.routes[i].intent)\(best)").foregroundColor(sand)
                }
            }
            Button("Play · \(s.title) · \(count)/\(s.routes.count)") { study.dialogue(s.start()) }
                .buttonStyle(.bordered)
        }.card()
    }

    private var progress: some View {
        let stats = study.history.totals
        let perfect = stats.best.values.filter { $0 == 3 }.count
        return VStack(alignment: .leading, spacing: 14) {
            Text("Progress").heading()
            Text("First attempts · since v0.7.1").foregroundColor(sand)
            Text("\(stats.unaided) of \(stats.answered) unaided · \(stats.answered-stats.unaided) with help")
            Text("\(perfect) endings completed without help. Retries keep your first result.").foregroundColor(.secondary)
            if pending { Button("Resume before starting a new round") { showStats = false } }
            recallPanel(study.vocabulary(course,today), words: false)
            recallPanel(study.vocabulary(course,today,words: true), words: true)
            Text("Your existing typing stage sets the starting level. Three unaided answers in a row earn mastery. A hint or miss resets the streak.")
                .foregroundColor(.secondary)
        }
    }

    private func recallPanel(_ deck: [Recall], words: Bool) -> some View {
        let mastered = deck.filter { ($0.level ?? 0) >= 3 }.count
        let weak = deck.filter { $0.level == 0 }
        let fresh = deck.filter { $0.level == nil }.count
        let learning = deck.count - mastered - weak.count - fresh
        return VStack(alignment: .leading, spacing: 12) {
            Text(words ? "Words" : "Spoken prompts").foregroundColor(sand)
            Text("\(mastered) / \(deck.count) mastered").heading()
            ProgressView(value: Double(mastered), total: Double(deck.count))
            Text("\(learning) learning · \(weak.count) need practice · \(fresh) new")
            if !weak.isEmpty {
                DisclosureGroup("Show what needs practice") {
                    ForEach(weak,id: \.entry.id) { item in
                        Text("\(item.entry.text)  ·  \(item.entry.meaning)")
                    }
                }
            }
            if words || deck.contains(where: { $0.level != nil || $0.saved }) {
                Action(words ? "Practise five words" : "Personal revision") {
                    study.dialogue(deck.revision(course,words: words))
                    showStats = false
                }.disabled(pending)
                Text(words ? "Single-word prompts share a streak with their word card." :
                    "Up to five phrases. Missed and due items come first. A recent success makes room for others.")
                    .foregroundColor(.secondary)
            } else {
                Text("Try a scene or bookmark a lesson phrase to start personal revision.").foregroundColor(.secondary)
            }
        }.card()
    }

    @ViewBuilder private func play(_ run: DialogueRun) -> some View {
        let scene = course.conversations.first { $0.id == run.scene }
        let route = scene?.routes.enumerated().first { $0.offset == run.branch }?.element
        let title = run.isRetry ? "Retry practice" : (run.words ? "Word practice" : "Personal revision")
        Text(scene?.title ?? title).heading()
        if run.isRetry {
            Text("Extra practice · Your original score and streak stay the same.").foregroundColor(.secondary)
        }
        if run.choosing, let scene {
            Text("Choose your next move").foregroundColor(sand)
            ForEach(scene.routes.indices, id: \.self) { i in
                let seen = study.history.endings.contains("\(scene.id)/\(i)")
                Button(scene.routes[i].intent + (seen ? "  ✓" : "")) { study.dialogue(run.choose(course,i)) }
                    .buttonStyle(.bordered)
            }
        } else if run.finished {
            VStack(alignment: .leading, spacing: 14) {
                Text("Complete").foregroundColor(sand)
                if let route { Text(route.outcome) }
                Text("\(run.independent) / \(run.turns.count) unaided").heading()
                ForEach(run.turns.indices, id: \.self) { i in
                    let e = course.prompt(run.turns[i].answer)
                    Divider()
                    Text(run.result(i) ?? "Earlier version").foregroundColor(sand)
                    Text("\(e.text)  ·  \(e.meaning)")
                    Button("Practise aloud · \(e.text)") { practise(e.id,run.words) }
                }
            }.card()
            if let retry = run.retryMissed() {
                Action("Retry missed replies · \(retry.turns.count)") { study.dialogue(retry) }
            }
            if let scene { Action("Replay scene") { study.dialogue(scene.start()) } }
        } else if let turn = run.turn {
            let total = scene.map { 1 + $0.routes[0].steps.count } ?? run.turns.count
            Text("Reply \(run.index + 1) of \(total)").foregroundColor(sand)
            if let text = route?.intent ?? scene?.setting { Text(text).foregroundColor(.secondary) }
            exchange(run,turn,total)
        }
        Button(run.finished ? "All scenes" : "End practice") { study.dialogue(nil) }.frame(minHeight: 44)
    }

    @ViewBuilder private func exchange(_ run: DialogueRun, _ turn: Exchange, _ total: Int) -> some View {
        let e = course.prompt(turn.answer)
        let level = study.recall(e) ?? 0
        if let id = turn.partner, !run.correct {
            VStack(alignment: .leading, spacing: 10) {
                Text("Partner").foregroundColor(sand)
                Text(course.prompt(id).text).heading()
                if level == 0 || run.assisted { Text(course.prompt(id).meaning).foregroundColor(sand) }
                Listen(voice: voice, id: id, sample: course.practice[id])
            }.card()
        }
        Text(turn.cue)
        if run.words && !run.correct {
            Listen(voice: voice, id: course.recording(e.id), sample: course.practice[e.id])
        }
        if run.correct {
            VStack(alignment: .leading, spacing: 10) {
                Text(run.assisted ? "With help" : "Unaided").foregroundColor(sand)
                Text(e.text).heading()
                Text(e.meaning)
                Text(e.stress).foregroundColor(sand)
                Listen(voice: voice, id: course.recording(e.id), sample: course.practice[e.id])
            }.card()
            Button("Practise aloud") { practise(e.id,run.words) }
            Action(run.index+1 == total ? "Finish" : "Next turn") { study.nextReply() }
        } else if level >= 2 && !run.assisted {
            TextField("Reply in Chakobsa", text: Binding(get: { study.journey?.active?.draft ?? "" },
                set: { study.journey?.active?.draft = $0 }))
                .textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
            Action("Check reply") { study.reply(course,run.draft) }
                .disabled(run.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Show choices · hint") { study.reply(course,nil) }
        } else {
            if let feedback = run.feedback { Text(feedback).foregroundColor(sand) }
            ForEach(turn.options, id: \.self) { id in
                let line = course.prompt(id).text
                Button { study.reply(course,line) } label: {
                    Text(line).frame(maxWidth: .infinity, minHeight: 42)
                }.buttonStyle(.bordered)
            }
            if run.assisted {
                ForEach(turn.options, id: \.self) { id in
                    let item = course.prompt(id)
                    Text("\(item.text)  ·  \(item.meaning)").foregroundColor(.secondary)
                }
            } else {
                Button("Hint · show meanings") { study.reply(course,nil) }
            }
        }
    }
}

private struct ExpandedLibrary: View {
    let sources: [ExpandedSource]
    let lookup: (String) -> Void
    @State private var search = ""
    @State private var selected = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let hits = sources.filter { $0.matches(search) }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Button("Back to dictionary") { dismiss() }.frame(minHeight: 44)
                Text("Expanded universe").heading()
                Text("17 novels · 3 collections · 1 reference").foregroundColor(sand)
                Text("No full texts checked. A matching spelling alone cannot establish the language. Tap a match to see the original book card.")
                    .foregroundColor(.secondary)
                TextField("Title, series or term", text: $search).textFieldStyle(.roundedBorder).autocorrectionDisabled()
                if hits.isEmpty { Text("No matching sources") }
                ForEach(hits, id: \.number) { s in source(s) }
            }.padding(22).frame(maxWidth: 660)
        }.frame(maxWidth: .infinity).background(night.ignoresSafeArea()).tint(sand)
    }

    private func source(_ s: ExpandedSource) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(s.number) · \(s.kind)").foregroundColor(sand)
            Text(s.series).foregroundColor(.secondary)
            Button(s.title) { selected = selected == s.number ? 0 : s.number }.buttonStyle(.bordered)
            if selected == s.number {
                if s.sample != nil { Text("Reading note · publisher excerpt").foregroundColor(sand) }
                Text(s.focus)
                if s.kind == "Reference" { Text("Bibliographic record only") }
                else {
                    Text("Official synopsis").foregroundColor(sand)
                    if s.synopsis.isEmpty { Text("No matching terms") }
                    ForEach(s.synopsis, id: \.self) { word in Button(word) { lookup(word) } }
                }
                if let url = URL(string: s.url) { Link("Source ↗",destination: url) }
                if let story = s.story, let url = URL(string: story.url) {
                    Text("Separate story · " + story.title).foregroundColor(sand)
                    Text(story.note)
                    ForEach(story.terms,id: \.self) { word in Button(word) { lookup(word) } }
                    Link("Story source ↗",destination: url)
                }
                if let sample = s.sample, let url = URL(string: sample) {
                    Text("Publisher excerpt").foregroundColor(sand)
                    if s.excerpt.isEmpty { Text("No matching terms in this sample") }
                    ForEach(s.excerpt, id: \.self) { word in Button(word) { lookup(word) } }
                    Link("Publisher ↗",destination: url)
                }
            }
        }.card()
    }
}

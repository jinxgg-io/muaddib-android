import SwiftUI

struct Speaking: View {
    let course: Course
    @ObservedObject var voice: Pronunciation
    @Binding var index: Int
    @State private var hide = false
    @State private var show = false
    @State private var confirm = false

    private var entry: Entry { course.spoken[index] }
    private var lesson: Lesson { course.lessons.first { l in l.steps.contains { $0.id == entry.id } }! }

    var body: some View {
        Text("SPEAK").font(.custom("SandsDisplay-Regular", size: 24, relativeTo: .title2)).tracking(1)
        Menu {
            ForEach(course.lessons.indices.filter { course.lessons[$0].track != "Grammar" },id: \.self) { i in
                let l = course.lessons[i]
                Button(l.title) {
                    if let first = course.spoken.firstIndex(where: { $0.id == l.steps.first?.id }) { index = first }
                }
            }
        } label: {
            HStack { Text(lesson.title); Spacer(); Image(systemName: "chevron.down") }
                .frame(minHeight: 40)
        }.buttonStyle(.bordered)
        VStack(alignment: .leading, spacing: 12) {
            Text("PHRASE \(index+1) / \(course.spoken.count)  ·  " + (voice.saved.contains(entry.id) ? "OFFLINE" : "ONLINE"))
                .font(.caption.bold()).tracking(1.3).foregroundColor(sand)
            Text(entry.cue).font(.title3).foregroundColor(.secondary)
            if !hide || show {
                Text(entry.text).heading()
                Text(entry.meaning).font(.title2).foregroundColor(sand)
                Text(entry.stress)
            } else {
                Button("Reveal phrase") { show = true }.frame(minHeight: 44)
            }
            Listen(voice: voice, id: entry.id)
            Divider()
            controls
            if let warning = voice.warning { Text(warning).foregroundColor(sand) }
            if voice.failed == myVoice { Text("Couldn’t play your take. Please record again.").foregroundColor(sand) }
            Text("One private take, up to 12 seconds. Leaving this phrase or the app clears it.")
                .font(.footnote).foregroundColor(.secondary)
        }.card()
        HStack {
            Button("Previous") { index -= 1 }.disabled(index == 0)
            Spacer()
            Button(hide ? "Show text" : "From memory") { hide.toggle(); show = false }
            Spacer()
            Button(index == course.spoken.count-1 ? "Start over" : "Next phrase") { index = (index+1) % course.spoken.count }
        }.frame(minHeight: 44)
        offline
            .onChange(of: index) { _ in voice.leave(); show = false }
    }

    @ViewBuilder private var controls: some View {
        if voice.recording {
            Text("Recording   \(voice.seconds) / 12 s").foregroundColor(sand)
            ProgressView(value: Double(voice.seconds), total: 12)
            Action("Stop recording") { voice.finish() }
        } else {
            Action(voice.take == nil ? "Record" : "Record again") { voice.record() }
            if voice.take != nil {
                Text("Compare the stress and vowel length. You’ll hear the reference first.").foregroundColor(.secondary)
                Button { voice.play(entry.id, speed: 1, compareBoth: true) } label: {
                    Text("Compare both").frame(maxWidth: .infinity, minHeight: 38)
                }.buttonStyle(.bordered)
                HStack {
                    Button(voice.active == myVoice ? "Stop playback" : "Play mine") {
                        if voice.active == myVoice { voice.stop() } else { voice.play(myVoice, speed: 1) }
                    }
                    Spacer()
                    Button("Delete take") { voice.leave() }
                }.frame(minHeight: 44)
            }
        }
    }

    private var offline: some View {
        let n = voice.saved.count, count = course.audio.count
        return VStack(alignment: .leading, spacing: 12) {
            Text("OFFLINE AUDIO").font(.caption.bold()).tracking(1.3).foregroundColor(sand)
            Text(n == count ? "Ready offline · \(n) recordings" : "\(n) of \(count) recordings saved")
            ProgressView(value: Double(n), total: Double(count))
            if n < count {
                Text("Save missing clips from dedalvs.com for lessons, dictionary examples and Explore. About \(course.audioBytes / 1000000) MB in total.")
                    .foregroundColor(.secondary)
            }
            if let status = voice.status { Text(status).foregroundColor(sand) }
            if voice.syncing {
                Button("Pause download") { voice.pauseDownload() }.frame(minHeight: 44)
            } else {
                if n < count { Action("Download audio") { voice.sync() } }
                if n > 0 { Button("Remove downloads") { confirm = true }.frame(minHeight: 44) }
            }
        }.card()
        .alert("Remove offline audio?", isPresented: $confirm) {
            Button("Remove", role: .destructive) { voice.sync(remove: true) }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Your lesson progress stays on this device.") }
    }
}

package io.jinxgg.study

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

@Composable
fun Conversations(
    c: Course, study: Study, today: Long, update: (Study) -> Unit, showStats: Boolean,
    stats: (Boolean) -> Unit, practise: (String,Boolean) -> Unit, close: () -> Unit
) {
    val journey = study.journey
    val r = journey.active
    val totals = journey.stats
    val pending = r != null && !r.finished
    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
        TextButton(close) { Text(if (pending) "Save and close" else "Close") }
        TextButton({
            if (showStats && r?.finished == true) update(study.dialogue(null))
            stats(!showStats)
        }) {
            Text(if (!showStats) "Progress" else if (pending) "Resume practice" else "Scenes")
        }
    }
    fun begin(run: DialogueRun?) {
        update(study.dialogue(run))
        stats(false)
    }
    if (showStats) {
        DisplayTitle("Progress")
        Label("First attempts · since v0.7.1")
        Text("${totals.unaided} of ${totals.answered} unaided · ${totals.answered-totals.unaided} with help")
        Text("${totals.best.values.count { it == 3 }} endings completed without help. Retries keep your first result.",color = Mist)
        if (pending) Choice("Resume before starting a new round") { stats(false) }
        val vocab = study.vocabulary(c,today)
        val words = study.vocabulary(c,today,true)
        RecallPanel("Spoken prompts",vocab) {
            if (vocab.any { it.level != null || it.saved }) {
                Action("Personal revision",!pending) { begin(vocab.revision(c)) }
                Text("Up to five phrases. Missed and due items come first. A recent success makes room for others.",color = Mist)
            } else Text("Try a scene or bookmark a lesson phrase to start personal revision.",color = Mist)
        }
        RecallPanel("Words",words) {
            Action("Practise five words",!pending) { begin(words.revision(c,true)) }
            Text("Single-word prompts share a streak with their word card.",color = Mist)
        }
        Text("Your existing typing stage sets the starting level. Three unaided answers in a row earn mastery. A hint or miss resets the streak.",color = Mist)
        return
    }
    if (r == null) {
        DisplayTitle("Conversations")
        Label("${journey.endings.size} / ${c.conversations.sumOf { it.routes.size }} endings")
        Text("Choose a direction after the first reply. These scenes combine recorded lines in new situations.",color = Mist)
        var unfinished by rememberSaveable { mutableStateOf(false) }
        FilterChip(unfinished,{ unfinished = !unfinished },{ Text("Unfinished scenes") })
        val scenes = c.conversations.filter { scene ->
            !unfinished || scene.routes.indices.any { "${scene.id}/$it" !in journey.endings }
        }
        if (scenes.isEmpty()) Text("You found every ending. Show all scenes to improve a result.")
        scenes.forEach { s ->
            Panel {
                Heading(s.title)
                Text(s.setting)
                val count = s.routes.indices.count { "${s.id}/$it" in journey.endings }
                s.routes.forEachIndexed { n,route ->
                    val path = "${s.id}/$n"
                    if (path in journey.endings) {
                        val best = totals.best[path]?.let { " · best $it/3 unaided" }.orEmpty()
                        Text("✓ ${route.intent}$best",color = Sand)
                    }
                }
                Choice("Play · ${s.title} · $count/${s.routes.size}") { begin(s.start()) }
            }
        }
        return
    }
    val scene = c.conversations.firstOrNull { it.id == r.scene }
    val route = r.branch?.let { scene?.routes?.getOrNull(it) }
    Heading(scene?.title ?: if (r.retry) "Retry practice" else if (r.words) "Word practice" else "Personal revision")
    if (r.retry) Text("Extra practice · Your original score and streak stay the same.",color = Mist)
    if (r.choosing && scene != null) {
        Label("Choose your next move")
        scene.routes.forEachIndexed { n,path ->
            val seen = "${scene.id}/$n" in journey.endings
            Choice(path.intent + if (seen) "  ✓" else "") { update(study.dialogue(r.choose(c,n))) }
        }
    } else if (r.finished) {
        Panel {
            Label("Complete")
            route?.let { Text(it.outcome) }
            Heading("${r.independent} / ${r.turns.size} unaided")
            r.turns.forEachIndexed { i,turn ->
                val e = c.prompt(turn.answer)
                HorizontalDivider()
                Label(r.result(i) ?: "Earlier version")
                Text("${e.text}  ·  ${e.meaning}")
                TextButton({ practise(e.id,r.words) }) { Text("Practise aloud · ${e.text}") }
            }
        }
        r.retryMissed()?.let { retry ->
            Action("Retry missed replies · ${retry.turns.size}") { begin(retry) }
        }
        if (scene != null) Action("Replay scene") { update(study.dialogue(scene.start())) }
    } else r.turn?.let { turn ->
        val e = c.prompt(turn.answer)
        val level = study.recall(e) ?: 0
        val total = if (scene == null) r.turns.size else 1 + scene.routes.first().steps.size
        Label("Reply ${r.index+1} of $total")
        (route?.intent ?: scene?.setting)?.let { Text(it,color = Mist) }
        turn.partner?.takeUnless { r.correct }?.let { id ->
            Panel {
                Label("Partner")
                Heading(c.prompt(id).text)
                if (level == 0 || r.assisted) Text(c.prompt(id).meaning,color = Sand)
                Listen(id,c.practice[id])
            }
        }
        Text(turn.cue)
        if (r.words && !r.correct) Listen(c.recording(e.id),c.practice[e.id])
        when {
            r.correct -> {
                Panel {
                    Label(if (r.assisted) "With help" else "Unaided")
                    Heading(e.text)
                    Text(e.meaning)
                    Text(e.stress,color = Sand)
                    Listen(c.recording(e.id),c.practice[e.id])
                }
                TextButton({ practise(e.id,r.words) }) { Text("Practise aloud") }
                Action(if (r.index+1 == total) "Finish" else "Next turn") { update(study.nextReply()) }
            }
            level >= 2 && !r.assisted -> {
                OutlinedTextField(r.draft,{ update(study.dialogue(r.copy(draft = it))) },
                    Modifier.fillMaxWidth(),singleLine = true,keyboardOptions = KeyboardOptions(autoCorrectEnabled = false),
                    label = { Text("Reply in Chakobsa") })
                Action("Check reply",r.draft.isNotBlank()) { update(study.reply(c,r.draft)) }
                TextButton({ update(study.reply(c,null)) }) { Text("Show choices · hint") }
            }
            else -> {
                r.feedback?.let { Text(it,color = Sand) }
                turn.options.forEach { option ->
                    val line = c.prompt(option).text
                    Choice(line) { update(study.reply(c,line)) }
                }
                if (!r.assisted) TextButton({ update(study.reply(c,null)) }) { Text("Hint · show meanings") }
                else turn.options.forEach { Text("${c.prompt(it).text}  ·  ${c.prompt(it).meaning}",color = Mist) }
            }
        }
    }
    TextButton({ update(study.dialogue(null)) }) { Text(if (r.finished) "All scenes" else "End practice") }
}

@Composable
private fun RecallPanel(title: String, deck: List<Recall>, actions: @Composable () -> Unit) {
    val mastered = deck.count { (it.level ?: 0) >= 3 }
    val weak = deck.filter { it.level == 0 }
    val fresh = deck.count { it.level == null }
    Panel {
        Label(title)
        Heading("$mastered / ${deck.size} mastered")
        LinearProgressIndicator(progress = { mastered.toFloat()/deck.size },modifier = Modifier.fillMaxWidth())
        Text("${deck.size-mastered-weak.size-fresh} learning · ${weak.size} need practice · $fresh new")
        if (weak.isNotEmpty()) {
            var open by rememberSaveable { mutableStateOf(false) }
            TextButton({ open = !open }) { Text(if (open) "Hide list" else "Show what needs practice") }
            if (open) weak.forEach { Text("${it.entry.text}  ·  ${it.entry.meaning}",color = Sand) }
        }
        actions()
    }
}

@Composable
fun ExpandedLibrary(c: Course, link: (String) -> Unit, lookup: (String) -> Unit) {
    var search by rememberSaveable { mutableStateOf("") }
    var selected by rememberSaveable { mutableIntStateOf(0) }
    val focus = LocalFocusManager.current
    DisplayTitle("Expanded universe")
    Text("17 novels · 3 collections · 1 reference")
    Text("No full texts checked. A matching spelling alone cannot establish the language. Tap a match to see the original book card.",color = Mist)
    OutlinedTextField(search,{ search = it },Modifier.fillMaxWidth(),singleLine = true,
        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search,autoCorrectEnabled = false),
        keyboardActions = KeyboardActions(onSearch = { focus.clearFocus() }),
        label = { Text("Title, series or term") })
    val hits = c.expanded.filter { it.matches(search) }
    if (hits.isEmpty()) Text("No matching sources")
    hits.forEach { source ->
        val open = selected == source.number
        Panel {
            Label("${source.number} · ${source.kind}")
            Text(source.series,color = Mist)
            Choice(source.title) { focus.clearFocus(); selected = if (open) 0 else source.number }
            if (open) {
                if (source.sample != null) Label("Reading note · publisher excerpt")
                Text(source.focus)
                if (source.kind == "Reference") Text("Bibliographic record only")
                else {
                    Label("Official synopsis")
                    if (source.synopsis.isEmpty()) Text("No matching terms")
                    source.synopsis.forEach { word -> TextButton({ lookup(word) }) { Text(word) } }
                }
                TextButton({ link(source.url) }) { Text("Source ↗") }
                source.story?.let { story ->
                    Label("Separate story · " + story.title)
                    Text(story.note)
                    story.terms.forEach { word -> TextButton({ lookup(word) }) { Text(word) } }
                    TextButton({ link(story.url) }) { Text("Story source ↗") }
                }
                source.sample?.let { url ->
                    Label("Publisher excerpt")
                    if (source.excerpt.isEmpty()) Text("No matching terms in this sample")
                    source.excerpt.forEach { word -> TextButton({ lookup(word) }) { Text(word) } }
                    TextButton({ link(url) }) { Text("Publisher ↗") }
                }
            }
        }
    }
}

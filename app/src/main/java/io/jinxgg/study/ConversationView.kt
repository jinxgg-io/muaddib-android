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
fun Conversations(c: Course, study: Study, today: Long, update: (Study) -> Unit, close: () -> Unit) {
    val journey = study.journey
    val r = journey.active
    TextButton(close) { Text(if (r == null || r.finished) "Close" else "Save and close") }
    if (r == null) {
        DisplayTitle("Conversations")
        val vocab = study.vocabulary(c,today)
        val words = remember(study.journey.streaks,study.progress,study.saved,today) { study.vocabulary(c,today,true) }
        val known = words.count { (it.level ?: 0) >= 3 }
        val mastered = vocab.count { (it.level ?: 0) >= 3 }
        val weak = vocab.count { it.level == 0 }
        val fresh = vocab.count { it.level == null }
        Panel {
            Label("Vocabulary mastery")
            Heading("$mastered / ${vocab.size} prompts")
            LinearProgressIndicator(progress = { mastered.toFloat()/vocab.size },modifier = Modifier.fillMaxWidth())
            Text("${vocab.size-mastered-weak-fresh} learning · $weak need practice · $fresh new")
            Text("Mastery starts at your typing stage. Three unaided answers in a row earn mastery. A hint or miss resets the streak.",color = Mist)
            if (vocab.any { it.level != null || it.saved }) {
                Action("Personal revision") { update(study.dialogue(vocab.revision(c))) }
                Text("Up to five phrases, starting with misses and due typing. Scheduled dates stay the same.",color = Mist)
            } else Text("Try a scene or bookmark a lesson phrase to start personal revision.",color = Mist)
        }
        Panel {
            Heading("$known / ${words.size} words")
            LinearProgressIndicator(progress = { known.toFloat()/words.size },modifier = Modifier.fillMaxWidth())
            Text("${words.count { it.level == 0 }} need practice · ${words.count { it.level == null }} new")
            Text("Single-word prompts share a streak with their word card.",color = Mist)
            Action("Practise five words") { update(study.dialogue(words.revision(c,true))) }
        }
        Label("${journey.endings.size} / ${c.conversations.sumOf { it.routes.size }} endings")
        Text("Choose a direction after your first reply. These practice scenes combine recorded lines in new situations.",color = Mist)
        c.conversations.forEach { s ->
            Panel {
                Heading(s.title)
                Text(s.setting)
                val count = s.routes.indices.count { "${s.id}/$it" in journey.endings }
                Choice("Play · ${s.title} · $count/${s.routes.size}") { update(study.dialogue(s.start())) }
            }
        }
        return
    }
    val scene = c.conversations.firstOrNull { it.id == r.scene }
    val route = r.branch?.let { scene?.routes?.getOrNull(it) }
    Heading(scene?.title ?: if (r.words) "Word practice" else "Personal revision")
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
            r.turns.forEach { turn ->
                val e = c.prompt(turn.answer)
                Text("${e.text}  ·  ${e.meaning}")
            }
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
                source.sample?.let { url ->
                    Label("Publisher excerpt")
                    source.excerpt.forEach { word -> TextButton({ lookup(word) }) { Text(word) } }
                    TextButton({ link(url) }) { Text("Publisher ↗") }
                }
            }
        }
    }
}

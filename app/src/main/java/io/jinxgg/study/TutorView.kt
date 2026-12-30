package io.jinxgg.study

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.unit.dp

@Composable
internal fun TutorView(
    c: Course, study: Study, day: Long, mode: String,
    open: (String) -> Unit, save: (Coach) -> Unit, link: (String) -> Unit,
    rate: (String,String) -> Unit
) {
    val coach = study.coach
    val trip = mode.takeIf { it.startsWith("trip/") }?.substringAfter("/")
    val current = coach.active?.takeUnless { it.finished(c) }
    val focus = LocalFocusManager.current
    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
        if (trip != null) TextButton({ open("trips") }) { Text("Expeditions") }
        else if (mode != "hub") TextButton({ open("hub") }) { Text("Daily overview") }
        TextButton({ open("") }) { Text("Save and close") }
    }
    when (mode) {
        "trips" -> {
            Heading("Expeditions")
            Label("${coach.trails.outcomes.size} / ${c.expeditions.sumOf { it.goalCount() }} endings")
            Text("Take a role and make decisions over five or six turns. Each expedition remembers where you stopped.",color = Mist)
            c.expeditions.forEach { scene ->
                val game = coach.trails.games[scene.id]
                val pending = game?.finished(c) == false
                Panel {
                    Label("${scene.role} · ${coach.trails.reached(scene.id)} / ${scene.goalCount()} endings")
                    Heading(scene.title)
                    Text(scene.setting,color = Mist)
                    if (game != null) Text(game.prompt(c).stage.orEmpty(),color = Sand)
                    Choice(if (pending) "Resume · ${scene.title}" else if (game != null) "Replay · ${scene.title}" else "Start · ${scene.title}") {
                        save(coach.startTrip(c,scene.id))
                        open("trip/${scene.id}")
                    }
                }
            }
        }
        "hub" -> {
            val plan = study.dailyPlan(c,day)
            Heading("Daily plan")
            Label("${coach.currentStreak(day)} day streak   ·   best ${coach.best}   ·   ${coach.days} days complete")
            Panel {
                if (plan.day > day) Text("Check your calendar. Your last plan is dated later than today.")
                else if (plan.cards.isEmpty()) Text("All caught up. Check back tomorrow.")
                else if (plan.current == null) {
                    Heading("${plan.score} / ${plan.cards.size} from memory")
                    Text("Plan complete. Your next plan opens tomorrow.")
                } else {
                    Text("${plan.answers.size} of ${plan.cards.size} checked")
                    LinearProgressIndicator(progress = { plan.answers.size.toFloat()/plan.cards.size },modifier = Modifier.fillMaxWidth())
                    Text(plan.cards.groupingBy { it.reason }.eachCount().map { "${it.value} ${it.key.lowercase()}" }.joinToString("  ·  "),color = Mist)
                    Action(if (coach.plan?.day == day) "Resume plan" else "Start plan") {
                        save(coach.copy(plan = plan))
                        open("plan")
                    }
                }
            }
            Choice(if (current != null) "Resume · ${current.topic(c).title}" else "Conversation tutor") {
                open(if (current != null) "chat" else "topics")
            }
            Choice("Expeditions") { open("trips") }
            Panel {
                Label("Retention · daily plan")
                if (coach.returns == 0) Text("Measured when a card returns on a later day.")
                else Text("${100L*coach.retained/coach.returns}%   ·   ${coach.retained} of ${coach.returns} returns recalled unaided")
                Text("A miss or reveal schedules another try tomorrow. Unaided recall spaces reviews up to 30 days apart. Lesson dates stay separate.",color = Mist)
                val weak = c.items.filter { coach.needsWork(it) }
                if (weak.isNotEmpty()) {
                    Label("Needs practice · ${weak.size}")
                    Text(weak.take(5).joinToString("  ·  ") { it.meaning })
                }
                Label("Achievements")
                Text(coach.awards.joinToString("  ·  ").ifEmpty { "Complete a plan or finish a conversation to earn your first." })
            }
            if (coach.history.isNotEmpty()) {
                Label("Recent conversations · last 10")
                coach.history.forEachIndexed { index,chat ->
                    Choice("${index+1} · ${chat.topic(c).title} · ${chat.summary()}") {
                        open("past$index")
                    }
                }
            }
        }
        "plan" -> {
            val plan = study.dailyPlan(c,day)
            val card = plan.current
            if (plan.day != day || coach.plan?.day != day || card == null) {
                Text("Open the overview for today’s plan.")
            } else {
                val e = c.entry(card.id)
                Label("${plan.index+1} / ${plan.cards.size}   ·   ${card.reason}")
                Heading(e.meaning)
                if (plan.showing) {
                    Label(if (plan.answers.last()) "Recalled" else "Practise again tomorrow")
                    if (plan.draft.isNotBlank()) Text("Your answer · ${plan.draft}")
                    Panel {
                        ModelLine(e,c,link)
                        Text(e.usage,color = Mist)
                    }
                    val end = plan.answers.size == plan.cards.size
                    Action(if (end) "View results" else "Next card") {
                        save(coach.advancePlan())
                        if (end) open("hub")
                    }
                } else {
                    TutorInput(plan.draft) { save(coach.copy(plan = plan.copy(draft = it))) }
                    Action("Check recall",plan.draft.isNotBlank()) {
                        focus.clearFocus()
                        save(coach.grade(c,day,plan.draft))
                    }
                    Choice("Reveal and review tomorrow") {
                        focus.clearFocus()
                        save(coach.grade(c,day,plan.draft,true))
                    }
                }
            }
        }
        "topics" -> {
            Heading("Conversation tutor")
            Text("Type or speak a reply. Your choices shape the next turn. Each scene uses documented lines.",color = Mist)
            if (current != null) Choice("Resume · ${current.topic(c).title}") { open("chat") }
            else c.tutor.forEach { scene ->
                Panel {
                    Choice(scene.title) {
                        save(coach.start(c,scene.id))
                        open("chat")
                    }
                    Text(scene.setting,color = Mist)
                }
            }
        }
        else -> {
            val chat = if (mode == "chat" || trip != null) coach.chat(trip) else
                mode.removePrefix("past").toIntOrNull()?.let { coach.history.getOrNull(it) }
            if (chat != null) {
                val scene = chat.topic(c)
                val node = chat.prompt(c)
                val done = chat.finished(c)
                Heading(scene.title)
                node.stage?.let {
                    Dunes(scene.length(),chat.turns.size,scene.id)
                    Label("${scene.role}   /   $it   ·   ${chat.turns.size} / ${scene.length()}")
                }
                Text(scene.setting,color = Mist)
                if (done) Label(chat.summary())
                Panel {
                    Label(if (done) "Closing line" else "Partner · turn ${chat.turns.size+1}")
                    ModelLine(c.entry(node.partner),c,link)
                }
                Text(node.cue)
                if (!done && chat.speaking) {
                    SpokenReply(c,chat,coach,save,link,rate)
                } else if (!done) {
                    Choice("Speak reply") {
                        focus.clearFocus()
                        save(coach.store(chat.copy(speaking = true)))
                    }
                    TutorInput(chat.draft) { save(coach.store(chat.copy(draft = it))) }
                    chat.feedback?.let { Text(it,color = Sand) }
                    Action("Send reply",chat.draft.isNotBlank()) {
                        focus.clearFocus()
                        save(coach.reply(c,chat.draft,trip))
                    }
                    if (!chat.hint) Choice("Show replies · with help") {
                        focus.clearFocus()
                        save(coach.store(chat.copy(hint = true)))
                    } else {
                        Text(node.why,color = Mist)
                        node.picks.forEach { pick ->
                            val e = c.entry(pick.answer)
                            Choice("${e.text}  ·  ${e.meaning}") { save(coach.reply(c,e.text,trip)) }
                        }
                    }
                } else if (scene.role != null) Choice("More expeditions") { open("trips") }
                else if (current == null) Choice("Choose a scene") { open("topics") }
                if (chat.turns.isNotEmpty()) Label("Transcript")
                chat.turns.forEach { turn ->
                    val prior = scene.nodes[turn.node]
                    Panel {
                        Label(prior.stage ?: "Partner")
                        ModelLine(c.entry(prior.partner),c,link)
                        Label(if (turn.spoken) "You · spoken · self-reviewed" else if (turn.assisted) "You · with help" else "You · unaided")
                        ModelLine(c.entry(turn.answer),c,link)
                        Text(prior.why,color = Mist)
                    }
                }
            }
        }
    }
}

@Composable
private fun TutorInput(value: String, edit: (String) -> Unit) {
    OutlinedTextField(value,{ if (it.length <= 160) edit(it) },modifier = Modifier.fillMaxWidth(),
        singleLine = true,keyboardOptions = KeyboardOptions(autoCorrectEnabled = false),
        label = { Text("Write in Chakobsa") })
}

@Composable
private fun ModelLine(e: Entry, c: Course, link: (String) -> Unit) {
    Text(e.text,style = MaterialTheme.typography.titleLarge,color = Sand)
    Text(e.meaning)
    if (!e.isGrammar) Listen(e.id,c.practice[e.id])
    TextButton({ link(e.source(c)) },contentPadding = PaddingValues(0.dp)) { Text(e.credits(c)+" ↗") }
}

@Composable
private fun SpokenReply(c: Course, chat: Chat, coach: Coach, save: (Coach) -> Unit,
                        link: (String) -> Unit, rate: (String,String) -> Unit) {
    val voice = LocalVoice.current
    val take = voice.take
    val node = chat.prompt(c)
    DisposableEffect(chat.scene,chat.node,chat.intent) { onDispose { voice.leave() } }
    val chosen = node.picks.firstOrNull { it.answer == chat.intent }
    if (chosen == null) {
        Label("What do you want to say?")
        Text("Choose the meaning, then record and compare. You decide when to continue. Speech is ungraded.",color = Mist)
        node.picks.forEach { pick ->
            Choice(c.entry(pick.answer).meaning) { save(coach.store(chat.select(c,pick.answer))) }
        }
    } else {
        val e = c.entry(chosen.answer)
        val sample = c.practice.getValue(e.id)
        Panel {
            Label(if (e.id in voice.saved) "Your line · offline" else "Your line · online example")
            ModelLine(e,c,link)
            Text(e.stress,color = Mist)
            Recorder(e.id,sample,null,c.vowelFocus.firstOrNull { it.id == e.id },
                c.timingFocus.firstOrNull { it.id == e.id },rate)
            if (take.data != null && !take.recording) {
                Text("Listen back. Confirm the line you practised or record it again. Your take will be deleted.",color = Mist)
                Action("Confirm my reply") {
                    val updated = coach.confirm(c,chat,take.data != null && !take.recording)
                    voice.leave()
                    save(updated)
                }
            }
        }
        if (node.picks.size > 1) Choice("Change reply") {
            voice.leave()
            save(coach.store(chat.copy(intent = null)))
        }
    }
    Choice("Type instead") {
        voice.leave()
        save(coach.store(chat.copy(speaking = false,intent = null)))
    }
}

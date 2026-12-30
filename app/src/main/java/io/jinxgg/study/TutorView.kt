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
    open: (String) -> Unit, save: (Coach) -> Unit, link: (String) -> Unit
) {
    val coach = study.coach
    val plan = study.dailyPlan(c,day)
    val current = coach.active?.takeUnless { it.finished(c) }
    val focus = LocalFocusManager.current
    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
        if (mode != "hub") TextButton({ open("hub") }) { Text("Daily overview") }
        TextButton({ open("") }) { Text("Save and close") }
    }
    when (mode) {
        "hub" -> {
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
                    Choice("${index+1} · ${chat.topic(c).title} · ${chat.turns.count { !it.assisted }}/${chat.turns.size} unaided") {
                        open("past$index")
                    }
                }
            }
        }
        "plan" -> {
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
            Text("Choose a situation and type a reply. Your words decide the next turn. These are practice scenes using documented lines.",color = Mist)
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
            val chat = if (mode == "chat") coach.active else
                mode.removePrefix("past").toIntOrNull()?.let { coach.history.getOrNull(it) }
            if (chat != null) {
                val scene = chat.topic(c)
                val node = chat.prompt(c)
                val done = chat.finished(c)
                Heading(scene.title)
                Text(scene.setting,color = Mist)
                if (done) Label("${chat.turns.count { !it.assisted }} / ${chat.turns.size} unaided")
                Panel {
                    Label(if (done) "Closing line" else "Partner · turn ${chat.turns.size+1}")
                    ModelLine(c.entry(node.partner),c,link)
                }
                Text(node.cue)
                if (!done) {
                    TutorInput(chat.draft) { save(coach.copy(active = chat.copy(draft = it))) }
                    chat.feedback?.let { Text(it,color = Sand) }
                    Action("Send reply",chat.draft.isNotBlank()) {
                        focus.clearFocus()
                        save(coach.reply(c,chat.draft))
                    }
                    if (!chat.hint) Choice("Show replies · with help") {
                        focus.clearFocus()
                        save(coach.copy(active = chat.copy(hint = true)))
                    } else {
                        Text(node.why,color = Mist)
                        node.picks.forEach { pick ->
                            val e = c.entry(pick.answer)
                            Choice("${e.text}  ·  ${e.meaning}") { save(coach.reply(c,e.text)) }
                        }
                    }
                } else if (current == null) Choice("Choose a scene") { open("topics") }
                if (chat.turns.isNotEmpty()) Label("Transcript")
                chat.turns.forEach { turn ->
                    val prior = scene.nodes[turn.node]
                    Panel {
                        Label("Partner")
                        ModelLine(c.entry(prior.partner),c,link)
                        Label(if (turn.assisted) "You · with help" else "You · unaided")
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

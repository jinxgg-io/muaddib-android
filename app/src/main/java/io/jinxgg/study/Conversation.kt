package io.jinxgg.study

data class ExpandedSource(
    val number: Int, val title: String, val kind: String, val series: String,
    val focus: String, val url: String, val synopsis: List<String>,
    val sample: String?, val excerpt: List<String>
) {
    fun matches(q: String) = (listOf(title,kind,series,focus) + synopsis + excerpt).any { it.contains(q.trim(),true) }
}

data class Exchange(val partner: String?, val cue: String, val answer: String, val options: List<String>) {
    fun shuffled() = copy(options = options.shuffled())
}
data class Route(val intent: String, val steps: List<Exchange>, val outcome: String)
data class Conversation(
    val id: String, val title: String, val setting: String,
    val opening: Exchange, val routes: List<Route>
) {
    fun start() = DialogueRun(id,listOf(opening.shuffled()))
}

data class DialogueRun(
    val scene: String?, val turns: List<Exchange>, val branch: Int? = null,
    val words: Boolean = false, val index: Int = 0, val draft: String = "", val assisted: Boolean = false,
    val feedback: String? = null, val correct: Boolean = false, val independent: Int = 0
) {
    val turn get() = turns.getOrNull(index)
    val choosing get() = turn == null && scene != null && branch == null
    val finished get() = turn == null && !choosing
    fun choose(c: Course, n: Int): DialogueRun {
        if (!choosing) return this
        val route = c.conversations.firstOrNull { it.id == scene }?.routes?.getOrNull(n) ?: return this
        return copy(branch = n,turns = turns + route.steps.map { it.shuffled() })
    }
}

// Streaks follow entry revisions, independently of scheduled reviews. Missing
// keys inherit the typing stage so a returning learner can skip the scaffolding.
private fun Entry.recallKey() = if (id.startsWith("ref_")) "$id/$text" else "$id/$revision"
data class Journey(
    val streaks: Map<String,Int> = emptyMap(), val endings: Set<String> = emptySet(),
    val active: DialogueRun? = null
)
data class Recall(val entry: Entry, val level: Int?, val due: Boolean, val saved: Boolean) {
    val priority get() = when {
        level == 0 -> 0
        due -> 1
        saved && level == null -> 2
        level != null && level < 3 -> 3
        saved -> 4
        level == null -> 5
        else -> 6
    }
    val reason get() = listOf("Needs practice","Review due","Bookmarked","Learning","Bookmarked","New","Mastered")[priority]
}

fun Study.recall(e: Entry): Int? = journey.streaks[e.recallKey()] ?: progress["${e.recallKey()}/type"]?.stage

// Adapt a recorded word for recall without inserting it into the lesson schedule.
// The text is part of the revision key because reference rows lack lesson revisions.
fun Course.prompt(id: String): Entry {
    items.firstOrNull { it.id == id }?.let { return it }
    val term = reference.first { it.id == id }
    return Entry(id,1,term.text,term.meaning,term.stress.orEmpty(),term.note,term.meaning)
}
fun Course.recording(id: String) = reference.firstOrNull { it.id == id }?.clip ?: id

fun Study.vocabulary(c: Course, today: Long, words: Boolean = false): List<Recall> {
    val deck = if (words) c.words().map { c.prompt(it.id) } else c.spoken
    return deck.map { e ->
        val typed = progress["${e.recallKey()}/type"]
        Recall(e,recall(e),typed != null && typed.due <= today,e.id in saved)
    }
}

fun List<Recall>.revision(c: Course, words: Boolean = false): DialogueRun? {
    val focus = filter { words || it.level != null || it.saved }.shuffled().sortedBy { it.priority }.take(5)
    if (focus.isEmpty()) return null
    return DialogueRun(null,focus.map { item ->
        val e = item.entry
        val others = if (words) filterNot { it.entry.meaning.equals(e.meaning,true) }
            .shuffled().take(2).map { it.entry.id }
        else c.listening.first { e.id in it }.filter { it != e.id }.shuffled().take(2)
        Exchange(null,"${item.reason} · ${e.meaning}",e.id,others + e.id).shuffled()
    },words = words)
}

fun Study.dialogue(r: DialogueRun?) = copy(journey = journey.copy(active = r))

// Record the first miss or hint immediately, including when a drill is left
// unfinished. A corrected reply advances the story but cannot earn a streak.
fun Study.reply(c: Course, value: String?): Study {
    val r = journey.active ?: return this
    val turn = r.turn ?: return this
    if (r.correct) return this
    val e = c.prompt(turn.answer)
    val correct = value != null && Step("translate",e.id).matches(e,value)
    val first = correct && !r.assisted
    val level = if (first) ((recall(e) ?: 0) + 1).coerceAtMost(3) else 0
    val picked = turn.options.firstOrNull { c.prompt(it).text == value }
    val feedback = when {
        correct -> null
        value == null -> "Use the choices below."
        picked != null -> "That means “${c.prompt(picked).meaning}”. Try again."
        else -> "Check the spelling and word breaks. Try a choice below."
    }
    val next = r.copy(correct = correct,assisted = !first,feedback = feedback,
        independent = r.independent + if (first) 1 else 0)
    return copy(journey = journey.copy(active = next,streaks = journey.streaks + (e.recallKey() to level)))
}

fun Study.nextReply(): Study {
    val r = journey.active ?: return this
    if (!r.correct) return this
    val next = r.copy(index = r.index+1,correct = false,assisted = false,draft = "",feedback = null)
    val endings = if (next.finished && r.scene != null && r.branch != null)
        journey.endings + "${r.scene}/${r.branch}" else journey.endings
    return copy(journey = journey.copy(active = next,endings = endings))
}

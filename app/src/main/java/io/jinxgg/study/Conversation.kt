package io.jinxgg.study

data class Story(val title: String, val url: String, val terms: List<String>, val note: String)
data class ExpandedSource(
    val number: Int, val title: String, val kind: String, val series: String,
    val focus: String, val url: String, val synopsis: List<String>,
    val sample: String?, val excerpt: List<String>, val story: Story? = null
) {
    fun matches(q: String) = (listOf(title,kind,series,focus) + synopsis + excerpt + story?.terms.orEmpty() + story?.title.orEmpty()).any { it.contains(q.trim(),true) }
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
    val feedback: String? = null, val correct: Boolean = false, val independent: Int = 0,
    val outcomes: Map<String,String>? = null, val retry: Boolean = false
) {
    val turn get() = turns.getOrNull(index)
    val choosing get() = turn == null && scene != null && branch == null
    val finished get() = turn == null && !choosing
    // A v0.7.0 run only saved a total. Never guess which old turns needed help.
    fun result(n: Int) = outcomes?.get(n.toString())
    fun retryMissed(): DialogueRun? {
        if (!finished) return null
        val missed = turns.filterIndexed { i,_ -> result(i) in listOf("Missed","Hint") }
            .distinctBy { it.answer }
        return if (missed.isEmpty()) null else DialogueRun(null,missed.map { it.shuffled() },words = words,retry = true)
    }

    fun choose(c: Course, n: Int): DialogueRun {
        if (!choosing) return this
        val route = c.conversations.firstOrNull { it.id == scene }?.routes?.getOrNull(n) ?: return this
        return copy(branch = n,turns = turns + route.steps.map { it.shuffled() })
    }
}

// Streaks follow entry revisions, independently of scheduled reviews. Missing
// keys inherit the typing stage so a returning learner can skip the scaffolding.
private fun Entry.recallKey() = if (id.startsWith("ref_")) "$id/$text" else "$id/$revision"
data class PracticeStats(
    val answered: Int = 0, val unaided: Int = 0,
    val best: Map<String,Int> = emptyMap(), val recent: List<String> = emptyList()
)

data class Journey(
    val streaks: Map<String,Int> = emptyMap(), val endings: Set<String> = emptySet(),
    val active: DialogueRun? = null, val stats: PracticeStats = PracticeStats()
)
data class Recall(val entry: Entry, val level: Int?, val due: Boolean, val saved: Boolean, val recent: Boolean) {
    val priority get() = when {
        level == 0 -> 0
        recent -> 7
        due -> 1
        saved && level == null -> 2
        level != null && level < 3 -> 3
        saved -> 4
        level == null -> 5
        else -> 6
    }
    val reason get() = listOf("Needs practice","Review due","Bookmarked","Learning","Bookmarked","New","Mastered","Recent")[priority]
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
        Recall(e,recall(e),typed != null && typed.due <= today,e.id in saved,e.recallKey() in journey.stats.recent)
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
    val outcome = when {
        first -> "Unaided"
        value == null -> "Hint"
        else -> "Missed"
    }
    val marks = if (r.result(r.index) == null && !r.assisted) {
        r.outcomes.orEmpty() + (r.index.toString() to outcome)
    } else r.outcomes
    val next = r.copy(correct = correct,assisted = !first,feedback = feedback,outcomes = marks,
        independent = r.independent + if (first) 1 else 0)
    if (r.retry || r.assisted) return dialogue(next)
    val stats = journey.stats
    val recent = (stats.recent - e.recallKey()) + e.recallKey()
    return copy(journey = journey.copy(active = next,streaks = journey.streaks + (e.recallKey() to level),
        stats = stats.copy(answered = stats.answered+1,unaided = stats.unaided + if (first) 1 else 0,
            recent = recent.takeLast(5))))
}

fun Study.nextReply(): Study {
    val r = journey.active ?: return this
    if (!r.correct) return this
    val next = r.copy(index = r.index+1,correct = false,assisted = false,draft = "",feedback = null)
    if (!next.finished || r.scene == null || r.branch == null) return dialogue(next)
    val path = "${r.scene}/${r.branch}"
    val stats = journey.stats
    val best = stats.best + (path to maxOf(stats.best[path] ?: 0,r.independent))
    return copy(journey = journey.copy(active = next,endings = journey.endings + path,stats = stats.copy(best = best)))
}

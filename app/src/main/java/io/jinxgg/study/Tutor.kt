package io.jinxgg.study

// Only reviewed prompt IDs can enter a transcript. The surrounding situation is an exercise.
data class TutorScene(val id: String, val title: String, val setting: String, val nodes: List<TutorNode>)
data class TutorNode(
    val partner: String, val cue: String, val why: String,
    val picks: List<Reply>, val corrections: Map<String,String>
)
data class Reply(val answer: String, val next: Int)
data class Turn(val node: Int, val answer: String, val assisted: Boolean)
data class Chat(
    val scene: String, val node: Int = 0, val turns: List<Turn> = emptyList(),
    val draft: String = "", val hint: Boolean = false, val feedback: String? = null
) {
    fun topic(c: Course) = c.tutor.first { it.id == scene }
    fun prompt(c: Course) = topic(c).nodes[node]
    fun finished(c: Course) = prompt(c).picks.isEmpty()
}

private fun Entry.accepts(input: String) = Step("translate",id).matches(this,input)
private fun Entry.memoryKey() = "$id/$revision"

data class DailyCard(val id: String, val reason: String)
data class Plan(
    val day: Long, val cards: List<DailyCard>, val answers: List<Boolean> = emptyList(),
    val draft: String = "", val showing: Boolean = false
) {
    val index get() = answers.size - if (showing) 1 else 0
    val current get() = cards.getOrNull(index)
    val score get() = answers.count { it }
}

data class Coach(
    val active: Chat? = null, val history: List<Chat> = emptyList(),
    val weak: Set<String> = emptySet(), val memory: Map<String,Progress> = emptyMap(),
    val plan: Plan? = null, val returns: Int = 0, val retained: Int = 0,
    val lastDay: Long? = null, val streak: Int = 0, val best: Int = 0,
    val days: Int = 0, val perfect: Boolean = false
) {
    fun currentStreak(day: Long) = if (lastDay != null && day - lastDay in 0L..1L) streak else 0
    val awards get() = listOfNotNull(
        "First exchange".takeIf { history.isNotEmpty() }, "First day".takeIf { days > 0 },
        "Clean sweep".takeIf { perfect }, "Three days running".takeIf { best >= 3 }
    )
    fun needsWork(e: Entry) = e.memoryKey() in weak
    fun start(c: Course, scene: String): Coach {
        if (active?.finished(c) == false || c.tutor.none { it.id == scene }) return this
        return copy(active = Chat(scene))
    }

    fun reply(c: Course, value: String): Coach {
        val chat = active ?: return this
        val node = chat.prompt(c)
        if (node.picks.isEmpty() || value.isBlank()) return this
        val pick = node.picks.firstOrNull { c.entry(it.answer).accepts(value) }
        if (pick == null) {
            val known = c.items.firstOrNull { it.accepts(value) }
            val message = node.corrections[known?.id]
                ?: known?.let { "“${it.meaning}” is a different response. ${node.why}" }
                ?: "I can’t verify this wording. Check word breaks or show the documented replies."
            return copy(active = chat.copy(draft = value, feedback = message))
        }
        val assisted = chat.hint || chat.feedback != null
        val next = Chat(chat.scene,pick.next,chat.turns + Turn(chat.node,pick.answer,assisted))
        return copy(active = next,
            weak = if (assisted) weak + c.entry(pick.answer).memoryKey() else weak,
            history = if (next.finished(c)) (listOf(next) + history).take(10) else history)
    }

    // Only a later calendar day's first attempt in this queue contributes to retention.
    // Lesson progress seeds priorities but keeps its own due dates and active session.
    fun grade(c: Course, day: Long, value: String, reveal: Boolean = false): Coach {
        val p = plan ?: return this
        val card = p.current ?: return this
        if (p.day != day || p.showing || (!reveal && value.isBlank())) return this
        val e = c.entry(card.id)
        val key = e.memoryKey()
        val previous = memory[key]
        val correct = !reveal && e.accepts(value)
        val stage = if (correct) minOf(5,(previous?.stage ?: 0)+1) else 0
        val date = Progress(stage,day + listOf(1,1,3,7,14,30)[stage])
        val results = p.answers + correct
        val updated = copy(
            plan = p.copy(answers = results, showing = true, draft = value),
            memory = memory + (key to date), weak = if (correct) weak - key else weak + key,
            returns = returns + if (previous != null) 1 else 0,
            retained = retained + if (previous != null && correct) 1 else 0
        )
        if (results.size != p.cards.size) return updated
        val run = if (lastDay == day-1) streak+1 else 1
        return updated.copy(lastDay = day, streak = run, best = maxOf(best,run), days = days+1,
            perfect = perfect || results.all { it })
    }

    fun advancePlan(): Coach = if (plan?.showing != true) this
        else copy(plan = plan.copy(showing = false,draft = ""))
}

fun Study.dailyPlan(c: Course, day: Long): Plan {
    coach.plan?.takeIf { it.day >= day }?.let { return it }
    data class Pick(val card: DailyCard, val priority: Int, val due: Long)
    val choices = c.items.mapNotNull { e ->
        val key = e.memoryKey()
        val scheduled = coach.memory[key]
        val lesson = progress["$key/type"]
        if (scheduled != null && scheduled.due > day) return@mapNotNull null
        // Never introduce an early repeat from an upcoming lesson review.
        if (scheduled == null && lesson != null && lesson.due > day && !coach.needsWork(e)) return@mapNotNull null
        val rank = when {
            coach.needsWork(e) || (scheduled == null && recall(e) == 0) -> 0
            scheduled != null || lesson != null -> 1
            e.id in saved -> 2
            recall(e) != null -> 3
            else -> 4
        }
        val reason = listOf("Needs practice","Review due","Bookmarked","Conversation practice","New")[rank]
        Pick(DailyCard(e.id,reason),rank,scheduled?.due ?: lesson?.due ?: day)
    }
    return Plan(day,choices.sortedWith(compareBy({ it.priority },{ it.due })).take(5).map { it.card })
}

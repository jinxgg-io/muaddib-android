package io.jinxgg.study

// Only reviewed prompt IDs can enter a transcript. The surrounding situation is an exercise.
data class TutorScene(val id: String, val title: String, val setting: String, val nodes: List<TutorNode>, val role: String? = null) {
    fun length(): Int {
        var count = 0
        var item = nodes.first()
        while (item.picks.isNotEmpty()) {
            item = nodes[item.picks.first().next]
            count++
        }
        return count
    }
    fun goalCount() = nodes.count { it.picks.isEmpty() }
}
data class TutorNode(
    val partner: String, val cue: String, val why: String,
    val picks: List<Reply>, val corrections: Map<String,String>, val stage: String? = null
)
data class Reply(val answer: String, val next: Int)
data class Turn(val node: Int, val answer: String, val assisted: Boolean, val spoken: Boolean = false)
data class Chat(
    val scene: String, val node: Int = 0, val turns: List<Turn> = emptyList(),
    val draft: String = "", val hint: Boolean = false, val feedback: String? = null,
    val speaking: Boolean = false, val intent: String? = null
) {
    fun topic(c: Course) = (c.tutor + c.expeditions).first { it.id == scene }
    fun select(c: Course, id: String): Chat {
        if (!speaking || prompt(c).picks.none { it.answer == id }) return this
        // Revealing the model reply also counts as help if the learner switches to typing.
        return copy(intent = id,hint = true)
    }
    fun summary(): String {
        val typed = turns.filterNot { it.spoken }
        return listOfNotNull(
            if (typed.isNotEmpty()) "${typed.count { !it.assisted }} / ${typed.size} unaided" else null,
            if (typed.size < turns.size) "${turns.size-typed.size} spoken · self-reviewed" else null
        ).joinToString("  ·  ")
    }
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

data class Trails(
    val games: Map<String,Chat> = emptyMap(), val outcomes: Set<String> = emptySet()
) {
    fun reached(id: String) = outcomes.count { it.startsWith("$id/") }
}

data class Coach(
    val trails: Trails = Trails(),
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

    // Expeditions have independent checkpoints, so a short tutor scene can remain paused.
    fun startTrip(c: Course, id: String): Coach {
        if (c.expeditions.none { it.id == id } || trails.games[id]?.finished(c) == false) return this
        return copy(trails = trails.copy(games = trails.games + (id to Chat(id))))
    }
    fun chat(trip: String?) = if (trip == null) active else trails.games[trip]
    fun store(chat: Chat): Coach = when {
        chat.scene in trails.games -> copy(trails = trails.copy(games = trails.games + (chat.scene to chat)))
        chat.scene == active?.scene -> copy(active = chat)
        else -> this
    }

    fun confirm(c: Course, expected: Chat, recorded: Boolean): Coach {
        val chat = trails.games[expected.scene] ?: active ?: return this
        if (!recorded || chat != expected || !chat.speaking || chat.intent == null) return this
        val pick = chat.prompt(c).picks.firstOrNull { it.answer == chat.intent } ?: return this
        return progress(c,chat,pick,spoken = true)
    }

    fun reply(c: Course, value: String, trip: String? = null): Coach {
        val chat = chat(trip) ?: return this
        if (chat.speaking) return this
        val node = chat.prompt(c)
        if (node.picks.isEmpty() || value.isBlank()) return this
        val pick = node.picks.firstOrNull { c.entry(it.answer).accepts(value) }
        if (pick == null) {
            val known = c.items.firstOrNull { it.accepts(value) }
            val message = node.corrections[known?.id]
                ?: known?.let { "“${it.meaning}” is a different response. ${node.why}" }
                ?: "I can’t verify this wording. Check word breaks or show the documented replies."
            return store(chat.copy(draft = value, feedback = message))
        }
        return progress(c,chat,pick,spoken = false)
    }

    private fun progress(c: Course, chat: Chat, pick: Reply, spoken: Boolean): Coach {
        val assisted = !spoken && (chat.hint || chat.feedback != null)
        val turn = Turn(chat.node,pick.answer,assisted,spoken)
        val next = Chat(chat.scene,pick.next,chat.turns + turn,speaking = spoken)
        val updated = store(next).copy(weak = if (assisted) weak + c.entry(pick.answer).memoryKey() else weak)
        if (!next.finished(c)) return updated
        val results = if (next.scene in trails.games) updated.trails.copy(
            outcomes = trails.outcomes + "${next.scene}/${next.node}") else updated.trails
        return updated.copy(trails = results,history = (listOf(next) + history).take(10))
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

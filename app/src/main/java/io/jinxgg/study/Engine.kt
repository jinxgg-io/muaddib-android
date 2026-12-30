package io.jinxgg.study

import java.text.Normalizer
import java.time.LocalDate
import java.util.Locale

data class Entry(
    val id: String, val revision: Int, val text: String, val meaning: String,
    val stress: String, val usage: String, val cue: String, val page: Int? = null,
    val document: String? = null
) {
    val isGrammar get() = id.startsWith("G_")
    fun source(course: Course) = when {
        page == null -> course.source
        document != null -> "https://dedalvs.com/work/$document#page=$page"
        "_DUNE2_" in id -> "https://dedalvs.com/work/dune-part-two/master_dune2_dialogue.pdf#page=$page"
        else -> "https://dedalvs.com/work/dune/master_dune_dialogue.pdf#page=$page"
    }
    fun credits(course: Course) = when {
        page == null -> course.credits
        isGrammar -> "Chakobsa Reference Grammar · David J. Peterson · PDF p. $page"
        document?.startsWith("dune/") == true -> "Fremen battle cries · David J. Peterson · PDF p. $page"
        document != null -> "Dune Part Two · Background dialogue · PDF p. $page"
        "_DUNE2_" in id -> "Dune Part Two · David J. Peterson & Jessie Sams · p. $page"
        else -> "Dune · David J. Peterson · p. $page"
    }
}
val tracks = listOf("Foundations","Dialogue","Grammar","Build")
data class Lesson(
    val title: String, val goal: String, val steps: List<Step>,
    val track: String? = null, val table: List<String>? = null
)
data class Passage(val page: Int, val mentions: Int, val note: String)

data class Book(
    val number: Int, val title: String, val url: String, val focus: String,
    val isbn: String, val passages: List<Passage>, val scenes: Map<String,String>
) {
    val mentions get() = passages.sumOf { it.mentions }
    fun includes(term: Term) = term.id in scenes
}

data class Course(
    val lessons: List<Lesson>, val items: List<Entry>, val source: String,
    val credits: String, val category: String, val audio: Map<String,String>,
    val reference: List<Term>, val audioBytes: Long, val books: List<Book>,
    val spellings: Map<String,List<String>> = emptyMap(),
    val practice: Map<String,Practice> = emptyMap(),
    val listening: List<List<String>> = emptyList(),
    val expeditions: List<TutorScene> = emptyList(),
    val tutor: List<TutorScene> = emptyList(),
    val timingFocus: List<TimingFocus> = emptyList(),
    val vowelFocus: List<VowelFocus> = emptyList(),
    val conversations: List<Conversation> = emptyList(),
    val expanded: List<ExpandedSource> = emptyList()
) {
    val spoken get() = items.filterNot { it.isGrammar }
    fun dictionary() = spoken.map {
        Term(it.id,it.text,it.meaning,"Film",it.credits(this) + " · " + it.id,
            it.source(this),it.usage,it.stress,it.id,aliases = spellings[it.id])
    } + reference
    fun entry(id: String) = items.first { it.id == id }
    fun templates() = lessons.flatMap { it.steps }.filter { it.kind != "show" }
}

data class ScreenCredit(val cut: String, val timecode: String, val speaker: String)

data class Term(
    val id: String, val text: String, val meaning: String, val category: String,
    val location: String, val url: String, val note: String, val stress: String?, val clip: String?,
    val family: String? = null, val aliases: List<String>? = null, val screen: ScreenCredit? = null
) {
    val evidence: String? get() = when {
        category != "Film" -> null
        screen != null -> "On screen · ${screen.cut} · ${screen.timecode} · ${screen.speaker}"
        id.startsWith("CCE_") -> "Creator phrase guide"
        clip == null -> "Written source · screen use unchecked"
        else -> "Production recording · screen use unchecked"
    }
    val isLesson get() = !id.startsWith("ref_")
    val isBook get() = category == "Literary" || category == "Fremen" || category == "Novel"
    val isDialogue get() = url.contains("/walla/") || url.contains("/battlecries.pdf")
    val label get() = when {
        category == "Grammar" -> "Grammar · written"
        id.startsWith("ref_written_") -> if (clip == null) "Film · written" else "Film · phrase"
        isDialogue && !isLesson -> "Film · dialogue"
        isLesson -> "Film · lesson"
        category == "Film" -> "Film · word"
        category == "Novel" -> "Novel vocabulary"
        category == "Literary" -> "Literary Chakobsa"
        else -> "Fremen terminology"
    }
}

val collections = listOf("All","Film","Books","Lessons","Dialogue","Grammar","Literary","Fremen")

// A relaxed lookup must never relax the spelling rules for scored answers.
private fun lookupKey(value: String) = Normalizer.normalize(value, Normalizer.Form.NFD)
    .lowercase(Locale.ROOT).filter(Char::isLetterOrDigit)

fun List<Term>.families() = mapNotNull { it.family }.distinct()
fun List<Term>.lookup(query: String, collection: String, saved: Set<String>? = null, book: Book? = null, family: String? = null): List<Term> {
    val q = lookupKey(query)
    return asSequence().filter {
        (collection == "All" || collection == it.category || (collection == "Lessons" && it.isLesson)
            || (collection == "Dialogue" && it.isDialogue)
            || (collection == "Books" && it.isBook && (book == null || book.includes(it)))) &&
            (saved == null || it.id in saved) && (collection != "Grammar" || family == null || it.family == family)
    }.mapNotNull { term ->
        val form = lookupKey(term.text)
        val meaning = lookupKey(term.meaning)
        val rank = when {
            q.isEmpty() && collection == "Books" -> when (term.category) {
                "Literary" -> 0
                "Fremen" -> 1
                else -> 2
            }
            q.isEmpty() || form == q -> 0
            term.aliases?.any { lookupKey(it) == q } == true -> 1
            term.family?.let { lookupKey(it) } == q -> 1
            meaning == q -> 1
            form.startsWith(q) -> 2
            meaning.startsWith(q) -> 3
            q in form || q in meaning -> 4
            term.category == "Literary" && q == "chakobsa" -> 5
            else -> return@mapNotNull null
        }
        Triple(rank,form,term)
    }.sortedWith(compareBy({ it.first }, { it.second })).map { it.third }.toList()
}

data class Step(
    val kind: String, val id: String, val options: List<String>? = null,
    val slot: Int? = null, val prompt: String? = null
) {
    val isTyped get() = kind in typedKinds
    val isBank get() = kind == "order" || kind == "build"
    fun words(e: Entry) = e.text.lowercase(Locale.ROOT).split(" ")
    fun gap(e: Entry) = words(e).mapIndexed { i,w -> if (i == slot) "____" else w }.joinToString(" ")
    fun matches(e: Entry, value: String) = when (kind) {
        "type" -> normal(value) == normal(e.text)
        "translate", "inflect" -> sentenceKey(value) == sentenceKey(e.text)
        else -> value == solution(e)
    }
    fun key(e: Entry) = "$id/${e.revision}/$kind"
    fun solution(e: Entry) = when (kind) {
        "gap" -> words(e)[requireNotNull(slot)]
        "build" -> words(e).joinToString(" ")
        "read" -> e.meaning
        "stress" -> e.stress
        else -> e.text
    }
    fun question(e: Entry) = when (kind) {
        "transform", "inflect" -> requireNotNull(prompt)
        "translate", "gap", "build" -> e.meaning
        "read" -> "What does this mean?"
        "stress" -> "Which syllables carry the stress?"
        else -> e.cue
    }
}

val typedKinds = setOf("type","translate","inflect")

// Keep word boundaries in new translation drills. Existing typing grades stay unchanged.
private fun sentenceKey(text: String) = Normalizer.normalize(text, Normalizer.Form.NFC)
    .trim().trimEnd('.', '?', '!').trim().lowercase(Locale.ROOT).split(Regex("\\s+")).joinToString(" ")

data class Progress(val stage: Int, val due: Long)
data class Run(
    val lesson: Int, // -1 is the due queue
    val steps: List<Step>,
    val index: Int = 0,
    val draft: String = "",
    val hinted: Boolean = false,
    val correct: Boolean? = null,
    val first: Map<String, Boolean> = emptyMap()
) {
    val step get() = steps.getOrNull(index)
    fun title(course: Course) = course.lessons.getOrNull(lesson)?.title ?: "Daily review"
}

fun normal(value: String): String = Normalizer.normalize(value, Normalizer.Form.NFC)
    .lowercase(Locale.ROOT).filterNot { it.isWhitespace() }.trimEnd('.', '?', '!')

data class Study(
    val progress: Map<String, Progress> = emptyMap(),
    val completed: Set<Int> = emptySet(),
    val saved: Set<String> = emptySet(),
    val run: Run? = null,
    val heard: Int = 0, val understood: Int = 0,
    val coach: Coach = Coach(),
    val cueVotes: CueVotes = CueVotes(),
    val journey: Journey = Journey()
) {
    fun due(course: Course, today: Long) = course.templates().filter {
        (progress[it.key(course.entry(it.id))]?.due ?: Long.MAX_VALUE) <= today
    }.sortedBy { !it.isTyped }

    fun start(course: Course, lesson: Int, today: Long): Study {
        val questions = if (lesson == -1) due(course, today) else course.lessons[lesson].steps
        if (questions.isEmpty()) return this
        val steps = questions.map { step ->
            val options = step.options?.shuffled()
            // Never hand the learner an already assembled sentence.
            if (step.isBank && options != null) {
                val e = course.entry(step.id)
                val solved = options.take(step.words(e).size).joinToString(" ") == step.solution(e)
                if (solved) step.copy(options = options.drop(1) + options.first()) else step.copy(options = options)
            } else step.copy(options = options)
        }
        return copy(run = Run(lesson, steps))
    }

    fun answer(course: Course, value: String, today: Long): Study {
        val r = run ?: return this
        val s = r.step ?: return this
        if (r.correct != null || s.kind == "show") return this
        val entry = course.entry(s.id)
        val correct = s.matches(entry,value)
        val next = r.copy(correct = correct, draft = value)
        val key = s.key(entry)
        if (key in r.first) return copy(run = next)
        val independent = correct && !r.hinted
        val old = progress[key]
        val stage = if (independent) ((old?.stage ?: 0) + 1).coerceAtMost(5) else 0
        val interval = listOf(1L, 1L, 3L, 7L, 14L, 30L)[stage]
        val updated = if (old != null && old.due > today) progress
            else progress + (key to Progress(stage, today + interval))
        val queue = r.steps.toMutableList()
        if (!independent) queue.add((r.index + 2).coerceAtMost(queue.size), s)
        return copy(progress = updated, run = next.copy(steps = queue, first = r.first + (key to independent)))
    }

    fun advance(): Study {
        val r = run ?: return this
        if (r.step == null || (r.step?.kind != "show" && r.correct == null)) return this
        val next = r.copy(index = r.index + 1, draft = "", hinted = false, correct = null)
        val finish = next.step == null && r.lesson >= 0
        return copy(run = next, completed = if (finish) completed + r.lesson else completed)
    }

    fun nextDate() = progress.values.minOfOrNull { it.due }?.let { LocalDate.ofEpochDay(it) }
}

// v0.2.0 cannot export its private database. Only carry over the user's own selections.
// No past answers are inferred. Existing review dates and active attempts always win.
fun Study.markPrevious(course: Course, lessons: Set<Int>, bookmarks: Set<String>, today: Long): Study {
    val added = lessons.filter { it in course.lessons.indices && it !in completed }.toSet()
    val schedule = added.flatMap { course.lessons[it].steps }.filter { it.kind != "show" }
        .associate { it.key(course.entry(it.id)) to Progress(0, today + 1) }
    val untouched = run != null && run.lesson in added && run.index == 0 &&
        run.draft.isEmpty() && run.first.isEmpty() && run.correct == null && !run.hinted
    return copy(completed = completed + added, saved = saved + bookmarks.intersect(course.items.map { it.id }.toSet()),
        progress = schedule + progress, run = if (untouched) null else run)
}

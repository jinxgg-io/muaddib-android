package io.jinxgg.study

import com.google.gson.Gson
import org.junit.Assert.*
import org.junit.Test
import java.io.File

class EngineTest {
    private val gson = Gson()
    private val course = gson.fromJson(File("../apple/MuadDib.swiftpm/Resources/course.json").readText(),Course::class.java)
    private val a = Step("type","CCE_1")
    private val b = Step("type","CCE_3")
    private val key = a.key(course.entry(a.id))
    private fun typing() = Study(run = Run(0,listOf(a,b)))

    @Test fun dictionarySearchAndBookmarksKeepSourcesSeparate() {
        val all = course.dictionary()
        assertEquals(1154,all.size)
        assertEquals(765,all.lookup("","Film").size)
        assertEquals(116,all.lookup("","Lessons").size)
        assertEquals(256,all.lookup("","Dialogue").size)
        assertEquals(196,all.lookup("","Grammar").size)
        assertTrue(all.lookup("","Grammar").all { it.clip == null })
        assertEquals("un-kairi",all.lookup("un kairi","Grammar").first().text)
        assertTrue(all.lookup("water","Grammar").any { it.text == "is-kaira" })
        assertEquals(9,all.lookup("","Literary").size)
        assertEquals(94,all.lookup("","Fremen").size)
        assertEquals("ekkeri",all.lookup("water","Film").first().text)
        val matches = all.lookup("MUAD-DIB","Fremen")
        assertEquals(listOf("Muad’Dib","Quizara Tafwid"),matches.map { it.text })
        val mouse = matches.first()
        assertNull(mouse.clip)
        assertTrue(all.lookup("","Literary").none { it.isLesson || it.clip != null })
        course.audio.keys.forEach { audioUrl(it) }
        val state = Study(saved = setOf("CCE_1",mouse.id)).start(course,0,9)
        val restored = gson.fromJson(gson.toJson(state),Study::class.java)
        assertEquals(listOf(mouse),all.lookup("","Fremen",restored.saved))
        assertEquals(state,restored)
    }

    @Test fun booksLinkScenesWithoutDuplicatingCardsOrCreatingFilmAudio() {
        val all = course.dictionary()
        val books = all.lookup("","Books")
        assertEquals(193,books.size)
        assertEquals(all.lookup("","Literary"),all.lookup("Chakobsa","Books"))
        assertTrue(books.all { it.clip == null && it.stress == null && !it.isLesson })
        assertEquals(400, course.books.sumOf { it.scenes.size })
        assertEquals(listOf(152,45,73,45,48,37), course.books.map { all.lookup("","Books",book = it).size })
        val third = course.books[2]
        assertEquals("Ghanima",all.lookup("","Books",book = third).first().text)
        assertEquals("Fremen",all.lookup("Ulot","Books",book = course.books[3]).single().category)
        assertTrue(all.lookup("Ulot","Literary").isEmpty())
        val spice = all.lookup("melange","Books",book = third).single()
        assertEquals(listOf(spice),all.lookup("","Books",setOf(spice.id),course.books[1]))
        assertEquals(listOf(spice),all.lookup("","Books",setOf(spice.id),course.books.last()))
        assertEquals("Sietch",all.lookup("Sietch","Books",book = course.books[0]).first().text)
        assertEquals("Ghanima",all.lookup("Ghanima","Books",book = course.books.first()).first().text)
        assertEquals(listOf(12,2,6,0,5,0),course.books.map { it.mentions })
        assertEquals(23,course.books.sumOf { it.passages.size })
        assertEquals(14,third.passages.first().page)
        assertEquals("ref_fremen_shadout",all.lookup("Shadout","Literary").single().id)
        assertEquals("ref_literary_miseces_preja",all.lookup("Miseces prejia","Literary").single().id)
        assertEquals("Fremen",all.lookup("Kanawa","Books",book = course.books[3]).single().category)
        assertTrue(all.lookup("Secher Nbiw","Literary").isEmpty())
        assertTrue(all.lookup("Scattering","Books",book = third).isEmpty())
        assertEquals(books.map { it.id }.toSet(), course.books.flatMap { all.lookup("","Books",book = it) }.map { it.id }.toSet())
    }

    @Test fun productionIndexMatchesTheShippedCatalogue() {
        val rows = File("../docs/film-index.csv").readLines().drop(1).map { it.split(',') }
        assertEquals(207,rows.size)
        val index = rows.associateBy { it[2] }
        assertEquals(rows.size,index.size)
        val forms = course.reference.filter { it.clip != null && it.id.startsWith("ref_film_") }.groupingBy { it.clip }.eachCount()
        val lessons = course.lessons.flatMapIndexed { i, lesson ->
            lesson.steps.filter { it.kind == "show" }.map { it.id to (i+1).toString() }
        }.toMap()
        for ((id,row) in index) {
            assertEquals(lessons[id] ?: "",row[3])
            assertEquals(forms[id] ?: 0,row[4].toInt())
            assertEquals(if (id == DialogueClip) "1" else "0",row[5])
        }
        for (term in course.dictionary().filter { it.clip?.startsWith("CCE_") == false && !it.isDialogue }) {
            val row = index.getValue(term.clip!!)
            assertTrue(term.url.endsWith("#page=" + row[1]))
            assertEquals(if (row[2].contains("_DUNE2_")) "2" else "1",row[0])
        }
    }

    @Test fun backgroundDialogueHasMatchingSourcesAndAudio() {
        val rows = File("../docs/dialogue-index.csv").readLines().drop(1).map { it.split(',') }
        val index = rows.associateBy { it[0] }
        assertEquals(313,index.size)
        assertEquals(rows.size,index.size)
        val used = course.dictionary().lookup("","Dialogue").associateBy { it.clip!! }
        assertEquals(index.filterValues { it[3] in listOf("lesson","reference") }.keys,used.keys)
        for ((id,row) in index) {
            assertEquals(id in used,id in course.audio)
            val term = used[id] ?: continue
            assertEquals(term.isLesson,row[3] == "lesson")
            assertEquals("https://dedalvs.com/work/${row[1]}#page=${row[2]}",term.url)
            val folder = if (row[1].startsWith("dune/")) "dune" else "dune-part-two/walla"
            assertEquals("https://dedalvs.com/work/$folder/audio/$id.mp3",audioUrl(id))
        }
    }

    @Test fun sentenceDraftAndWrongOrderSurviveRecreation() {
        val lesson = course.lessons.indexOfFirst { l -> l.steps.any { it.kind == "order" } }
        val run = Study().start(course,lesson,2).run!!
        val step = run.steps.first { it.kind == "order" }
        val words = step.options!!
        val answer = course.entry(step.id).text
        assertNotEquals(answer, words.joinToString(" "))
        val draft = Study(run = Run(lesson,listOf(step),draft = words.first()))
        assertEquals(draft,gson.fromJson(gson.toJson(draft),Study::class.java))
        val retry = draft.answer(course,words.joinToString(" "),2)
        assertEquals(false,retry.run!!.correct)
        assertEquals(true,retry.advance().answer(course,answer,2).run!!.correct)
        assertEquals(listOf(step),retry.due(course,3).map { it.copy(options = words) })
    }

    @Test fun creatorAudioOnly() {
        assertEquals(152, course.items.size)
        assertEquals(116, course.spoken.size)
        assertEquals(74,course.lessons.size)
        assertEquals(40,course.templates().count { it.kind == "order" })
        assertEquals(433,course.audio.size)
        course.spoken.forEach {
            val base = when {
                it.document?.contains("/walla/") == true -> "dune-part-two/walla"
                it.page == null -> "dune-part-two/misc"
                "_DUNE2_" in it.id -> "dune-part-two"
                else -> "dune"
            }
            assertEquals("https://dedalvs.com/work/$base/audio/${it.id}.mp3", audioUrl(it.id))
            if (it.page != null) assertTrue(it.source(course).endsWith("#page=${it.page}"))
        }
        assertEquals("https://dedalvs.com/work/dune-part-two/audio/STILGAR_DUNE2_157.mp3", audioUrl(DialogueClip))
        for (invalid in listOf("GROUP_ROYALTYADR_18","SC14_../_DUNE2_1","G_ne","CCE_0", "CCE_21", "../other", "https://example.com")) {
            assertTrue(runCatching { audioUrl(invalid) }.isFailure)
        }
    }

    @Test fun previousPreviewIsAdditiveAndStartsFreshReviews() {
        val first = Study(saved = setOf("CCE_1")).start(course,0,9)
        val restored = first.markPrevious(course,setOf(0,100),setOf("CCE_3","invalid"),9)
        assertEquals(setOf(0),restored.completed)
        assertEquals(setOf("CCE_1","CCE_3"),restored.saved)
        assertNull(restored.run)
        assertTrue(restored.due(course,9).isEmpty())
        assertEquals(5,restored.due(course,10).size)
        assertTrue(restored.progress.values.all { it == Progress(0,10) })
        assertEquals(restored,restored.markPrevious(course,setOf(0),emptySet(),12))
        val active = first.advance().answer(course,"Hello",9)
        val merged = active.markPrevious(course,setOf(0),emptySet(),14)
        assertEquals(active.run,merged.run)
        assertEquals(Progress(1,10),merged.progress["CCE_1/1/read"])
    }

    @Test fun auditSeparatesContextClipsFromScreenClaims() {
        val audit = File("../docs/film-audit.csv").readLines().drop(1)
        assertEquals(140,audit.size)
        assertEquals(140,audit.map { it.split(',')[1] }.distinct().size)
        for (line in audit) {
            val row = line.split(',')
            assertEquals(row[2] in listOf("indexed","reference"),row[1] in course.audio)
            assertEquals("unchecked",row.last())
        }
        val terms = course.dictionary()
        assertTrue(terms.lookup("","Film").all { it.evidence != null })
        assertEquals("Qithlas-ha",terms.lookup("Qithlasha","Film").first().text)
        assertEquals("Mwaddib",terms.lookup("Muad’Dib","Film").first().text)
        assertEquals("PAUL_DUNE2_154A",terms.first { it.id == "ref_written_addaamreshiiazaanta" }.clip)
        assertEquals(11,terms.families().size)
        assertEquals(12,terms.lookup("","Grammar",family="ekkeri").size)
        assertEquals(46,terms.lookup("shuna","Grammar").count { it.family == "shuna" })
        assertEquals(49,terms.lookup("","Grammar",family="nakala").size)
        assertTrue(terms.lookup("","Grammar",family="Pronouns").all { it.clip == null })
    }

    @Test fun buildHasOneDecoyAndIndependentScores() {
        val deck = course.lessons.filter { it.track == "Build" }.flatMap { it.steps }
        for (kind in listOf("gap","build","translate","transform","inflect")) {
            assertEquals(36,deck.count { it.kind == kind })
        }
        val q = deck.first()
        val entry = course.entry(q.id)
        assertEquals("____ omiith",q.gap(entry))
        assertEquals("she",q.solution(entry))
        val translate = deck.first { it.id == q.id && it.kind == "translate" }
        assertFalse(translate.matches(entry,"sheomiith"))
        assertTrue(translate.matches(entry," She  OMIITH! "))
        val start = Study().start(course,50,5)
        for (step in start.run!!.steps.filter { it.kind == "build" }) {
            val e = course.entry(step.id)
            val words = step.words(e)
            val tiles = step.options!!
            assertEquals(1,(tiles - words.toSet()).size)
            assertNotEquals(words,tiles.take(words.size))
            val restored = start.copy(run = Run(50,listOf(step),draft = tiles[0]))
            assertEquals(restored,gson.fromJson(gson.toJson(restored),Study::class.java))
        }
        val legacy = gson.fromJson("""{"kind":"type","id":"CCE_1"}""",Step::class.java)
        assertTrue(legacy.matches(course.entry(legacy.id),"sa fadla"))
        assertEquals(526,course.templates().map { it.key(course.entry(it.id)) }.distinct().size)
    }

    @Test fun matching() {
        assertTrue(typing().answer(course,"  sA FAD LA ",0).run!!.correct!!)
        assertFalse(typing().answer(course,"sa faadla",0).run!!.correct!!)
        assertNotEquals(normal("Chivrassha"),normal("Chivrasha"))
    }
    @Test fun wrongStressIsWrong() {
        val stress = course.templates().first { it.kind == "stress" }
        val s = Study(run = Run(0,listOf(stress))).answer(course,"SA fad-la",0)
        assertFalse(s.run!!.correct!!)
    }
    @Test fun hintsRepeatOnceAndCannotEarnCreditOnRetry() {
        val r = Run(0,listOf(a,b),hinted = true)
        val s = Study(run = r).answer(course,"Sa fadla",3)
        assertEquals(listOf(a,b,a),s.run!!.steps)
        assertEquals(Progress(0,4),s.progress[key])
        val end = s.advance().answer(course,"Chivrassha",3).advance().answer(course,"Sa fadla",3).advance()
        assertEquals(false,end.run!!.first[key])
        assertNull(end.run!!.step)
        assertEquals(s.progress[key],end.progress[key])
    }
    @Test fun datesAndCap() {
        var s = typing()
        var day = 12L
        listOf(1,3,7,14,30,30).forEach {
            s = s.copy(run = typing().run).answer(course,"Sa fadla",day)
            day += it
            assertEquals(day,s.progress[key]?.due)
            assertTrue(s.due(course,day-1).isEmpty())
            assertEquals(listOf(a),s.due(course,day))
        }
        val early = s.copy(run = typing().run).answer(course,"",day-1)
        assertEquals(s.progress,early.progress)
        val miss = s.copy(run = typing().run).answer(course,"",day)
        assertEquals(Progress(0,day+1),miss.progress[key])
    }
    @Test fun checkpointAndDoubleTap() {
        val s = typing().answer(course,"Sa fadla",2)
        assertEquals(s,s.answer(course,"wrong",2))
        assertEquals(s,gson.fromJson(gson.toJson(s),Study::class.java))
    }
    @Test fun allEncountersAndDueReview() {
        var s = Study()
        for (i in course.lessons.indices + (-1)) {
            val today = if (i == -1) 3L else 2L
            s = s.start(course,i,today)
            assertEquals(i,s.run!!.lesson)
            while (true) {
                val step = s.run!!.step ?: break
                val correct = step.solution(course.entry(step.id))
                s = s.answer(course,correct,today).advance()
            }
        }
        assertEquals(course.lessons.indices.toSet(),s.completed)
        assertEquals(526,s.progress.size)
        assertTrue(s.progress.values.all { it == Progress(2,6) })
    }
}

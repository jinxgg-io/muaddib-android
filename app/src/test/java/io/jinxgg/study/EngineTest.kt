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

    @Test fun creatorAudioOnly() {
        assertEquals(32, course.items.size)
        assertEquals(33,course.audio.size)
        course.items.forEach {
            val base = when {
                it.page == null -> "dune-part-two/misc"
                "_DUNE2_" in it.id -> "dune-part-two"
                else -> "dune"
            }
            assertEquals("https://dedalvs.com/work/$base/audio/${it.id}.mp3", audioUrl(it.id))
            if (it.page != null) assertTrue(it.source(course).endsWith("#page=${it.page}"))
        }
        assertEquals("https://dedalvs.com/work/dune-part-two/audio/STILGAR_DUNE2_157.mp3", audioUrl(DialogueClip))
        for (invalid in listOf("CCE_0", "CCE_21", "../other", "https://example.com")) {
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
        assertEquals(66,s.progress.size)
        assertTrue(s.progress.values.all { it == Progress(2,6) })
    }
}

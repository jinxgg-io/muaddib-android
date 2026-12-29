package io.jinxgg.study

import com.google.gson.Gson
import java.io.File
import org.junit.Assert.*
import org.junit.Test

class ParityTest {
    private data class Case(
        val name: String, val id: String, val kind: String, val input: String, val hint: Boolean,
        val stage: Int, val due: Long, val correct: Boolean, val next: Int, val date: Long, val retry: Boolean
    )

    @Test fun sharedScoringCases() {
        val gson = Gson()
        val course = gson.fromJson(File("../apple/MuadDib.swiftpm/Resources/course.json").readText(),Course::class.java)
        val cases = gson.fromJson(File("../tests/shared/scoring.json").readText(),Array<Case>::class.java)
        assertTrue(cases.isNotEmpty())
        for (c in cases) {
            val step = course.templates().single { it.id == c.id && it.kind == c.kind }
            val key = step.key(course.entry(c.id))
            val state = Study(progress = mapOf(key to Progress(c.stage,c.due)),
                run = Run(0,listOf(step,Step("show","CCE_7")),hinted = c.hint))
            val scored = state.answer(course,c.input,100)
            val run = scored.run!!
            assertEquals(c.name,c.correct,run.correct)
            assertEquals(c.name,Progress(c.next,c.date),scored.progress[key])
            assertEquals(c.name,c.retry,run.steps.getOrNull(2) == step)
            assertEquals(c.name,scored,scored.answer(course,"",100))
            if (c.retry) {
                val retried = scored.advance().advance().answer(course,step.solution(course.entry(c.id)),100)
                assertEquals(c.name,scored.progress,retried.progress)
                assertEquals(c.name,run.first,retried.run!!.first)
            }
        }
        println("Passed ${cases.size} shared cases")
    }
}

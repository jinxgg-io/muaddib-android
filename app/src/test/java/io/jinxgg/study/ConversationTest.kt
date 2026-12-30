package io.jinxgg.study

import com.google.gson.Gson
import org.junit.Assert.*
import org.junit.Test
import java.io.File

class ConversationTest {
    private val gson = Gson()
    private val c = gson.fromJson(File("../apple/MuadDib.swiftpm/Resources/course.json").readText(),Course::class.java)
    private val gate = c.conversations.first()
    private val e = c.entry(gate.opening.answer)
    private fun restore(s: Study) = gson.fromJson(gson.toJson(s),Study::class.java)

    @Test fun allRoutesResumeAndLeaveLessonsAlone() {
        var s = gson.fromJson("""{"heard":4,"saved":["CCE_1"]}""",Study::class.java).start(c,0,1)
        val lesson = s.run
        assertEquals(0,s.journey.endings.size)
        for (scene in c.conversations) for ((n,path) in scene.routes.withIndex()) {
            s = s.dialogue(scene.start())
            assertEquals(s,s.nextReply())
            s = s.reply(c,c.entry(scene.opening.answer).text).nextReply()
            val run = s.journey.active!!
            assertTrue(run.choosing)
            s = restore(s.dialogue(run.choose(c,n)))
            path.steps.forEach { step ->
                assertEquals(step.answer,s.journey.active!!.turn!!.answer)
                s = s.reply(c,c.entry(step.answer).text)
                assertEquals(s,s.reply(c,"ignored"))
                s = s.nextReply()
            }
            assertTrue(s.journey.active!!.finished)
            assertEquals(3,s.journey.active!!.independent)
        }
        assertEquals(20,s.journey.endings.size)
        assertEquals(lesson,s.run)
        assertEquals(4,s.heard)
        assertEquals(setOf("CCE_1"),s.saved)
        assertTrue(s.progress.isEmpty())
    }

    @Test fun assistanceAndErrorsChangeRevisionButNeverReschedule() {
        val progress = mapOf(Step("type",e.id).key(e) to Progress(2,7))
        var s = Study(progress = progress,saved = setOf("CCE_1")).dialogue(gate.start())
        assertEquals(2,s.recall(e))
        s = s.reply(c,"wrong")
        assertFalse(s.journey.active!!.correct)
        s = restore(s.reply(c,e.text))
        assertEquals(0,s.recall(e))
        assertEquals(0,s.journey.active!!.independent)
        val revision = s.vocabulary(c,9).revision(c)!!
        assertEquals(e.id,revision.turn!!.answer)
        assertEquals(2,revision.turns.size)
        repeat(3) { s = s.dialogue(gate.start()).reply(c,e.text + "!") }
        assertEquals(3,s.recall(e))
        s = s.dialogue(gate.start()).reply(c,null).reply(c,e.text)
        assertEquals(0,s.recall(e))
        assertEquals(progress,s.progress)
        assertNull(Study().vocabulary(c,0).revision(c))
    }

    @Test fun wordDrillUsesVerifiedAudioAndSharedProgress() {
        val word = c.words().first { it.id.startsWith("ref_") }
        val s = Study(saved = setOf(word.id))
        val words = s.vocabulary(c,10,true)
        assertEquals(292,words.size)
        assertEquals(31,words.count { !it.entry.id.startsWith("ref_") })
        assertTrue(words.all { c.recording(it.entry.id) in c.audio })
        val r = words.revision(c,true)!!
        assertEquals(5,r.turns.map { it.answer }.toSet().size)
        assertEquals(word.id,r.turn!!.answer)
        var state = restore(s.dialogue(r))
        for (turn in r.turns) {
            assertEquals(3,turn.options.toSet().size)
            assertTrue(turn.answer in turn.options)
            state = state.reply(c,c.prompt(turn.answer).text).nextReply()
        }
        assertEquals(5,state.journey.active!!.independent)
        assertEquals(1,state.recall(c.prompt(word.id)))
        assertTrue(state.progress.isEmpty())
    }

    @Test fun missedAndHintedTurnsRetryWithoutChangingScores() {
        var s = Study().start(c,0,1).dialogue(gate.start())
        val lesson = s.run
        s = s.reply(c,"wrong").reply(c,null).reply(c,e.text).nextReply()
        s = restore(s.dialogue(s.journey.active!!.choose(c,0)))
        val route = gate.routes.first().steps
        s = s.reply(c,null).reply(c,c.prompt(route[0].answer).text).nextReply()
        s = restore(s.reply(c,c.prompt(route[1].answer).text)).nextReply()
        val r = s.journey.active!!
        assertEquals(listOf("Missed","Hint","Unaided"),r.turns.indices.map { r.result(it) })
        assertEquals(1,s.journey.stats.unaided)
        assertEquals(3,s.journey.stats.answered)
        assertEquals(1,s.journey.stats.best["gate/0"])
        val retry = r.retryMissed()!!
        assertEquals(listOf(e.id,route[0].answer),retry.turns.map { it.answer })
        val before = s.journey.copy(active = null)
        s = restore(s.dialogue(retry))
        for (turn in retry.turns) s = s.reply(c,c.prompt(turn.answer).text).nextReply()
        assertTrue(s.journey.active!!.finished)
        assertNull(s.journey.active!!.retryMissed())
        assertEquals(before,s.journey.copy(active = null))
        assertEquals(lesson,s.run)
        assertTrue(s.progress.isEmpty())
        // Replaying the route can improve the personal best. A worse replay cannot erase it.
        for (useHint in listOf(false,true)) {
            s = s.dialogue(gate.start())
            if (useHint) s = s.reply(c,null)
            s = s.reply(c,e.text).nextReply()
            s = s.dialogue(s.journey.active!!.choose(c,0))
            for (step in route) s = s.reply(c,c.prompt(step.answer).text).nextReply()
            assertEquals(3,s.journey.stats.best["gate/0"])
        }
        assertEquals(1,s.journey.endings.size)
    }

    @Test fun oldActiveRoundAndRevisionRotation() {
        val old = gson.toJsonTree(Study().dialogue(gate.start().copy(draft = "Sha"))).asJsonObject
        val history = old.getAsJsonObject("journey")
        history.remove("stats")
        history.getAsJsonObject("active").remove("retry")
        val restored = gson.fromJson(old,Study::class.java)
        assertEquals("Sha",restored.journey.active!!.draft)
        assertEquals(0,restored.journey.stats.answered)
        val due = c.spoken.take(10).associate { Step("type",it.id).key(it) to Progress(2,2) }
        var s = restored.copy(progress = due)
        val r = s.vocabulary(c,4).revision(c)!!
        s = s.dialogue(r)
        for (step in r.turns) s = s.reply(c,c.entry(step.answer).text).nextReply()
        val next = s.vocabulary(c,4).revision(c)!!
        assertTrue(next.turns.none { turn -> r.turns.any { it.answer == turn.answer } })
        assertEquals(due,s.progress)
        assertEquals(10,s.due(c,4).size)
    }

    @Test fun expandedSourcesUseExistingBookTerms() {
        assertEquals(21,c.expanded.size)
        assertEquals(14,c.expanded.single { it.matches("Hulasikali Wala") }.number)
        assertEquals(15,c.expanded.single { it.matches("Hadith") }.number)
        assertEquals(18,c.expanded.count { it.sample != null })
        assertEquals("House Harkonnen",c.expanded.single { it.matches("fremkit") }.title)
        c.expanded.flatMap { it.synopsis + it.excerpt }.forEach { label ->
            assertEquals(label,c.reference.lookup(label,"Books").first().text)
        }
    }
}

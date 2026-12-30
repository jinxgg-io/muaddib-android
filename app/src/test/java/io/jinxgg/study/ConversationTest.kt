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

    @Test fun expandedSourcesUseExistingBookTerms() {
        assertEquals(21,c.expanded.size)
        assertEquals(14,c.expanded.single { it.matches("Hulasikali Wala") }.number)
        assertEquals(15,c.expanded.single { it.matches("Hadith") }.number)
        assertEquals(2,c.expanded.count { it.sample != null })
        assertEquals("House Harkonnen",c.expanded.single { it.matches("fremkit") }.title)
        c.expanded.flatMap { it.synopsis + it.excerpt }.forEach { label ->
            assertEquals(label,c.reference.lookup(label,"Books").first().text)
        }
    }
}

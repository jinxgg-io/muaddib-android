package io.jinxgg.study

import com.google.gson.Gson
import org.junit.Assert.*
import org.junit.Test
import java.io.File

class TutorTest {
    private val gson = Gson()
    private val c = gson.fromJson(File("../apple/MuadDib.swiftpm/Resources/course.json").readText(),Course::class.java)
    private fun restore(s: Study) = gson.fromJson(gson.toJson(s),Study::class.java)

    @Test fun everyReplyReachesARecordedEnding() {
        var count = 0
        fun walk(coach: Coach) {
            val chat = coach.active!!
            val node = chat.prompt(c)
            assertTrue(node.partner in c.audio)
            if (chat.finished(c)) {
                count++
                assertEquals(chat,coach.history.first())
                assertEquals(coach,coach.reply(c,"Sa fadla"))
                return
            }
            node.picks.forEach { pick ->
                val e = c.entry(pick.answer)
                assertTrue(e.id in c.audio)
                val next = coach.reply(c,"  "+e.text.uppercase().replace(" ","  ")+"?! ")
                assertEquals(pick.next,next.active!!.node)
                assertEquals(Turn(chat.node,pick.answer,false),next.active.turns.last())
                walk(next)
            }
        }
        for (scene in c.tutor) walk(Coach().start(c,scene.id))
        assertEquals(50,count)
    }

    @Test fun feedbackHintsAndHistoryAreLocal() {
        val old = gson.fromJson("""{"heard":4,"saved":["CCE_1"]}""",Study::class.java).start(c,0,1)
        var coach = old.coach.start(c,"water").reply(c,"Fadilii ruk")
        assertTrue(coach.active!!.feedback!!.contains("rush"))
        assertEquals(coach,coach.start(c,"team"))
        val paused = restore(old.copy(coach = coach))
        assertEquals(coach,paused.coach)
        assertEquals(old.run,paused.run)
        coach = paused.coach.reply(c,"Fadiliirush")
        assertTrue(coach.active!!.feedback!!.contains("verify"))
        coach = coach.reply(c,"Fadilii rush")
        assertTrue(coach.active!!.turns.first().assisted)
        val chat = coach.active!!
        coach = coach.copy(active = chat.copy(hint = true)).reply(c,"Chivrassha")
        assertTrue(coach.history.first().turns.all { it.assisted })
        assertEquals("Needs practice",old.copy(coach = coach).dailyPlan(c,2).cards.first().reason)
        repeat(12) {
            coach = coach.start(c,"water").reply(c,"Fadilii rush").reply(c,"Saya lehiiz")
        }
        assertEquals(10,coach.history.size)
        assertFalse(gson.toJson(coach.history).contains("Fadiliirush"))
        assertEquals(coach,restore(old.copy(coach = coach)).coach)
    }

    @Test fun delayedRecallAndDailyStreaks() {
        val first = c.items.first()
        val key = "${first.id}/${first.revision}"
        var s = Study(saved = setOf(first.id),progress = mapOf("$key/type" to Progress(2,7))).start(c,0,1)
        val old = s
        assertTrue(s.dailyPlan(c,6).cards.none { it.id == first.id })
        fun finish(day: Long,miss: Boolean = false) {
            val p = s.dailyPlan(c,day)
            assertEquals(5,p.cards.distinctBy { it.id }.size)
            var coach = s.coach.copy(plan = p)
            for ((i,card) in p.cards.withIndex()) {
                val value = c.entry(card.id).text
                assertEquals(coach,coach.grade(c,day+1,value))
                coach = coach.grade(c,day,value,miss && i == 0)
                assertEquals(coach,coach.grade(c,day,value))
                coach = restore(s.copy(coach = coach)).coach.advancePlan()
            }
            s = s.copy(coach = coach)
            assertNull(s.dailyPlan(c,day).current)
            assertEquals(s.coach,s.coach.grade(c,day,"no"))
        }
        finish(7,true)
        assertEquals(Progress(0,8),s.coach.memory[key])
        assertEquals(0,s.coach.returns)
        assertTrue(s.coach.needsWork(first))
        finish(8)
        assertEquals(5,s.coach.returns)
        assertEquals(5,s.coach.retained)
        assertEquals(Progress(1,9),s.coach.memory[key])
        finish(9)
        assertEquals(Progress(2,12),s.coach.memory[key])
        assertEquals(3,s.coach.currentStreak(10))
        assertEquals(0,s.coach.currentStreak(11))
        assertTrue(s.dailyPlan(c,11).cards.none { it.id == first.id })
        finish(12,true)
        assertEquals(3,s.coach.best)
        assertEquals(1,s.coach.streak)
        assertEquals(s.coach.returns-1,s.coach.retained)
        assertEquals(old,s.copy(coach = Coach()))
    }

    @Test fun timingAbstainsWhenAmbiguous() {
        val tone = FloatArray(1600) { .1f }
        val dip = FloatArray(800)
        val once = dip+tone+dip+tone+dip
        assertEquals(100,VoiceLab.analyse(once,8000,false).gapMs)
        assertNull(VoiceLab.analyse(once+tone+dip,8000,false).gapMs)
        assertNull(VoiceLab.analyse(dip+tone+dip,8000,false).gapMs)
        assertNull(VoiceLab.analyse(FloatArray(1600){ 1f }+dip+tone,8000,false).gapMs)
        assertEquals(5,c.timingFocus.size)
    }
}

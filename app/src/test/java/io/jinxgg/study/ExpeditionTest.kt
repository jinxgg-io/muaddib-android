package io.jinxgg.study

import com.google.gson.Gson
import org.junit.Assert.*
import org.junit.Test
import java.io.File

class ExpeditionTest {
    private val gson = Gson()
    private val c = gson.fromJson(File("../apple/MuadDib.swiftpm/Resources/course.json").readText(),Course::class.java)
    private fun restore(coach: Coach) = gson.fromJson(gson.toJson(coach),Coach::class.java)

    @Test fun allSpokenRoutesAndExpeditionCheckpoints() {
        var count = 0
        val endings = mutableSetOf<String>()
        fun walk(coach: Coach, trip: String?) {
            val chat = coach.chat(trip)!!
            val node = chat.prompt(c)
            assertTrue(node.partner in c.practice)
            if (chat.finished(c)) {
                count++
                assertEquals(chat,coach.history.first())
                assertEquals(0,coach.returns)
                assertTrue(coach.weak.isEmpty())
                assertTrue(chat.turns.all { it.spoken && !it.assisted })
                assertFalse(chat.summary().contains("unaided"))
                if (trip != null) {
                    assertEquals(chat.topic(c).length(),chat.turns.size)
                    assertTrue(chat.turns.size >= 5)
                    assertTrue("$trip/${chat.node}" in coach.trails.outcomes)
                    endings.addAll(coach.trails.outcomes)
                    assertEquals("dawn",coach.active!!.scene)
                }
                return
            }
            for (p in node.picks) {
                val entry = c.entry(p.answer)
                assertTrue(entry.id in c.practice)
                val target = chat.copy(speaking = true).select(c,p.answer)
                val paused = restore(coach.store(target))
                assertEquals(target,paused.chat(trip))
                assertEquals(paused,paused.confirm(c,target,false))
                assertEquals(paused,paused.reply(c,entry.text,trip))
                val next = paused.confirm(c,target,true)
                assertEquals(p.next,next.chat(trip)!!.node)
                assertEquals(next,next.confirm(c,target,true))
                assertNull(next.chat(trip)!!.intent)
                val typed = coach.store(chat.copy(speaking = false)).reply(c,entry.text,trip)
                assertEquals(p.next,typed.chat(trip)!!.node)
                walk(next,trip)
            }
        }
        for (s in c.tutor) walk(Coach().start(c,s.id),null)
        assertEquals(50,count)
        for (s in c.expeditions) walk(Coach().start(c,"dawn").startTrip(c,s.id),s.id)
        assertEquals(125,count)
        assertEquals(12,endings.size)
    }

    @Test fun separateTripsPreserveOldDraftAndNoFreeCreditAfterReveal() {
        val old = gson.fromJson("""{"active":{"scene":"dawn","turns":[],"draft":"Sa","node":0}}""",Coach::class.java)
        assertEquals(Trails(),old.trails)
        val both = old.startTrip(c,"market").startTrip(c,"worm")
        val market = both.chat("market")!!.copy(speaking = true)
        val pick = market.prompt(c).picks.first().answer
        assertEquals(market,market.select(c,"unknown"))
        val choice = market.select(c,pick)
        val ready = restore(both.store(choice))
        assertEquals(ready,ready.startTrip(c,"market"))
        assertEquals(ready,ready.confirm(c,market,true))
        val fallback = ready.store(choice.copy(speaking = false,intent = null))
        val next = fallback.reply(c,c.entry(pick).text,"market")
        assertTrue(next.chat("market")!!.turns.first().assisted)
        assertEquals(both.active,next.active)
        assertEquals(both.chat("worm"),next.chat("worm"))
        assertEquals(1,next.weak.size)
    }

    @Test fun onlyLocalCueTotalsAndSourceBoundReadings() {
        val votes = CueVotes().vote("Interval","Unsure").vote("Vowel","Useful")
        assertEquals(votes,votes.vote("unknown","Useful"))
        assertEquals(votes,votes.vote("Vowel","arbitrary"))
        assertEquals(1,votes.counts["Interval/Unsure"])
        assertEquals(votes,gson.fromJson(gson.toJson(Study(cueVotes = votes)),Study::class.java).cueVotes)
        val written = c.reference.filter { it.location.contains("PAUL_DUNE2_146B") }
        assertEquals(7,written.size)
        assertTrue(written.all { it.clip == null && it.screen == null && it.url.endsWith("#page=49") })
        assertEquals(4,c.expanded.first { it.number == 13 }.excerpt.size)
        val anthology = c.expanded.single { it.matches("Red Plague") }
        assertEquals(25,anthology.number)
        assertEquals(listOf("Lampadas","Mentat"),anthology.story?.terms)
        assertNull(anthology.sample)
        assertEquals(96,c.expanded.sumOf { it.excerpt.size })
    }
}

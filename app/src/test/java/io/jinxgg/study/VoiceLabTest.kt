package io.jinxgg.study

import com.google.gson.Gson
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import kotlin.math.*

class VoiceLabTest {
    private val course = Gson().fromJson(File("../apple/MuadDib.swiftpm/Resources/course.json").readText(),Course::class.java)

    @Test fun allPlaybackWindowsHaveVerifiedSources() {
        val terms = course.dictionary().associateBy { it.id }
        assertEquals(377,course.practice.size)
        assertEquals(292,course.words().size)
        assertTrue(course.words().any { it.text == "ekkeri" })
        assertTrue(course.words().any { it.text == "Mwaddib" })
        for ((key,p) in course.practice) {
            assertTrue(terms.getValue(key).clip in course.audio)
            assertTrue(p.startMs >= 0 && p.durationMs in 100..(p.endMs-p.startMs))
            assertEquals(100,p.levels.maxOrNull())
        }
        assertEquals(course.spoken.map { it.id },course.lessons.filter { it.track == null || it.track == "Dialogue" }
            .flatMap { it.steps }.filter { it.kind == "show" }.map { it.id })
    }

    @Test fun listeningUsesAvailableRecordingsAndScoresOnce() {
        val quiz = ListeningRound.start(course,emptySet())
        assertEquals(5,quiz.questions.map { it.id }.distinct().size)
        val subset = setOf("CCE_1","CCE_3","STILGAR_DUNE2_157")
        var r = ListeningRound.start(course,subset)
        assertEquals(setOf("CCE_1","CCE_3"),r.questions.map { it.id }.toSet())
        val first = r.current!!
        assertEquals(3,r.options[0].distinct().size)
        assertTrue(first.meaning in r.options[0])
        assertEquals(r,r.next())
        assertEquals(r,r.answer("not a choice"))
        r = r.answer(r.options[0].first { it != first.meaning })
        assertEquals(r,r.answer(first.meaning))
        r = r.next()
        r = r.answer(r.current!!.meaning).next()
        assertNull(r.current)
        assertEquals(listOf(first),r.missed)
        assertEquals(listOf(first),ListeningRound.start(course,subset,r.missed).questions)
        val legacy = Gson().fromJson("""{"progress":{},"saved":[],"completed":[]}""",Study::class.java)
        assertEquals(0,legacy.heard)
        val attempt = legacy.copy(heard = 2,understood = 1)
        assertEquals(attempt,Gson().fromJson(Gson().toJson(attempt),Study::class.java))
    }

    // Impulse train passing through three synthetic resonances, with 200 ms silence on either side.
    private fun vowel(f1: Int, f2: Int, period: Int): FloatArray {
        val x = DoubleArray(6400) { if (it%period == 0) 1.0 else 0.0 }
        for (f in listOf(f1,f2,2900)) {
            val a = 2*.965*cos(2*PI*f/8000)
            for (j in 1 until x.size) x[j] += a*x[j-1] - if (j>1) .965*.965*x[j-2] else 0.0
        }
        val gain = .7/x.maxOf { abs(it) }
        return FloatArray(9600) { if (it in 1600..7999) (x[it-1600]*gain).toFloat() else 0f }
    }

    @Test fun vowelFocusHasBoundedFeedbackAndNoGrade() {
        assertEquals(11,course.vowelFocus.size)
        assertEquals(10,course.vowelFocus.count { it.holdMs != null })
        val i = course.vowelFocus.first { it.id == "CCE_14" }
        val a = course.vowelFocus.first { it.vowel == "a" }
        val signal = vowel(310,2280,68)
        val result = VoiceLab.analyse(signal,8000,false,true)
        assertEquals("i",result.vowel)
        assertTrue(result.holdMs!! in 740..820)
        assertTrue(result.vowelAdvice(i)!!.contains("shorter"))
        assertTrue(result.vowelAdvice(a)!!.contains("Listen for a"))
        assertTrue(result.copy(holdMs = 140).vowelAdvice(i)!!.contains("longer"))
        assertTrue(result.copy(holdMs = null).vowelAdvice(i)!!.contains("No stable"))
        assertTrue(result.copy(vowel = "o").vowelAdvice(course.vowelFocus.first { it.vowel == "o" })!!.contains("both syllables"))
        assertNull(VoiceLab.analyse(FloatArray(9000),8000,false,true).vowelAdvice(i))
        assertNull(VoiceLab.analyse(FloatArray(8000) { Float.NaN },8000,false,true).vowelAdvice(i))
    }

    @Test fun rhythmCuesFollowRelativeEnergyAndDeclinePoorAudio() {
        val early = List(12) { if (it < 4) 100 else 25 }
        val late = early.reversed()
        val sample = Practice(0,1200,1200,early)
        val take = SoundReport(1200,late,null,null)
        assertTrue(take.rhythm(sample)!!.contains("later"))
        assertTrue(take.copy(levels = early).rhythm(sample.copy(levels = late))!!.contains("earlier"))
        assertTrue(take.copy(levels = early).rhythm(sample)!!.contains("similar"))
        val gap = List(12) { if (it in 4..7) 5 else 95 }
        assertTrue(take.copy(levels = gap).rhythm(sample)!!.contains("longer quiet"))
        assertNull(take.copy(warning = "clipped").rhythm(sample))
        assertNull(take.copy(durationMs = 200).rhythm(sample))
    }

    @Test fun fiveVowelsAtTwoPitchesAndQuietRejection() {
        val examples = listOf(730 to 1370,515 to 1900,310 to 2280,460 to 900,260 to 810)
        for ((index,pair) in examples.withIndex()) for (period in listOf(68,61)) {
            val signal = vowel(pair.first,pair.second,period)
            val report = VoiceLab.analyse(signal,8000,true)
            assertEquals("aeiou"[index].toString(),report.vowel)
            assertTrue(report.durationMs in 760..810)
            assertEquals(24,report.levels.size)
            assertTrue(report.advice(220).startsWith("Longer"))
            assertTrue(report.advice(1800).startsWith("Shorter"))
            assertNull(VoiceLab.analyse(signal,8000,false).vowel)
        }
        val quiet = VoiceLab.analyse(FloatArray(8000),8000,true)
        assertNull(quiet.vowel)
        assertNotNull(quiet.warning)
        val clipped = VoiceLab.analyse(FloatArray(8000) { 1f },8000,true)
        assertTrue(clipped.warning!!.contains("clipping"))
        val noise = kotlin.random.Random(1)
        assertNull(VoiceLab.analyse(FloatArray(8000) { noise.nextFloat()-.5f },8000,true).vowel)
    }
}

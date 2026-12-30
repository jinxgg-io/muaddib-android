package io.jinxgg.study

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class VoiceDecodeTest {
    @Test fun decodeReferenceAndTakeWithoutNetworkOrMicrophone() = runBlocking {
        // Test assets contain synthetic vowel pulses with silence between them.
        val assets = InstrumentationRegistry.getInstrumentation().context.assets
        for (ext in listOf("mp3","m4a")) {
            val bytes = assets.open("vowel-fixture.$ext").use { it.readBytes() }
            val decoded = AudioSamples.decode(bytes,2400)
            assertEquals(44100,decoded.rate)
            assertTrue(decoded.data.size > 2*decoded.rate)
            val wave = decoded.excerpt(Practice(1300,2400,800,emptyList()))
            assertEquals("RIFF",String(wave,0,4))
            assertEquals(44+2*44100*11/10,wave.size)
            val report = VoiceLab.analyse(decoded.data.copyOfRange(57330,105840),decoded.rate,true)
            assertTrue(report.durationMs in 700..920)
            assertEquals("i",report.vowel)
            val word = VoiceLab.analyse(decoded.data.copyOfRange(57330,105840),decoded.rate,false,true)
            assertEquals("i",word.vowel)
            assertTrue(word.holdMs!! >= 600)
            assertTrue(word.vowelAdvice(VowelFocus("fixture","i",240))!!.contains("shorter"))
        }
    }
}

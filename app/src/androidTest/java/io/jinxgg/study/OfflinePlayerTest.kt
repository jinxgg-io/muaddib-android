package io.jinxgg.study

import android.content.Context
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.security.MessageDigest
import java.util.concurrent.TimeUnit

@RunWith(AndroidJUnit4::class)
class OfflinePlayerTest {
    @Test fun normalAndSlowFromDeviceStorage() {
        // A second of synthetic silence exercises the platform decoder without network or microphone.
        val wav = ByteBuffer.allocate(16044).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray()); putInt(16036); put("WAVEfmt ".toByteArray()); putInt(16)
            putShort(1); putShort(1); putInt(8000); putInt(16000); putShort(2); putShort(16)
            put("data".toByteArray()); putInt(16000)
        }.array()
        val sha = MessageDigest.getInstance("SHA-256").digest(wav).joinToString("") { "%02x".format(it) }
        val test = InstrumentationRegistry.getInstrumentation()
        val context: Context = test.targetContext
        val id = "FIXTURE_DUNE_1"
        val file = File(context.noBackupFilesDir, "reference/$id.mp3")
        file.parentFile!!.mkdirs()
        file.writeBytes(wav)
        lateinit var voice: Pronunciation
        test.runOnMainSync {
            voice = Pronunciation(context, Course(emptyList(),emptyList(),"","","", mapOf(id to sha), emptyList(), wav.size.toLong(), books = emptyList()))
        }
        try {
            for (speed in listOf(1f, 0.75f)) {
                test.runOnMainSync { voice.play(id, speed) }
                val start = System.nanoTime()
                var finished = false
                while (!finished && System.nanoTime() - start < TimeUnit.SECONDS.toNanos(15)) {
                    Thread.sleep(100)
                    test.runOnMainSync { finished = voice.active == null }
                }
                assertTrue("Playback timed out at $speed",finished)
                test.runOnMainSync { assertNull(voice.failed); assertTrue(id in voice.saved) }
                assertTrue("Playback ended too soon",System.nanoTime() - start >= TimeUnit.MILLISECONDS.toNanos(500))
            }
        } finally {
            test.runOnMainSync { voice.close() }
            file.delete()
        }
    }
}

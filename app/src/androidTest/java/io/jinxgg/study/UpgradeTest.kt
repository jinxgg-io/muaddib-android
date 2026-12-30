package io.jinxgg.study

import androidx.room.Room
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.google.gson.Gson
import java.io.File
import java.security.MessageDigest
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

// Invoked before and after adb install -r on a fresh emulator. No user database is overwritten.
@RunWith(AndroidJUnit4::class)
class UpgradeTest {
    @Test fun keepsProgressAndReference() {
        val phase = InstrumentationRegistry.getArguments().getString("upgradePhase")
        assumeTrue(phase == "seed" || phase == "verify")
        val app = InstrumentationRegistry.getInstrumentation().targetContext
        assertEquals("io.jinxgg.muaddib",app.packageName)
        val gson = Gson()
        val course = app.assets.open("course.json").reader().use { gson.fromJson(it,Course::class.java) }
        val dir = File(app.noBackupFilesDir,"reference")
        val id = "FIXTURE_DUNE_1"
        val bytes = "offline audio fixture".toByteArray()
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it) }
        val journal = Room.databaseBuilder(app,Journal::class.java,"study.db").build()
        try {
            val dao = journal.entries()
            if (phase == "seed") {
                assertNull(dao.read())
                val study = Study(saved = setOf("CCE_1"),completed = setOf(1))
                    .start(course,0,10).advance().answer(course,"Hello",10)
                val pending = course.conversations.first().start().copy(draft = "Sha")
                // Recreate the saved shape from v0.7.0, before per-turn results existed.
                val old = gson.toJsonTree(study.dialogue(pending)).asJsonObject
                old.remove("coach")
                old.remove("cueVotes")
                old.getAsJsonObject("journey").apply {
                    remove("stats")
                    getAsJsonObject("active").remove("retry")
                }
                dao.write(Journal.Snapshot().apply { json = gson.toJson(old) })
                runBlocking { AudioStore(dir,mapOf(id to digest)) { bytes }.load(id,save = true) }
            } else {
                val restored = gson.fromJson(dao.read(),Study::class.java)
                assertEquals(setOf("CCE_1"),restored.saved)
                assertEquals(setOf(1),restored.completed)
                assertEquals(true,restored.run?.correct)
                assertEquals(1,restored.run?.index)
                assertEquals("Sha",restored.journey.active?.draft)
                assertEquals(0,restored.journey.stats.answered)
                assertEquals(Coach(),restored.coach)
                assertEquals(CueVotes(),restored.cueVotes)
                assertEquals(Progress(1,11),restored.progress["CCE_1/1/read"])
                val store = AudioStore(dir,mapOf(id to digest)) { error("Network used during upgrade") }
                assertArrayEquals(bytes,runBlocking { store.load(id) })
            }
        } finally { journal.close() }
    }
}

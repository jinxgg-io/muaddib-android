package io.jinxgg.study

import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class OfflineAudioTest {
    @get:Rule val folder = TemporaryFolder()
    private val hashes = mapOf("CCE_1" to "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    @Test fun downloadOfflineRestartCorruptionAndRemoval() = runBlocking {
        val dir = folder.newFolder()
        val clip = "abc".toByteArray()
        val online = AudioStore(dir,hashes) { clip }
        assertArrayEquals(clip,online.load("CCE_1"))
        assertNull(online.saved("CCE_1"))
        online.load("CCE_1",save = true)
        val offline = AudioStore(dir,hashes) { error("Offline") }
        assertArrayEquals(clip,offline.load("CCE_1"))
        dir.resolve("CCE_1.mp3").writeText("broken")
        assertNull(offline.saved("CCE_1"))
        val bad = AudioStore(dir,hashes) { "404".toByteArray() }
        assertTrue(runCatching { bad.load("CCE_1",true) }.isFailure)
        assertTrue(runCatching { online.load("../CCE_1",true) }.isFailure)
        online.load("CCE_1",true)
        assertArrayEquals(clip,offline.load("CCE_1",true))
        online.remove()
        assertTrue(runCatching { offline.load("CCE_1") }.isFailure)
    }
}

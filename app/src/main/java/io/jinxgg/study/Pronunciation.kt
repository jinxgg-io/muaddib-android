package io.jinxgg.study

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaDataSource
import android.media.MediaPlayer
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.*
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.*
import java.io.File

internal class Clip(private val bytes: ByteArray) : MediaDataSource() {
    override fun getSize() = bytes.size.toLong()
    override fun close() {}
    override fun readAt(position: Long, buffer: ByteArray, offset: Int, size: Int): Int {
        if (position < 0 || position >= bytes.size) return -1
        val count = minOf(size,bytes.size-position.toInt())
        bytes.copyInto(buffer, offset, position.toInt(), position.toInt()+count)
        return count
    }
}

internal class Pronunciation(context: Context, course: Course) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val store = AudioStore(File(context.noBackupFilesDir, "reference"),course.audio)
    val take = PracticeTake(context, scope)
    var saved by mutableStateOf(emptySet<String>())
        private set
    var syncing by mutableStateOf(false)
        private set
    var message by mutableStateOf<String?>(null)
        private set
    var active by mutableStateOf<String?>(null)
        private set
    var loading by mutableStateOf(false)
        private set
    var failed by mutableStateOf<String?>(null)
        private set
    private var player: MediaPlayer? = null
    private var request: Job? = null
    private var batch: Job? = null

    init { sync(checkOnly = true) }

    fun sync(remove: Boolean = false, checkOnly: Boolean = false) {
        if (syncing) return
        syncing = true
        message = null
        batch = scope.launch {
            try {
                if (remove) withContext(Dispatchers.IO) { store.remove() }
                saved = withContext(Dispatchers.IO) { store.ids.filter { store.saved(it) != null }.toSet() }
                if (!remove && !checkOnly) {
                    for (id in store.ids - saved) {
                        withContext(Dispatchers.IO) { store.load(id, save = true) }
                        saved = saved + id
                    }
                }
            } catch (e: CancellationException) {
                message = "Download paused. Tap Download audio to resume."
                throw e
            } catch (_: Exception) {
                message = if (remove) "Couldn’t remove the pack. Try again."
                    else "Check your connection and free space, then resume. Completed clips stay available."
            } finally { syncing = false }
        }
    }
    fun pauseDownload() { batch?.cancel() }

    fun stop() {
        request?.cancel()
        request = null
        val old = player
        player = null
        active = null
        failed = null
        loading = false
        old?.release()
    }

    fun leave() { stop(); take.clear() }
    fun close() { leave(); scope.cancel() }

    private fun fail(id: String) {
        stop()
        failed = id
    }

    fun play(id: String, speed: Float, compare: Boolean = false,
             sample: Practice? = null, heard: (() -> Unit)? = null) {
        if (take.recording) return
        stop()
        active = id
        loading = true
        request = scope.launch {
            try {
                val data = if (id == MyVoice) checkNotNull(take.data)
                    else withContext(Dispatchers.IO) {
                        val bytes = store.load(id)
                        if (sample == null) bytes else AudioSamples.decode(bytes,sample.endMs).excerpt(sample)
                    }
                ensureActive()
                val clip = MediaPlayer()
                player = clip
                clip.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                clip.setOnErrorListener { mp, _, _ ->
                    if (mp === player) fail(id)
                    true
                }
                clip.setOnCompletionListener { mp ->
                    if (mp !== player) return@setOnCompletionListener
                    stop()
                    heard?.invoke()
                    if (compare && take.data != null) {
                        active = MyVoice
                        request = scope.launch { delay(400); play(MyVoice,1f) }
                    }
                }
                clip.setOnPreparedListener { mp ->
                    if (mp !== player) return@setOnPreparedListener
                    try {
                        if (speed != 1f) mp.playbackParams = mp.playbackParams.setSpeed(speed).setPitch(1f)
                        mp.start()
                        loading = false
                    } catch (_: RuntimeException) { fail(id) }
                }
                clip.setDataSource(Clip(data))
                clip.prepareAsync()
            } catch (e: CancellationException) { throw e }
            catch (_: Exception) { fail(id) }
        }
    }
}

internal val LocalVoice = staticCompositionLocalOf<Pronunciation> { error("No player") }

@Composable
internal fun Listen(id: String, sample: Practice? = null, heard: (() -> Unit)? = null) {
    val voice = LocalVoice.current
    val current = voice.active == id
    DisposableEffect(voice, id) {
        onDispose { if (voice.active == id || voice.failed == id) voice.stop() }
    }
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Button(
            onClick = { if (current) voice.stop() else voice.play(id, 1f, sample = sample, heard = heard) },
            enabled = !voice.take.recording,
            modifier = Modifier.weight(1f).heightIn(min = 48.dp),
            contentPadding = PaddingValues(horizontal = 10.dp)
        ) {
            if (current && voice.loading) {
                CircularProgressIndicator(Modifier.size(16.dp), color = Night, strokeWidth = 2.dp)
                Spacer(Modifier.width(6.dp))
            }
            Text(if (!current) "Listen" else if (voice.loading) "Cancel" else "Stop")
        }
        OutlinedButton(
            onClick = { voice.play(id, .75f, sample = sample, heard = heard) },
            enabled = !voice.take.recording,
            modifier = Modifier.weight(1f).heightIn(min = 48.dp),
            contentPadding = PaddingValues(horizontal = 8.dp)
        ) { Text("Slow 0.75×") }
    }
    if (voice.failed == id) {
        Text("Couldn’t play the reference. Check your connection or download the pack in Speak.",
            Modifier.semantics { liveRegion = LiveRegionMode.Polite }, color = Sand)
    }
}

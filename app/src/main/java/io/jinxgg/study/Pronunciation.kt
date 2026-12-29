package io.jinxgg.study

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.*
import androidx.compose.ui.unit.dp

internal const val DialogueClip = "STILGAR_DUNE2_157"
internal fun audioUrl(id: String): String {
    val root = "https://dedalvs.com/work/dune-part-two/"
    if (id == DialogueClip) return "${root}audio/$id.mp3"
    require(Regex("CCE_([1-9]|1[0-9]|20)").matches(id))
    return "${root}misc/audio/$id.mp3"
}

// One foreground player for all cards. A late callback must never restart an old clip.
internal class Pronunciation {
    var active by mutableStateOf<String?>(null)
        private set
    var loading by mutableStateOf(false)
        private set
    var failed by mutableStateOf<String?>(null)
        private set
    private var player: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())
    private val timeout = Runnable { active?.let { fail(it) } }

    fun stop() {
        handler.removeCallbacks(timeout)
        val old = player
        player = null
        active = null
        loading = false
        failed = null
        old?.release()
    }

    private fun fail(id: String) {
        stop()
        failed = id
    }

    fun play(id: String, speed: Float) {
        stop()
        active = id
        loading = true
        try {
            val clip = MediaPlayer()
            player = clip
            clip.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
            clip.setOnErrorListener { mp, _, _ ->
                if (mp === player) fail(id)
                true
            }
            clip.setOnCompletionListener { if (it === player) stop() }
            clip.setOnPreparedListener { mp ->
                if (mp !== player) return@setOnPreparedListener
                handler.removeCallbacks(timeout)
                try {
                    if (speed != 1f) mp.playbackParams = mp.playbackParams.setSpeed(speed).setPitch(1f)
                    mp.start()
                    loading = false
                } catch (_: RuntimeException) { fail(id) }
            }
            clip.setDataSource(audioUrl(id))
            handler.postDelayed(timeout, 15000L)
            clip.prepareAsync()
        } catch (_: Exception) { fail(id) }
    }
}

internal val LocalVoice = staticCompositionLocalOf<Pronunciation> { error("No player") }

@Composable
internal fun Listen(id: String) {
    val voice = LocalVoice.current
    val current = voice.active == id
    DisposableEffect(voice, id) {
        onDispose { if (voice.active == id || voice.failed == id) voice.stop() }
    }
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Button(
            onClick = { if (current) voice.stop() else voice.play(id, 1f) },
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
            onClick = { voice.play(id, .75f) },
            modifier = Modifier.weight(1f).heightIn(min = 48.dp),
            contentPadding = PaddingValues(horizontal = 8.dp)
        ) { Text("Slow 0.75×") }
    }
    if (voice.failed == id) {
        Text("Couldn’t load the recording. Check your connection and tap Listen to retry.",
            Modifier.semantics { liveRegion = LiveRegionMode.Polite }, color = Sand)
    }
}

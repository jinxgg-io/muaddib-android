package io.jinxgg.study

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.*
import java.io.File
import java.io.RandomAccessFile

internal const val MyVoice = "my-take"
private const val Limit = 12

// Use an unlinked file descriptor so a crash cannot leave a named recording on disk.
internal class PracticeTake(private val context: Context, private val scope: CoroutineScope) {
    var recording by mutableStateOf(false)
        private set
    var seconds by mutableIntStateOf(0)
        private set
    var data by mutableStateOf<ByteArray?>(null)
        private set
    var warning by mutableStateOf<String?>(null)
    private var recorder: MediaRecorder? = null
    private var output: RandomAccessFile? = null
    private var timer: Job? = null

    fun clear() {
        timer?.cancel()
        timer = null
        recording = false
        val old = recorder
        recorder = null
        runCatching { old?.release() }
        runCatching { output?.close() }
        output = null
        data = null
        warning = null
    }

    @Suppress("DEPRECATION")
    fun start() {
        clear()
        try {
            val file = File.createTempFile("take-", ".m4a", context.cacheDir)
            output = RandomAccessFile(file,"rw")
            check(file.delete())
            val mic = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(context) else MediaRecorder()
            recorder = mic
            mic.setAudioSource(MediaRecorder.AudioSource.MIC)
            mic.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            mic.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            mic.setAudioEncodingBitRate(96000)
            mic.setAudioSamplingRate(44100)
            mic.setOutputFile(checkNotNull(output).fd)
            mic.setOnErrorListener { source,_,_ ->
                if (source === recorder) { clear(); warning = "Recording stopped. Please try again." }
            }
            mic.prepare()
            mic.start()
            recording = true
            seconds = 0
            timer = scope.launch {
                repeat(Limit) { delay(1000); seconds++ }
                finish()
            }
        } catch (_: Exception) {
            clear()
            warning = "Microphone unavailable. Check permission or close other recording apps."
        }
    }

    fun finish() {
        if (!recording) return
        val bytes = runCatching {
            checkNotNull(recorder).stop()
            val file = checkNotNull(output)
            file.seek(0)
            check(file.length() in 1L..1048576L)
            ByteArray(file.length().toInt()).also { file.readFully(it) }
        }.getOrNull()
        clear()
        data = bytes
        if (bytes == null) warning = "Try recording again for at least one second."
    }
}

@Composable
internal fun Speaking(course: Course, index: Int, move: (Int) -> Unit) {
    val context = LocalContext.current
    val voice = LocalVoice.current
    val take = voice.take
    val entry = course.spoken[index]
    val lesson = course.lessons.first { l -> l.steps.any { it.id == entry.id } }
    var hide by remember { mutableStateOf(false) }
    var show by remember(entry.id) { mutableStateOf(false) }
    var choose by remember { mutableStateOf(false) }
    DisposableEffect(entry.id) { onDispose { voice.leave() } }
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { allowed ->
        take.warning = if (allowed) "Microphone ready. Tap Record when you’re ready."
            else "Allow microphone access in Settings to record. Listening still works."
    }
    DisplayTitle("Speak")
    Box {
        OutlinedButton(onClick = { choose = true }, modifier = Modifier.fillMaxWidth()) {
            Text(lesson.title + "    ▾")
        }
        DropdownMenu(expanded = choose, onDismissRequest = { choose = false }) {
            course.lessons.filter { it.track != "Grammar" }.forEach { l ->
                DropdownMenuItem(text = { Text(l.title) }, onClick = {
                    choose = false
                    move(course.spoken.indexOfFirst { it.id == l.steps.first().id })
                })
            }
        }
    }
    Panel {
        Label("Phrase ${index+1} / ${course.spoken.size}   ·   " +
            if (entry.id in voice.saved) "Offline" else "Online")
        Text(entry.cue, color = Mist, fontSize = 17.sp)
        if (!hide || show) {
            Heading(entry.text)
            Text(entry.meaning, color = Sand, fontSize = 19.sp)
            Text(entry.stress)
        } else Choice("Reveal phrase") { show = true }
        Listen(entry.id)
        HorizontalDivider()
        if (take.recording) {
            Text("Recording   ${take.seconds} / $Limit s", color = Sand)
            LinearProgressIndicator(progress = { take.seconds.toFloat()/Limit }, modifier = Modifier.fillMaxWidth())
            Action("Stop recording") { take.finish() }
        } else {
            Action(if (take.data == null) "Record" else "Record again") {
                voice.stop()
                if (context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
                    take.start()
                else permission.launch(Manifest.permission.RECORD_AUDIO)
            }
            if (take.data != null) {
                Text("Compare the stress and vowel length. You’ll hear the reference first.", color = Mist)
                Choice("Compare both") { voice.play(entry.id,1f,compare = true) }
                Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
                    TextButton({ if (voice.active == MyVoice) voice.stop() else voice.play(MyVoice,1f) }) {
                        Text(if (voice.active == MyVoice) "Stop playback" else "Play mine")
                    }
                    TextButton({ voice.leave() }) { Text("Delete take") }
                }
            }
        }
        take.warning?.let { Text(it,color = Sand) }
        if (voice.failed == MyVoice) Text("Couldn’t play your take. Please record again.",color = Sand)
        Text("One private take, up to 12 seconds. Leaving this phrase or the app clears it.", color = Mist, fontSize = 13.sp)
    }
    Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
        TextButton({ move(index - 1) },enabled = index > 0) { Text("Previous") }
        TextButton({ hide = !hide; show = false }) { Text(if (hide) "Show text" else "From memory") }
        TextButton({ move((index+1)%course.spoken.size) }) {
            Text(if (index == course.spoken.lastIndex) "Start over" else "Next phrase")
        }
    }
    OfflinePanel(course.audio.size,course.audioBytes)
}

@Composable
private fun OfflinePanel(count: Int, bytes: Long) {
    val voice = LocalVoice.current
    var confirm by remember { mutableStateOf(false) }
    val n = voice.saved.size
    Panel {
        Label("Offline audio")
        Text(if (n == count) "Ready offline · $n recordings" else "$n of $count recordings saved")
        LinearProgressIndicator(progress = { n.toFloat()/count }, modifier = Modifier.fillMaxWidth())
        if (n != count) Text("Save missing clips from dedalvs.com for lessons, dictionary examples and Explore. About ${bytes / 1000000} MB in total.", color = Mist)
        voice.message?.let { Text(it, color = Sand) }
        when {
            voice.syncing -> Choice("Pause download") { voice.pauseDownload() }
            n < count -> Action("Download audio") { voice.sync() }
        }
        if (n > 0 && !voice.syncing) TextButton({ confirm = true }) { Text("Remove downloads") }
    }
    if (confirm) AlertDialog(onDismissRequest = { confirm = false },
        title = { Text("Remove offline audio?") }, text = { Text("Your lesson progress stays on this device.") },
        confirmButton = { TextButton({ confirm = false; voice.sync(remove = true) }) { Text("Remove") } },
        dismissButton = { TextButton({ confirm = false }) { Text("Cancel") } })
}

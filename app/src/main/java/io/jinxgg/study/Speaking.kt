package io.jinxgg.study

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.foundation.Canvas
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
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
    var rated by mutableStateOf(false)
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
        rated = false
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
            mic.setAudioChannels(1)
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

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun Speaking(course: Course, index: Int, initialWord: String?, study: Study,
                      update: (Study) -> Unit, move: (Int) -> Unit) {
    val voice = LocalVoice.current
    val terms = remember(course) { course.dictionary().associateBy { it.id } }
    val words = remember(course) { course.words() }
    var mode by remember { mutableStateOf(if (initialWord == null) "Phrases" else "Words") }
    var word by remember { mutableIntStateOf(words.indexOfFirst { it.id == initialWord }.coerceAtLeast(0)) }
    var sound by remember { mutableStateOf("a") }
    var hide by remember { mutableStateOf(false) }
    var choose by remember { mutableStateOf(false) }
    var search by remember { mutableStateOf("") }
    val entry = course.spoken[index]
    val target = when (mode) {
        "Words" -> words[word]
        "Vowels" -> terms.getValue(soundExamples.getValue(sound))
        else -> terms.getValue(entry.id)
    }
    var show by remember(mode,target.id) { mutableStateOf(false) }
    DisposableEffect(mode,target.id) { onDispose { voice.leave() } }
    DisplayTitle("Speak")
    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        listOf("Phrases","Words","Quiz","Vowels").forEach { name ->
            FilterChip(mode == name,{ mode = name; choose = false; search = "" },{ Text(name) })
        }
    }
    if (mode == "Quiz") {
        EarTraining(course,study,update)
    } else {
        when (mode) {
            "Phrases" -> {
                // Written lessons and Build reuse identifiers and do not form speaking decks.
                val lessons = course.lessons.filter { it.track == null || it.track == "Dialogue" }
                val lesson = lessons.first { l -> l.steps.any { it.id == entry.id } }
                Box {
                    OutlinedButton({ choose = true }, modifier = Modifier.fillMaxWidth()) { Text(lesson.title + "    ▾") }
                    DropdownMenu(expanded = choose, onDismissRequest = { choose = false }) {
                        lessons.forEach { l ->
                            DropdownMenuItem(text = { Text(l.title) }, onClick = {
                                choose = false
                                val start = course.spoken.indexOfFirst { it.id == l.steps.first().id }
                                if (start >= 0) move(start)
                            })
                        }
                    }
                }
            }
            "Words" -> {
                val keyboard = LocalFocusManager.current
                OutlinedTextField(search,{ search = it }, singleLine = true,modifier = Modifier.fillMaxWidth(),
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search,autoCorrectEnabled = false),
                    keyboardActions = KeyboardActions(onSearch = { keyboard.clearFocus() }),
                    label = { Text("Find a word or meaning") },
                    trailingIcon = { if (search.isNotEmpty()) TextButton({ search = "" }) { Text("Clear") } })
                Box {
                    OutlinedButton({ keyboard.clearFocus(); choose = true },modifier = Modifier.fillMaxWidth()) { Text("Vowel focus · experimental    ▾") }
                    DropdownMenu(expanded = choose,onDismissRequest = { choose = false }) {
                        course.vowelFocus.forEach { anchor ->
                            val term = terms.getValue(anchor.id)
                            DropdownMenuItem(text = { Text("${term.text}  ·  ${anchor.vowel}") },onClick = {
                                choose = false
                                word = words.indexOfFirst { it.id == term.id }
                                search = ""
                                hide = false
                            })
                        }
                    }
                }
                var timingMenu by remember { mutableStateOf(false) }
                Box {
                    OutlinedButton({ keyboard.clearFocus(); timingMenu = true },modifier = Modifier.fillMaxWidth()) {
                        Text("Consonant timing · experimental    ▾")
                    }
                    DropdownMenu(expanded = timingMenu,onDismissRequest = { timingMenu = false }) {
                        course.timingFocus.forEach { anchor ->
                            DropdownMenuItem(text = { Text(terms.getValue(anchor.id).text) },onClick = {
                                timingMenu = false
                                word = words.indexOfFirst { it.id == anchor.id }
                                search = ""
                                hide = false
                            })
                        }
                    }
                }
                if (search.isNotBlank()) {
                    val matches = remember(search) { words.lookup(search,"Film").take(5) }
                    if (matches.isEmpty()) Text("No isolated word found. Try the full Dictionary.", color = Mist)
                    matches.forEach { item ->
                        Choice(item.text + " · " + item.meaning) {
                            keyboard.clearFocus()
                            word = words.indexOfFirst { it.id == item.id }; search = ""; hide = false
                        }
                    }
                }
            }
            "Vowels" -> {
                Label("Isolated vowels · experimental")
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    soundExamples.keys.forEach { v ->
                        FilterChip(sound == v,{ sound = v },{ Text(v) },Modifier.weight(1f))
                    }
                }
                Text(soundTips.getValue(sound))
                Text("Listen to the example, then record only “$sound” for one second. The five-vowel estimate can vary by voice and microphone.",color = Mist)
            }
        }
        Panel {
            val label = when (mode) {
                "Words" -> "Word ${word+1} / ${words.size}"
                "Vowels" -> "Example for $sound"
                else -> "Phrase ${index+1} / ${course.spoken.size}"
            }
            Label(label + "  ·  " + if (target.clip in voice.saved) "Offline" else "Online")
            if (mode == "Phrases") Text(entry.cue, color = Mist, fontSize = 17.sp)
            if (mode == "Vowels" || !hide || show) {
                Heading(target.text.trimEnd('.', '!', '?'))
                Text(target.meaning,color = Sand,fontSize = 19.sp)
                Text(target.stress.orEmpty())
            } else {
                if (mode == "Words") Text(target.meaning)
                Choice(if (mode == "Words") "Reveal word" else "Reveal phrase") { show = true }
            }
            val sample = course.practice.getValue(target.id)
            Listen(checkNotNull(target.clip),sample)
            HorizontalDivider()
            val focus = course.vowelFocus.firstOrNull { it.id == target.id && mode != "Vowels" }
            if (focus != null && (!hide || show)) {
                Label("Vowel focus · experimental")
                Text("Say the whole word once. Listen for “${focus.vowel}”. Leave a short silence at each end.",color = Mist)
            }
            val timing = course.timingFocus.firstOrNull { it.id == target.id && mode != "Vowels" }
            if (timing != null && (!hide || show)) {
                Label("Consonant timing · experimental")
                Text("Listen for the dip around the doubled letters. This measures a quiet interval only.",color = Mist)
            }
            Recorder(target.clip,sample,sound.takeIf { mode == "Vowels" },focus,timing) { kind,rating ->
                update(study.copy(cueVotes = study.cueVotes.vote(kind,rating)))
            }
        }
        if (mode != "Vowels") {
            val isWord = mode == "Words"
            val current = if (isWord) word else index
            val count = if (isWord) words.size else course.spoken.size
            fun go(n: Int) { if (isWord) word = n else move(n); search = "" }
            FlowRow(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
                TextButton({ go(current-1) },enabled = current > 0) { Text("Previous") }
                TextButton({ hide = !hide; show = false }) { Text(if (hide) "Show text" else "From memory") }
                TextButton({ go((current+1)%count) }) {
                    Text(if (current == count-1) "Start over" else if (isWord) "Next word" else "Next phrase")
                }
            }
        }
    }
    if (study.cueVotes.counts.isNotEmpty()) Panel {
        Label("Your cue feedback · this device")
        CueVotes.kinds.forEach { kind ->
            Text(kind)
            Text(study.cueVotes.summary(kind),color = Mist)
        }
        var reset by remember { mutableStateOf(false) }
        TextButton({ reset = true }) { Text("Clear cue feedback") }
        if (reset) AlertDialog(onDismissRequest = { reset = false },
            title = { Text("Clear your cue feedback?") },
            text = { Text("Your learning progress stays saved.") },
            confirmButton = { TextButton({ reset = false; update(study.copy(cueVotes = CueVotes())) }) { Text("Clear") } },
            dismissButton = { TextButton({ reset = false }) { Text("Cancel") } })
    }
    OfflinePanel(course.audio.size,course.audioBytes)
}

@Composable
internal fun Recorder(id: String, sample: Practice, sound: String?, focus: VowelFocus?, timing: TimingFocus?,
                      rate: (String,String) -> Unit) {
    val context = LocalContext.current
    val voice = LocalVoice.current
    val take = voice.take
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { allowed ->
        take.warning = if (allowed) "Microphone ready. Tap Record when you’re ready."
            else "Allow microphone access in Settings to record. Listening still works."
    }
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
        take.data?.let { bytes ->
            var result by remember(bytes) { mutableStateOf<SoundReport?>(null) }
            LaunchedEffect(bytes) {
                result = try {
                    withContext(Dispatchers.Default) {
                        val audio = AudioSamples.decode(bytes,13000)
                        VoiceLab.analyse(audio.data,audio.rate,sound != null,focus != null)
                    }
                } catch (e: CancellationException) { throw e }
                  catch (_: Exception) { SoundReport(0,emptyList(),null,"Analysis unavailable. Compare by ear or try another take.") }
            }
            val feedback = result
            if (feedback == null) Text("Checking your take…",color = Mist)
            else {
                if (feedback.durationMs > 0) {
                    if (sound == null) Signal("Example",sample.durationMs,sample.levels,Sand)
                    Signal("Your take",feedback.durationMs,feedback.levels,Mint)
                }
                val vowelCue = focus?.let { feedback.vowelAdvice(it) }
                Text(vowelCue ?: feedback.advice(sample.durationMs,sound),color = Sand)
                if (sound == null && feedback.warning == null) {
                    timing?.let { feedback.gapAdvice(it) }?.let { Text(it) }
                    if (focus == null && timing == null) feedback.rhythm(sample)?.let { Text(it) }
                    Text("Experimental · These cues can vary by voice and microphone. They never affect mastery.",color = Mist,fontSize = 13.sp)
                }
            }
            Choice("Compare both") { voice.play(id,1f,compare = true,sample = sample) }
            Row(Modifier.fillMaxWidth(),horizontalArrangement = Arrangement.SpaceBetween) {
                TextButton({ if (voice.active == MyVoice) voice.stop() else voice.play(MyVoice,1f) }) {
                    Text(if (voice.active == MyVoice) "Stop playback" else "Play mine")
                }
                TextButton({ voice.leave() }) { Text("Delete take") }
            }
            if (feedback != null && feedback.warning == null && !take.rated) {
                val kind = if (sound != null || focus != null) "Vowel" else if (timing != null) "Interval" else "Pacing"
                var givingFeedback by remember(bytes) { mutableStateOf(false) }
                if (!givingFeedback) TextButton({ givingFeedback = true }) { Text("Rate this cue") }
                else {
                    Text("Was the $kind cue helpful? Only counts stay on this device.",color = Mist)
                    CueVotes.options.forEach { label -> Choice(label) {
                        if (!take.rated && take.data === bytes) {
                            take.rated = true
                            rate(kind,label)
                        }
                    } }
                }
            }
        }
    }
    take.warning?.let { Text(it,color = Sand) }
    if (voice.failed == MyVoice) Text("Couldn’t play your take. Please record again.",color = Sand)
    Text("One private take, up to 12 seconds. Leaving this exercise or the app clears it.",color = Mist,fontSize = 13.sp)
}

@Composable
private fun Signal(label: String, duration: Int, levels: List<Int>, color: Color) {
    Text("$label · $duration ms",color = color)
    Canvas(Modifier.fillMaxWidth().height(38.dp)) {
        val step = size.width/levels.size
        levels.forEachIndexed { i,v ->
            val x = (i+.5f)*step
            val half = size.height*maxOf(v,6)/200
            drawLine(color, Offset(x,center.y-half),Offset(x,center.y+half),step*.63f)
        }
    }
}

@Composable
private fun EarTraining(course: Course, study: Study, update: (Study) -> Unit) {
    val voice = LocalVoice.current
    var round by remember { mutableStateOf<ListeningRound?>(null) }
    var retry by remember { mutableStateOf(false) }
    val active = round
    val q = active?.current
    var played by remember(active?.position,q?.id) { mutableStateOf(false) }
    val savedCount = course.spoken.count { it.id in voice.saved }
    Panel {
        if (active == null || q == null) {
            Label("Listening comprehension")
            if (active != null) {
                Heading("${active.questions.size-active.missed.size} / ${active.questions.size} correct")
                if (active.missed.isNotEmpty()) {
                    active.missed.forEach { Text(it.text + " · " + it.meaning) }
                    Choice("Retry missed") {
                        retry = true; played = false
                        round = ListeningRound.start(course,voice.saved,active.missed)
                    }
                }
            }
            Text("Listen before choosing a meaning. Replay at either speed. No microphone needed.")
            Text(if (savedCount == 0) "Online · Save the audio pack to play offline."
                else "$savedCount phrases available offline. This round uses saved clips only.",color = Mist)
            if (study.heard > 0) Text("First attempts · ${study.understood} of ${study.heard} correct")
            Action(if (active == null) "Start listening" else "New round") {
                retry = false; played = false; round = ListeningRound.start(course,voice.saved)
            }
        } else {
            Label("Listen   ${active.position+1} / ${active.questions.size}")
            Text("What did you hear?",fontSize = 21.sp)
            Listen(q.id,course.practice.getValue(q.id)) { played = true }
            if (active.choice != null) {
                Text(if (active.choice == q.meaning) "Correct" else "You chose · ${active.choice}",color = Sand)
                Heading(q.text)
                Text(q.meaning)
                Text(q.stress.orEmpty(),color = Mist)
                Action(if (active.position == active.questions.lastIndex) "See results" else "Next question") {
                    voice.stop(); round = active.next()
                }
            } else if (played) {
                active.options[active.position].forEach { answer ->
                    Choice(answer) {
                        if (round == active) {
                            round = active.answer(answer)
                            if (!retry) update(study.copy(heard = study.heard+1,understood = study.understood + if (q.meaning == answer) 1 else 0))
                        }
                    }
                }
            } else Text("Play the clip through to reveal three meanings.",color = Mist)
            TextButton({ voice.stop(); round = null }) { Text("End round") }
        }
    }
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

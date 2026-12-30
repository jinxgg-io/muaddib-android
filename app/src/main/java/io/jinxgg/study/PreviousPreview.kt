package io.jinxgg.study

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp

@Composable
internal fun PreviousPreview(course: Course, study: Study, today: Long, update: (Study) -> Unit) {
    val voice = LocalVoice.current
    var open by rememberSaveable { mutableStateOf(false) }
    TextButton(onClick = { open = true }) { Text("Moving from an older preview?") }
    if (!open) return
    var lessons by rememberSaveable { mutableStateOf(intArrayOf()) }
    var bookmarks by rememberSaveable { mutableStateOf(emptyArray<String>()) }
    var audio by rememberSaveable { mutableStateOf(false) }
    var expand by rememberSaveable { mutableStateOf(false) }
    val canDownload = voice.saved.size < course.audio.size
    AlertDialog(
        onDismissRequest = { open = false },
        title = { Text("Continue your studies") },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState())) {
                Text("Check your old app and mark finished lessons here. New reviews start tomorrow. Past scores and review dates stay in the old app.")
                Spacer(Modifier.height(16.dp))
                Label("Completed lessons")
                course.lessons.take(10).forEachIndexed { i, lesson ->
                    if (i !in study.completed) {
                        Option(lesson.title, i in lessons) {
                            lessons = if (it) lessons + i else lessons.filterNot { index -> index == i }.toIntArray()
                        }
                    }
                }
                TextButton({ expand = !expand }) {
                    Text(if (expand) "Hide bookmarks" else "Add bookmarks (${bookmarks.size})")
                }
                if (expand) {
                    course.items.take(32).filterNot { it.id in study.saved }.forEach { entry ->
                        Option(entry.text, entry.id in bookmarks) {
                            bookmarks = if (it) bookmarks + entry.id else bookmarks.filterNot { id -> id == entry.id }.toTypedArray()
                        }
                    }
                }
                if (canDownload) {
                    Option("Download missing audio from dedalvs.com (about ${course.audioBytes / 1000000} MB total)",audio) { audio = it }
                    Text("See download progress in Speak.",color = Mist)
                }
            }
        },
        confirmButton = {
            TextButton(
                enabled = (lessons.isNotEmpty() || bookmarks.isNotEmpty() || (audio && canDownload)) &&
                    !(audio && voice.syncing),
                onClick = {
                    update(study.markPrevious(course,lessons.toSet(),bookmarks.toSet(),today))
                    if (audio && canDownload) voice.sync()
                    open = false
                }
            ) { Text("Apply") }
        },
        dismissButton = { TextButton({ open = false }) { Text("Cancel") } }
    )
}

@Composable
private fun Option(label: String, checked: Boolean, change: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().heightIn(min = 48.dp).toggleable(checked, role = Role.Checkbox,
        onValueChange = change),verticalAlignment = Alignment.CenterVertically) {
        Checkbox(checked, onCheckedChange = null)
        Spacer(Modifier.width(10.dp))
        Text(label)
    }
}

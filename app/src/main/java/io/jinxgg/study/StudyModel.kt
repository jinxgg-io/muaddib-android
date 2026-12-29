package io.jinxgg.study

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import androidx.room.Room
import com.google.gson.Gson
import kotlinx.coroutines.*
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.MutableStateFlow

class StudyModel(app: Application) : AndroidViewModel(app) {
    private val gson = Gson()
    val course: Course = app.assets.open("course.json").bufferedReader().use {
        gson.fromJson(it, Course::class.java)
    }
    private val db = Room.databaseBuilder(app, Journal::class.java, "study.db").build()
    val state = MutableStateFlow<Study?>(null)
    private val writes = Channel<Study>(Channel.CONFLATED)

    init {
        viewModelScope.launch(Dispatchers.IO) {
            val dao = db.entries()
            state.value = dao.read()?.let { gson.fromJson(it, Study::class.java) }
                ?: Study().start(course, 0, 0)
            for (snapshot in writes) {
                dao.write(Journal.Snapshot().apply { json = gson.toJson(snapshot) })
            }
        }
    }

    fun update(next: Study) {
        state.value = next
        writes.trySend(next)
    }
}

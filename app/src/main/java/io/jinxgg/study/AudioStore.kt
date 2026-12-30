package io.jinxgg.study

import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import java.io.File
import java.net.URL
import java.security.MessageDigest
import javax.net.ssl.HttpsURLConnection

internal const val DialogueClip = "STILGAR_DUNE2_157"

internal fun audioUrl(id: String): String {
    val folder = when {
        id.matches(Regex("(MISC|SC[0-9]+)_[A-Z0-9]+_DUNE2_[0-9]+[A-Z]?")) -> "dune-part-two/walla"
        id.matches(Regex("GROUP_ROYALTYADR_([1-9]|1[0-7])")) -> "dune"
        id.matches(Regex("CCE_([1-9]|1[0-9]|20)")) -> "dune-part-two/misc"
        id.matches(Regex("[A-Z][A-Z0-9]*_DUNE_[0-9]+[A-Z]?")) -> "dune"
        id.matches(Regex("[A-Z][A-Z0-9]*_DUNE2_[0-9]+[A-Z]?")) -> "dune-part-two"
        else -> error("Unknown recording")
    }
    return "https://dedalvs.com/work/$folder/audio/$id.mp3"
}

private const val MaxBytes = 1024 * 1024

private fun download(url: String): ByteArray {
    val request = URL(url).openConnection() as HttpsURLConnection
    try {
        request.instanceFollowRedirects = false
        request.connectTimeout = 10000
        request.readTimeout = 15000
        check(request.responseCode == 200 && request.contentLengthLong <= MaxBytes)
        return request.inputStream.use { input ->
            val out = java.io.ByteArrayOutputStream()
            val buffer = ByteArray(16384)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                check(out.size() + n <= MaxBytes)
                out.write(buffer,0,n)
            }
            out.toByteArray()
        }
    } finally { request.disconnect() }
}

// Only the bundled catalogue can address a file. A partial response is never playable.
internal class AudioStore(
    private val dir: File, private val hashes: Map<String,String>,
    private val fetch: (String) -> ByteArray = ::download
) {
    val ids get() = hashes.keys
    private fun file(id: String): File {
        require(id in ids)
        audioUrl(id)
        return File(dir,"$id.mp3")
    }

    private fun verified(id: String, data: ByteArray): Boolean {
        val hash = MessageDigest.getInstance("SHA-256").digest(data)
        return hash.joinToString("") { (it.toInt() and 255).toString(16).padStart(2,'0') } == hashes[id]
    }

    fun saved(id: String): ByteArray? {
        val f = file(id)
        if (!f.isFile || f.length() !in 1L..MaxBytes.toLong()) return null
        return runCatching { f.readBytes() }.getOrNull()?.takeIf { verified(id,it) }
    }

    suspend fun load(id: String, save: Boolean = false): ByteArray {
        saved(id)?.let { return it }
        val data = fetch(audioUrl(id))
        currentCoroutineContext().ensureActive()
        check(verified(id,data))
        if (save) {
            dir.mkdirs()
            val temp = File.createTempFile("clip-", ".part", dir)
            try {
                temp.writeBytes(data)
                currentCoroutineContext().ensureActive()
                check(temp.renameTo(file(id)))
            } finally { temp.delete() }
        }
        return data
    }

    fun remove() { check(dir.deleteRecursively()) }
}

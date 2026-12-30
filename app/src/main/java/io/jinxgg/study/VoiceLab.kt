package io.jinxgg.study

import kotlin.math.*

// Timing and relative energy only. Playback always uses the hash-checked source file.
data class Practice(val startMs: Int, val endMs: Int, val durationMs: Int, val levels: List<Int>)

internal val soundExamples = linkedMapOf("a" to "ref_film_thaa", "e" to "ref_film_e", "i" to "CCE_14",
    "o" to "ref_film_noqcho", "u" to "ref_film_hu")
internal val soundTips = mapOf(
    "a" to "Open your jaw and keep your tongue forward. Hold aa longer than a.",
    "e" to "Use a relaxed, open e as in get. Keep the sound steady.",
    "i" to "Raise the front of your tongue. Keep your lips unrounded. Hold ii longer than i.",
    "o" to "Round your lips for o. Keep your tongue lower than for u.",
    "u" to "Round your lips and raise the back of your tongue. Hold uu longer than u."
)

internal fun Course.words() = dictionary().filter { it.id in practice && ' ' !in it.text }
    .sortedBy { it.text.lowercase() }

internal data class ListeningRound(
    val questions: List<Term>, val options: List<List<String>>,
    val position: Int = 0, val choice: String? = null, val missed: List<Term> = emptyList()
) {
    val current get() = questions.getOrNull(position)
    fun answer(value: String): ListeningRound {
        val target = current ?: return this
        if (choice != null || value !in options[position]) return this
        return copy(choice = value, missed = if (value == target.meaning) missed else missed + target)
    }
    fun next() = if (choice == null) this else copy(position = position+1,choice = null)

    companion object {
        fun start(course: Course, saved: Set<String>, retry: List<Term>? = null): ListeningRound {
            val all = course.dictionary().filter { it.isLesson }
            val offline = all.filter { it.id in saved }
            val pool = offline.ifEmpty { all }
            val questions = (retry ?: pool).shuffled().take(5)
            val choices = questions.map { q ->
                val group = course.listening.first { q.id in it }
                val others = group.filter { it != q.id }.shuffled().take(2)
                (others.map { course.entry(it).meaning } + q.meaning).shuffled()
            }
            return ListeningRound(questions,choices)
        }
    }
}

data class VowelFocus(val id: String, val vowel: String, val holdMs: Int?)
// Voluntary local judgments about the cue, never the speaker.
data class CueVotes(val counts: Map<String,Int> = emptyMap()) {
    fun vote(kind: String, result: String): CueVotes {
        if (kind !in kinds || result !in options) return this
        val key = "$kind/$result"
        return copy(counts = counts + (key to (counts.getOrDefault(key,0)+1)))
    }
    fun summary(kind: String) = options.joinToString(" · ") { "$it ${counts.getOrDefault("$kind/$it",0)}" }
    companion object {
        val kinds = listOf("Vowel","Interval","Pacing")
        val options = listOf("Useful","Misleading","Unsure")
    }
}

data class TimingFocus(val id: String, val gapMs: Int)
internal data class SoundReport(
    val durationMs: Int, val levels: List<Int>, val vowel: String?, val warning: String?,
    val holdMs: Int? = null, val gapMs: Int? = null
) {
    fun gapAdvice(target: TimingFocus): String? {
        if (warning != null) return null
        val gap = gapMs ?: return "No single clear dip. Say the word once in a quiet room."
        return "Quiet interval · $gap ms in your take · ${target.gapMs} ms in the example. Compare by ear."
    }

    fun advice(expected: Int, sound: String? = null): String = when {
        warning != null -> warning
        sound != null && vowel == null -> "No clear vowel. Hold one steady sound for about a second."
        sound != null && vowel == sound -> "Closest vowel · $vowel. That matches your target."
        sound != null -> "Closest vowel · $vowel. Try $sound again using the cue above."
        durationMs < expected * .72 -> "Shorter than the example. Try slowing down and holding doubled sounds."
        durationMs > expected * 1.38 -> "Longer than the example. Try one smooth repetition with shorter pauses."
        else -> "Similar length. Compare where the strongest syllable falls."
    }
}

// Input is mono, normalised to ±1. A fixed analysis rate keeps phone and tablet results comparable.
internal object VoiceLab {
    private const val Rate = 8000
    private val targets = listOf(740 to 1380,505 to 1940,310 to 2350,465 to 880,305 to 810)
    private val window = DoubleArray(319) { .54 - .46*cos(2*PI*it/318) }
    private val cosine = Array(157) { f -> DoubleArray(11) { cos(PI*f*it/200) } }
    private val sine = Array(157) { f -> DoubleArray(11) { sin(PI*f*it/200) } }

    fun analyse(raw: FloatArray, rate: Int, listenForVowel: Boolean, focusWord: Boolean = false): SoundReport {
        val quiet = SoundReport(0,emptyList(),null,"Too little clear audio. Move closer and try again.")
        if (rate !in Rate..96000 || raw.size < rate/8 || raw.size > 14*rate || raw.any { !it.isFinite() }) return quiet
        val samples = DoubleArray((raw.size.toLong()*Rate/rate).toInt()) { i ->
            val start = (i.toLong()*rate/Rate).toInt()
            val end = ((i+1L)*rate/Rate).toInt()
            var sum = 0.0
            for (j in start until end) sum += raw[j]
            sum/(end-start)
        }
        val rms = DoubleArray(samples.size/80) { i ->
            var sq = 0.0
            for (j in 0 until 80) { val s = samples[i*80+j]; sq += s*s }
            sqrt(sq/80)
        }
        val peak = rms.maxOrNull() ?: return quiet
        if (!peak.isFinite() || peak < .006) return quiet
        val gate = max(.002,.095*peak)
        val active = rms.indices.filter { i ->
            rms[i] >= gate && ((i>0 && rms[i-1] >= gate) || (i<rms.lastIndex && rms[i+1] >= gate))
        }
        if (active.size < 10) return quiet
        val lo = active.first()
        val hi = active.last()+1
        val levels = List(min(24,hi-lo)) { i ->
            val from = lo + i*(hi-lo)/min(24,hi-lo)
            val to = lo + (i+1)*(hi-lo)/min(24,hi-lo)
            ((from until to).maxOf { rms[it] }*100/peak).roundToInt()
        }
        val warning = when {
            raw.count { abs(it) >= .995f } > rate*(hi-lo)/10000 -> "The sound is clipping. Move away from the microphone and try again."
            rms.sortedArray()[rms.size/5] > peak*.45 && !listenForVowel -> "Leave a short silence before and after the take in a quieter room."
            else -> null
        }
        val check = listenForVowel || (focusWord && hi-lo <= 200)
        val match = if (check && warning == null) recognise(samples,rms,lo,hi,peak) else null
        val gap = if (!listenForVowel && warning == null && hi-lo <= 200) gap(rms,lo,hi,peak) else null
        return SoundReport((hi-lo)*10,levels,match?.first,warning,match?.second,gap)
    }

    // One bounded low-energy interval, flanked by at least 40 ms of strong signal.
    // Abstain on multiple dips. The envelope cannot identify a consonant.
    private fun gap(rms: DoubleArray, lo: Int, hi: Int, peak: Double): Int? {
        var before = 0
        var remaining = (lo until hi).count { rms[it] >= .25*peak }
        var run = 0
        var found: Int? = null
        for (i in lo until hi) {
            if (rms[i] < .14*peak) { run++; continue }
            if (run >= 3 && before >= 4 && remaining >= 4) {
                if (found != null || run > 50) return null
                found = run*10
            }
            run = 0
            if (rms[i] >= .25*peak) { before++; remaining-- }
        }
        return found
    }

    private fun recognise(samples: DoubleArray, rms: DoubleArray, lo: Int, hi: Int, peak: Double): Pair<String,Int?>? {
        val votes = IntArray(5)
        val marks = mutableListOf<Int>()
        for (i in lo..min(hi-4,lo+196) step 2) {
            val vote = if (rms[i+1] < peak*.22) -2 else classify(samples.copyOfRange(i*80,i*80+320)) ?: -1
            marks.add(vote)
            if (vote >= 0) votes[vote]++
        }
        val best = votes.indices.maxBy { votes[it] }
        if (votes[best] < 6 || votes[best] < .6*marks.count { it != -2 }) return null
        // Bridge at most two uncertain frames, never silence or a different vowel.
        var start = -1
        var last = -1
        var longest = 0
        var count = 0
        marks.forEachIndexed { index, mark ->
            if (mark == best) {
                if (start < 0 || index-last > 3) { start = index; count = 0 }
                last = index
                count++
                if (count >= 5) longest = max(longest,(index-start)*20+40)
            } else if (mark != -1) start = -1
        }
        return "aeiou"[best].toString() to longest.takeIf { it > 0 }
    }

    // Reject unvoiced frames, fit a tenth-order LPC envelope, then compare the two lowest resonances.
    private fun classify(x: DoubleArray): Int? {
        val avg = x.average()
        for (i in x.indices) x[i] -= avg
        fun correlation(data: DoubleArray, lag: Int): Double {
            var sum = 0.0
            for (i in lag until data.size) sum += data[i]*data[i-lag]
            return sum
        }
        val energy = correlation(x,0)
        if (energy < .001 || (20..119).none { correlation(x,it)*320 >= .6*energy*(320-it) }) return null
        val w = DoubleArray(319) { (x[it+1]-.96*x[it])*window[it] }
        val r = DoubleArray(11) { correlation(w,it) }
        var error = r[0]*1.0001
        val a = DoubleArray(11)
        a[0] = 1.0
        for (m in 1..10) {
            if (error <= 1e-12) return null
            val k = -(0 until m).sumOf { a[it]*r[m-it] } / error
            val prev = a.copyOf()
            for (j in 1 until m) a[j] += k*prev[m-j]
            a[m] = k
            error *= 1-k*k
        }
        val spec = DoubleArray(157) { f ->
            var re = 0.0; var im = 0.0
            for (j in a.indices) { re += a[j]*cosine[f][j]; im += a[j]*sine[f][j] }
            re*re+im*im
        }
        val peaks = (9..155).filter { spec[it] < spec[it-1] && spec[it] < spec[it+1] }
        if (peaks.size < 2 || peaks[0] > 53) return null
        val distance = targets.map { (f1,f2) ->
            ln(peaks[0]*20.0/f1).pow(2) + 1.35*ln(peaks[1]*20.0/f2).pow(2)
        }
        val order = distance.indices.sortedBy { distance[it] }
        val d = distance[order[0]]
        return if (d < .16 && distance[order[1]]-d > .026) order[0] else null
    }
}

// The bars for a take and a reference have independent time and gain scales.
// Compare relative positions only. A low-energy valley can be a consonant.
private fun List<Int>.centre(): Double {
    val total = sumOf { it.toDouble()*it }
    return indices.sumOf { (it+0.5)*this[it]*this[it] } / (size*total)
}

private fun List<Int>.valleyMs(duration: Int): Int {
    var width = 0
    var best = 0
    for (v in drop(1).dropLast(1)) {
        width = if (v <= 14) width+1 else 0
        best = max(best,width)
    }
    return best*duration/size
}

internal fun SoundReport.rhythm(sample: Practice): String? {
    if (warning != null || min(durationMs,sample.durationMs) < 400 ||
        levels.size < 8 || sample.levels.size < 8 || levels.none { it > 0 } || sample.levels.none { it > 0 }) return null
    val pause = levels.valleyMs(durationMs)-sample.levels.valleyMs(sample.durationMs)
    val shift = centreShift(levels.centre(),sample.levels.centre())
    return when {
        pause >= 180 -> "Your take has a longer quiet stretch. Listen for where the example joins sounds."
        pause <= -180 -> "The example has a longer quiet stretch. Listen for where it breaks."
        shift < 0 -> "Your louder sounds came earlier. Listen to the second half at slow speed."
        shift > 0 -> "Your louder sounds came later. Listen to the opening at slow speed."
        else -> "The louder sounds fall at a similar point. Listen for differences in individual sounds."
    }
}

private fun centreShift(take: Double, example: Double) = when {
    take-example > .10 -> 1
    example-take > .10 -> -1
    else -> 0
}

internal fun SoundReport.vowelAdvice(target: VowelFocus): String? {
    if (warning != null) return null
    val expected = target.vowel
    if (vowel == null || holdMs == null || durationMs > 2000)
        return "No stable vowel estimate. Say the word once with a little silence on each side."
    if (vowel != expected)
        return "Closest sound · $vowel. Listen for $expected. ${soundTips.getValue(expected)}"
    val example = target.holdMs ?: return "Closest sound · $vowel. Listen for it in both syllables."
    val cue = when {
        holdMs < .72*example -> "Try holding $expected a little longer."
        holdMs > 1.38*example -> "Try a shorter $expected."
        else -> "Similar hold. Compare both by ear."
    }
    return "Closest sound · $vowel. Steady portion ≈ $holdMs ms · example ≈ $example ms. $cue"
}

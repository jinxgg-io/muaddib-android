package io.jinxgg.study

import android.media.*
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive

// Decode from the beginning. Seeking by byte offset is inaccurate for variable bit rate MP3s.
internal class AudioSamples(val data: FloatArray, val rate: Int) {
    fun excerpt(p: Practice): ByteArray {
        val start = p.startMs.toLong()*rate/1000
        val end = minOf(data.size.toLong(),p.endMs.toLong()*rate/1000)
        require(start >= 0 && end > start)
        val count = (end-start).toInt()*2
        return ByteBuffer.allocate(count+44).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray()); putInt(count+36); put("WAVEfmt ".toByteArray()); putInt(16)
            putShort(1); putShort(1); putInt(rate); putInt(rate*2); putShort(2); putShort(16)
            put("data".toByteArray()); putInt(count)
            for (i in start.toInt() until end.toInt()) putShort((data[i]*32768).toInt().coerceIn(-32768,32767).toShort())
        }.array()
    }

    companion object {
        suspend fun decode(bytes: ByteArray, endMs: Int): AudioSamples {
            val reader = MediaExtractor()
            var decoder: MediaCodec? = null
            try {
                reader.setDataSource(Clip(bytes))
                val f = reader.getTrackFormat(0)
                val mime = checkNotNull(f.getString(MediaFormat.KEY_MIME))
                val rate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                require(mime.startsWith("audio/") && rate in 8000..96000 && endMs in 1..90000)
                val out = FloatArray((rate.toLong()*endMs/1000).toInt())
                reader.selectTrack(0)
                val codec = MediaCodec.createDecoderByType(mime)
                decoder = codec
                codec.configure(f,null,null,0)
                codec.start()
                var channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                val info = MediaCodec.BufferInfo()
                var done = false
                var size = 0
                var idle = 0
                while (size < out.size) {
                    currentCoroutineContext().ensureActive()
                    check(idle++ < 250)
                    if (!done) {
                        val input = codec.dequeueInputBuffer(5000)
                        if (input >= 0) {
                            val buffer = checkNotNull(codec.getInputBuffer(input))
                            val n = reader.readSampleData(buffer,0)
                            if (n < 0) {
                                codec.queueInputBuffer(input,0,0,0,MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                                done = true
                            } else {
                                codec.queueInputBuffer(input,0,n,reader.sampleTime,0)
                                reader.advance()
                            }
                            idle = 0
                        }
                    }
                    val index = codec.dequeueOutputBuffer(info,5000)
                    if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        val format = codec.outputFormat
                        channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        check(format.getInteger(MediaFormat.KEY_SAMPLE_RATE) == rate)
                        if (format.containsKey(MediaFormat.KEY_PCM_ENCODING))
                            check(format.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_16BIT)
                    } else if (index >= 0) {
                        idle = 0
                        if (info.size > 0) {
                            val pcm = checkNotNull(codec.getOutputBuffer(index)).order(ByteOrder.LITTLE_ENDIAN)
                            check(channels in 1..8)
                            while (pcm.remaining() >= 2*channels && size < out.size) {
                                var sum = 0
                                repeat(channels) { sum += pcm.short.toInt() }
                                out[size++] = sum / (channels*32768f)
                            }
                        }
                        codec.releaseOutputBuffer(index,false)
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) break
                    }
                }
                check(size > 0)
                return AudioSamples(if (size == out.size) out else out.copyOf(size),rate)
            } finally {
                decoder?.release()
                reader.release()
            }
        }
    }
}

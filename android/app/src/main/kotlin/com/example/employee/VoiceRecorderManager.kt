package com.example.employee

import android.annotation.SuppressLint
import android.content.Context
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.audiofx.AcousticEchoCanceler
import android.media.audiofx.AutomaticGainControl
import android.media.audiofx.NoiseSuppressor
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.concurrent.thread
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/**
 * Native Android voice recorder & player with hardware + DSP noise suppression.
 * Records 16kHz mono PCM via VOICE_COMMUNICATION, attaches NoiseSuppressor /
 * AutomaticGainControl / AcousticEchoCanceler, applies high-pass + adaptive
 * noise-gate filtering, and writes a compact AAC (.m4a) file (with WAV fallback).
 */
class VoiceRecorderManager(private val context: Context) {
    companion object {
        private const val SAMPLE_RATE = 16000
        private const val CHANNEL_CONFIG = AudioFormat.CHANNEL_IN_MONO
        private const val AUDIO_FORMAT = AudioFormat.ENCODING_PCM_16BIT
        private const val AAC_BIT_RATE = 32000
    }

    @Volatile
    private var isRecording = false

    @Volatile
    private var currentAmplitude = 0.0

    @Volatile
    private var hardwareNoiseSuppressorActive = false

    private var audioRecord: AudioRecord? = null
    private var noiseSuppressor: NoiseSuppressor? = null
    private var automaticGainControl: AutomaticGainControl? = null
    private var echoCanceler: AcousticEchoCanceler? = null
    private var recordingThread: Thread? = null

    private var outputFile: File? = null
    private var recordingStartMs: Long = 0L

    private var mediaPlayer: MediaPlayer? = null
    private var currentPlayingPath: String? = null

    @SuppressLint("MissingPermission")
    fun startRecording(fileNamePrefix: String = "voice_note"): Map<String, Any> {
        if (isRecording) {
            throw IllegalStateException("Recording is already in progress")
        }

        val minBufSize = AudioRecord.getMinBufferSize(SAMPLE_RATE, CHANNEL_CONFIG, AUDIO_FORMAT)
        val bufferSize = max(minBufSize, SAMPLE_RATE / 5 * 2) // >= 200ms buffer

        var recorder = AudioRecord(
            MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            SAMPLE_RATE,
            CHANNEL_CONFIG,
            AUDIO_FORMAT,
            bufferSize
        )
        if (recorder.state != AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            recorder = AudioRecord(
                MediaRecorder.AudioSource.MIC,
                SAMPLE_RATE,
                CHANNEL_CONFIG,
                AUDIO_FORMAT,
                bufferSize
            )
        }
        if (recorder.state != AudioRecord.STATE_INITIALIZED) {
            recorder.release()
            throw IllegalStateException("Unable to initialize microphone recorder")
        }

        val sessionId = recorder.audioSessionId
        hardwareNoiseSuppressorActive = false
        if (NoiseSuppressor.isAvailable()) {
            noiseSuppressor = NoiseSuppressor.create(sessionId)?.apply {
                enabled = true
                hardwareNoiseSuppressorActive = enabled
            }
        }
        if (AutomaticGainControl.isAvailable()) {
            automaticGainControl = AutomaticGainControl.create(sessionId)?.apply {
                enabled = true
            }
        }
        if (AcousticEchoCanceler.isAvailable()) {
            echoCanceler = AcousticEchoCanceler.create(sessionId)?.apply {
                enabled = true
            }
        }

        val rawPcmFile = File(context.cacheDir, "${System.currentTimeMillis()}_${fileNamePrefix}_raw.pcm")
        val targetM4aFile = File(context.cacheDir, "${System.currentTimeMillis()}_$fileNamePrefix.m4a")
        outputFile = targetM4aFile
        audioRecord = recorder
        currentAmplitude = 0.0
        recordingStartMs = System.currentTimeMillis()
        isRecording = true

        recorder.startRecording()

        recordingThread = thread(start = true, name = "VoiceRecorderDSP") {
            writeNoiseSuppressedPcm(recorder, rawPcmFile, bufferSize)
        }

        return mapOf(
            "started" to true,
            "hardwareNoiseSuppressor" to hardwareNoiseSuppressorActive
        )
    }

    fun stopRecording(): Map<String, Any>? {
        if (!isRecording) return null
        isRecording = false

        try {
            audioRecord?.stop()
        } catch (_: Exception) {
        }
        try {
            recordingThread?.join(2000)
        } catch (_: Exception) {
        }
        recordingThread = null

        val durationMs = max(500L, System.currentTimeMillis() - recordingStartMs)
        releaseRecorderEffects()

        val targetM4a = outputFile ?: return null
        val rawPcm = findLatestRawPcm(targetM4a) ?: return null

        val finalFile: File
        if (rawPcm.length() == 0L) {
            rawPcm.delete()
            return null
        }

        finalFile = if (encodePcmToM4a(rawPcm, targetM4a)) {
            rawPcm.delete()
            targetM4a
        } else {
            val wavFile = File(targetM4a.parentFile, targetM4a.nameWithoutExtension + ".wav")
            convertPcmToWav(rawPcm, wavFile)
            rawPcm.delete()
            wavFile
        }

        outputFile = null
        currentAmplitude = 0.0

        return mapOf(
            "path" to finalFile.absolutePath,
            "name" to finalFile.name,
            "size" to finalFile.length(),
            "durationMs" to durationMs,
            "noiseSuppressed" to true,
            "hardwareNoiseSuppressor" to hardwareNoiseSuppressorActive
        )
    }

    fun cancelRecording() {
        if (!isRecording) return
        isRecording = false
        try {
            audioRecord?.stop()
        } catch (_: Exception) {
        }
        try {
            recordingThread?.join(1500)
        } catch (_: Exception) {
        }
        recordingThread = null
        releaseRecorderEffects()

        outputFile?.let { target ->
            findLatestRawPcm(target)?.delete()
            if (target.exists()) target.delete()
        }
        outputFile = null
        currentAmplitude = 0.0
    }

    fun getAmplitude(): Double = currentAmplitude

    fun playAudio(path: String): Map<String, Any> {
        val file = File(path)
        if (!file.exists()) {
            throw IllegalArgumentException("Audio file not found: $path")
        }

        stopAudio()

        val player = MediaPlayer().apply {
            setDataSource(path)
            prepare()
            start()
        }
        mediaPlayer = player
        currentPlayingPath = path

        return mapOf(
            "isPlaying" to true,
            "durationMs" to player.duration,
            "positionMs" to player.currentPosition,
            "path" to path
        )
    }

    fun pauseAudio() {
        mediaPlayer?.let {
            if (it.isPlaying) it.pause()
        }
    }

    fun resumeAudio() {
        mediaPlayer?.let {
            if (!it.isPlaying) it.start()
        }
    }

    fun seekAudio(positionMs: Int) {
        mediaPlayer?.let {
            val clamped = positionMs.coerceIn(0, max(0, it.duration))
            it.seekTo(clamped)
        }
    }

    fun stopAudio() {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
        currentPlayingPath = null
    }

    fun getPlaybackState(): Map<String, Any?> {
        val player = mediaPlayer
        if (player == null) {
            return mapOf(
                "isPlaying" to false,
                "positionMs" to 0,
                "durationMs" to 0,
                "path" to null
            )
        }
        return try {
            mapOf(
                "isPlaying" to player.isPlaying,
                "positionMs" to player.currentPosition,
                "durationMs" to player.duration,
                "path" to currentPlayingPath
            )
        } catch (_: Exception) {
            mapOf(
                "isPlaying" to false,
                "positionMs" to 0,
                "durationMs" to 0,
                "path" to null
            )
        }
    }

    fun release() {
        cancelRecording()
        stopAudio()
    }

    private fun releaseRecorderEffects() {
        try {
            noiseSuppressor?.release()
        } catch (_: Exception) {
        }
        noiseSuppressor = null
        try {
            automaticGainControl?.release()
        } catch (_: Exception) {
        }
        automaticGainControl = null
        try {
            echoCanceler?.release()
        } catch (_: Exception) {
        }
        echoCanceler = null
        try {
            audioRecord?.release()
        } catch (_: Exception) {
        }
        audioRecord = null
    }

    private var lastRawPcmFile: File? = null

    private fun findLatestRawPcm(targetM4a: File): File? {
        return lastRawPcmFile?.takeIf { it.exists() }
    }

    /**
     * Captures microphone PCM frames and applies:
     * 1) 1st-order high-pass filter (~100 Hz) to cut wind, fan rumble, and handling thuds
     * 2) Adaptive noise-floor estimator + smooth soft-knee spectral noise gate so background
     *    noise is suppressed during speech pauses and reduced underneath voice.
     */
    private fun writeNoiseSuppressedPcm(recorder: AudioRecord, rawFile: File, bufferSizeBytes: Int) {
        lastRawPcmFile = rawFile
        val frameSamples = 320 // 20 ms at 16 kHz
        val shortBuf = ShortArray(frameSamples)
        val outBytes = ByteArray(frameSamples * 2)

        // High-pass filter state (~100 Hz @ 16kHz -> RC = 1/(2*pi*100), alpha ~ 0.962)
        val hpAlpha = 0.962f
        var prevInput = 0f
        var prevOutput = 0f

        // Adaptive noise floor & smooth gate gain
        var noiseFloorRms = 140f
        var gateGain = 0.08f
        var hangoverFrames = 0

        FileOutputStream(rawFile).use { fos ->
            while (isRecording) {
                val readCount = recorder.read(shortBuf, 0, frameSamples)
                if (readCount <= 0) continue

                val filtered = FloatArray(readCount)
                var sumSq = 0.0
                for (i in 0 until readCount) {
                    val sample = shortBuf[i].toFloat()
                    val hp = hpAlpha * (prevOutput + sample - prevInput)
                    prevInput = sample
                    prevOutput = hp
                    filtered[i] = hp
                    sumSq += (hp * hp).toDouble()
                }

                val rms = sqrt(sumSq / readCount).toFloat()

                // Update adaptive noise floor slowly when signal is near ambient floor
                if (rms < noiseFloorRms * 2.2f) {
                    noiseFloorRms = 0.94f * noiseFloorRms + 0.06f * max(40f, rms)
                } else {
                    noiseFloorRms = 0.997f * noiseFloorRms + 0.003f * rms
                }

                val speechThreshold = max(260f, noiseFloorRms * 2.4f)
                val targetGain: Float
                if (rms >= speechThreshold) {
                    hangoverFrames = 10 // ~200ms speech tail hold so words don't clip
                    targetGain = 1.0f
                } else if (hangoverFrames > 0) {
                    hangoverFrames--
                    targetGain = 0.85f
                } else {
                    // Attenuate background noise smoothly by ~24dB
                    val ratio = (rms / speechThreshold).coerceIn(0f, 1f)
                    targetGain = (0.04f + 0.12f * ratio)
                }

                // Smooth envelope per frame to avoid clicks
                var peakAbs = 0f
                val step = (targetGain - gateGain) / readCount
                for (i in 0 until readCount) {
                    gateGain += step
                    // Gentle soft-limiter + subtle voice presence boost
                    val cleaned = (filtered[i] * gateGain * 1.15f)
                        .coerceIn(-32767f, 32767f)
                    val s = cleaned.toInt().toShort()
                    peakAbs = max(peakAbs, abs(cleaned))
                    outBytes[i * 2] = (s.toInt() and 0xFF).toByte()
                    outBytes[i * 2 + 1] = ((s.toInt() shr 8) and 0xFF).toByte()
                }

                // Normalized UI metering (0.0 .. 1.0)
                val normalized = (rms / 6500f).coerceIn(0.0f, 1.0f).toDouble()
                currentAmplitude = if (targetGain < 0.2f) normalized * 0.15 else normalized

                fos.write(outBytes, 0, readCount * 2)
            }
        }
    }

    private fun encodePcmToM4a(pcmFile: File, m4aFile: File): Boolean {
        var codec: MediaCodec? = null
        var muxer: MediaMuxer? = null
        return try {
            val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, SAMPLE_RATE, 1).apply {
                setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
                setInteger(MediaFormat.KEY_BIT_RATE, AAC_BIT_RATE)
                setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 16384)
            }
            codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()

            muxer = MediaMuxer(m4aFile.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            var trackIndex = -1
            var muxerStarted = false

            val bufferInfo = MediaCodec.BufferInfo()
            val pcmBytes = pcmFile.readBytes()
            var offset = 0
            var totalSamplesEncoded = 0L
            var inputDone = false
            var outputDone = false

            while (!outputDone) {
                if (!inputDone) {
                    val inIdx = codec.dequeueInputBuffer(10000)
                    if (inIdx >= 0) {
                        val inBuf = codec.getInputBuffer(inIdx)
                        if (inBuf != null) {
                            inBuf.clear()
                            if (offset >= pcmBytes.size) {
                                codec.queueInputBuffer(
                                    inIdx,
                                    0,
                                    0,
                                    (totalSamplesEncoded * 1_000_000L) / SAMPLE_RATE,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM
                                )
                                inputDone = true
                            } else {
                                val chunk = min(inBuf.remaining(), pcmBytes.size - offset)
                                inBuf.put(pcmBytes, offset, chunk)
                                val ptsUs = (totalSamplesEncoded * 1_000_000L) / SAMPLE_RATE
                                codec.queueInputBuffer(inIdx, 0, chunk, ptsUs, 0)
                                offset += chunk
                                totalSamplesEncoded += (chunk / 2)
                            }
                        }
                    }
                }

                val outIdx = codec.dequeueOutputBuffer(bufferInfo, 10000)
                when {
                    outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        if (!muxerStarted) {
                            trackIndex = muxer.addTrack(codec.outputFormat)
                            muxer.start()
                            muxerStarted = true
                        }
                    }
                    outIdx >= 0 -> {
                        val outBuf = codec.getOutputBuffer(outIdx)
                        if (outBuf != null && (bufferInfo.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0 && bufferInfo.size > 0 && muxerStarted) {
                            outBuf.position(bufferInfo.offset)
                            outBuf.limit(bufferInfo.offset + bufferInfo.size)
                            muxer.writeSampleData(trackIndex, outBuf, bufferInfo)
                        }
                        codec.releaseOutputBuffer(outIdx, false)
                        if ((bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                }
            }

            muxerStarted && m4aFile.exists() && m4aFile.length() > 0
        } catch (_: Exception) {
            if (m4aFile.exists()) m4aFile.delete()
            false
        } finally {
            try {
                codec?.stop()
            } catch (_: Exception) {
            }
            try {
                codec?.release()
            } catch (_: Exception) {
            }
            try {
                muxer?.stop()
            } catch (_: Exception) {
            }
            try {
                muxer?.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun convertPcmToWav(pcmFile: File, wavFile: File) {
        val pcmDataLen = pcmFile.length()
        val totalDataLen = pcmDataLen + 36
        val byteRate = SAMPLE_RATE * 1 * 16 / 8

        val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray())
            putInt(totalDataLen.toInt())
            put("WAVE".toByteArray())
            put("fmt ".toByteArray())
            putInt(16)
            putShort(1.toShort()) // PCM
            putShort(1.toShort()) // Mono
            putInt(SAMPLE_RATE)
            putInt(byteRate)
            putShort(2.toShort()) // Block align
            putShort(16.toShort()) // Bits per sample
            put("data".toByteArray())
            putInt(pcmDataLen.toInt())
        }.array()

        FileOutputStream(wavFile).use { fos ->
            fos.write(header)
            pcmFile.inputStream().use { input ->
                input.copyTo(fos)
            }
        }
    }
}

package ai.musicmind.musicmind

import android.Manifest
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    private val handler = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var recorder: AudioRecord? = null
    private var recording = AtomicBoolean(false)
    private var pending: MethodChannel.Result? = null
    private var generation = 0

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        EventChannel(engine.dartExecutor.binaryMessenger, "ai.musicmind/pcm").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) { sink = events }
            override fun onCancel(arguments: Any?) { stopCapture(); sink = null }
        })
        MethodChannel(engine.dartExecutor.binaryMessenger, "ai.musicmind/microphone").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    if (pending != null || recorder != null) { result.error("busy", "Microphone is already starting or recording.", null) }
                    else if (Build.VERSION.SDK_INT >= 23 && checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        pending = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 1091)
                    } else { startCapture(result) }
                }
                "stop" -> { stopCapture(); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 1091) {
            val result = pending ?: return
            pending = null
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) startCapture(result)
            else result.error("permission", "Allow microphone access in Android Settings > Apps > MusicMind > Permissions, then retry.", null)
        }
    }

    @Suppress("MissingPermission")
    private fun startCapture(result: MethodChannel.Result) {
        try {
            val rate = 48000
            val minimum = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
            require(minimum > 0) { "This device cannot capture 48 kHz mono audio." }
            val audio = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, maxOf(minimum, 16384))
            recorder = audio
            check(audio.state == AudioRecord.STATE_INITIALIZED) { "Microphone initialization failed." }
            audio.startRecording()
            check(audio.recordingState == AudioRecord.RECORDSTATE_RECORDING) { "Microphone could not start." }
            val active = AtomicBoolean(true)
            recording = active
            val token = ++generation
            Thread({
                val samples = ShortArray(4096)
                try {
                    while (active.get()) {
                        var offset = 0
                        while (active.get() && offset < samples.size) {
                            val count = audio.read(samples, offset, samples.size - offset, AudioRecord.READ_BLOCKING)
                            check(count > 0) { "Microphone read failed." }
                            offset += count
                        }
                        if (active.get()) {
                            val bytes = ByteBuffer.allocate(samples.size * 2).order(ByteOrder.LITTLE_ENDIAN)
                            bytes.asShortBuffer().put(samples)
                            handler.post { if (active.get() && token == generation) sink?.success(mapOf("samples" to bytes.array(), "sampleRate" to rate)) }
                        }
                    }
                } catch (_: Exception) {
                    handler.post { if (active.get() && token == generation) { sink?.error("capture", "Microphone interrupted. Restart the tuner.", null); stopCapture() } }
                } finally { audio.release() }
            }, "MusicMindPCM").start()
            result.success(null)
        } catch (_: Exception) {
            val failed = recorder
            stopCapture()
            try { failed?.release() } catch (_: Exception) { }
            result.error("capture", "Microphone unavailable. Check permission and close other recording apps.", null)
        }
    }

    private fun stopCapture() {
        generation++
        recording.set(false)
        pending?.error("cancelled", "Microphone request cancelled.", null)
        pending = null
        val audio = recorder
        recorder = null
        try { audio?.stop() } catch (_: Exception) { }
        // Release in the read thread after the blocking read exits.
    }

    override fun onPause() {
        if (recorder != null) {
            sink?.error("paused", "Tuner stopped when the app left the foreground.", null)
            stopCapture()
        }
        super.onPause()
    }
    override fun onDestroy() { stopCapture(); super.onDestroy() }
}

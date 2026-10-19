package ai.musicmind.musicmind

import android.Manifest
import android.app.Activity
import android.content.Intent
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
    private var exportResult: MethodChannel.Result? = null
    private var exportBytes: ByteArray? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "ai.musicmind/export").setMethodCallHandler { call, result ->
            if (call.method != "save") { result.notImplemented() }
            else if (exportResult != null) { result.error("busy", "Another export is in progress.", null) }
            else {
                try {
                    val content = call.argument<String>("content") ?: throw IllegalArgumentException()
                    val bytes = content.toByteArray(Charsets.UTF_8)
                    require(bytes.size <= 2000000) { "Export exceeds 2 MB." }
                    val filename = call.argument<String>("filename") ?: "musicmind_chart.txt"
                    require(filename.length <= 100 && !filename.contains('/') && !filename.contains('\\'))
                    exportResult = result
                    exportBytes = bytes
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = call.argument<String>("mime") ?: "text/plain"
                        putExtra(Intent.EXTRA_TITLE, filename)
                    }
                    startActivityForResult(intent, 1092)
                } catch (_: Exception) {
                    exportResult = null; exportBytes = null
                    result.error("export", "Could not open the Android file picker.", null)
                }
            }
        }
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

    @Deprecated("Android activity-result compatibility bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 1092) return
        val result = exportResult ?: return
        val bytes = exportBytes
        exportBytes = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || bytes == null) {
            exportResult = null
            result.success(false)
            return
        }
        Thread({
            try {
                val stream = contentResolver.openOutputStream(uri, "wt") ?: throw IllegalStateException()
                stream.use { it.write(bytes); it.flush() }
                handler.post { if (exportResult === result) { exportResult = null; result.success(true) } }
            } catch (_: Exception) {
                try { contentResolver.delete(uri, null, null) } catch (_: Exception) { }
                handler.post { if (exportResult === result) { exportResult = null; result.error("export", "Could not write the selected document. Choose another location.", null) } }
            }
        }, "MusicMindExport").start()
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
    override fun onDestroy() {
        exportResult?.error("cancelled", "Export interrupted. Please retry.", null)
        exportResult = null; exportBytes = null
        stopCapture(); super.onDestroy()
    }
}

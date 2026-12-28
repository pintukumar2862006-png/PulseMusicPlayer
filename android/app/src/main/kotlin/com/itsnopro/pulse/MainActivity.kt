package com.itsnopro.pulse

import android.app.Activity
import android.content.Intent
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Pulse main activity. Extends AudioServiceActivity so background playback,
 * the media notification and the lock screen controls work.
 *
 * Also hosts a small platform channel for:
 *  - bass boost and virtualizer on the player's audio session
 *  - the system delete confirmation for audio files
 */
class MainActivity : AudioServiceActivity() {

    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var pendingDelete: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "applyAudioEffects" -> {
                        val sessionId = call.argument<Int>("sessionId") ?: 0
                        val bass = call.argument<Int>("bassBoost") ?: 0
                        val virt = call.argument<Int>("virtualizer") ?: 0
                        try {
                            applyEffects(sessionId, bass, virt)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("effect_failed", error.message, null)
                        }
                    }

                    "releaseAudioEffects" -> {
                        releaseEffects()
                        result.success(null)
                    }

                    "deleteSongs" -> {
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        deleteSongs(uris, result)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun applyEffects(sessionId: Int, bass: Int, virt: Int) {
        if (sessionId == 0) return

        if (bassBoost?.audioSessionId != sessionId) {
            releaseEffects()
            bassBoost = BassBoost(0, sessionId)
            virtualizer = Virtualizer(0, sessionId)
        }

        bassBoost?.let { effect ->
            effect.setStrength(bass.coerceIn(0, 1000).toShort())
            effect.enabled = bass > 0
        }
        virtualizer?.let { effect ->
            effect.setStrength(virt.coerceIn(0, 1000).toShort())
            effect.enabled = virt > 0
        }
    }

    private fun releaseEffects() {
        try {
            bassBoost?.release()
        } catch (_: Exception) {
        }
        try {
            virtualizer?.release()
        } catch (_: Exception) {
        }
        bassBoost = null
        virtualizer = null
    }

    private fun deleteSongs(uris: List<String>, result: MethodChannel.Result) {
        if (uris.isEmpty()) {
            result.success(false)
            return
        }
        val parsed = uris.mapNotNull { runCatching { Uri.parse(it) }.getOrNull() }
        if (parsed.isEmpty()) {
            result.success(false)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val intentSender =
                    MediaStore.createDeleteRequest(contentResolver, parsed).intentSender
                pendingDelete = result
                startIntentSenderForResult(intentSender, DELETE_REQUEST_CODE, null, 0, 0, 0)
            } catch (error: Exception) {
                pendingDelete = null
                result.error("delete_failed", error.message, null)
            }
        } else {
            try {
                var deleted = 0
                for (uri in parsed) {
                    deleted += contentResolver.delete(uri, null, null)
                }
                result.success(deleted > 0)
            } catch (error: Exception) {
                result.error("delete_failed", error.message, null)
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == DELETE_REQUEST_CODE) {
            pendingDelete?.success(resultCode == Activity.RESULT_OK)
            pendingDelete = null
        }
    }

    override fun onDestroy() {
        releaseEffects()
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "com.itsnopro.pulse/native"
        private const val DELETE_REQUEST_CODE = 4317
    }
}

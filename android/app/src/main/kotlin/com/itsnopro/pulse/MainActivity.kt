package com.itsnopro.pulse

import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.util.Size
import com.ryanheise.audioservice.AudioServiceActivity
import java.io.ByteArrayOutputStream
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
    private var effectSessionId: Int = 0
    private var pendingDelete: MethodChannel.Result? = null

    private var channel: MethodChannel? = null
    private var launchUri: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Opened from "Open with" in another app?
        launchUri = intent?.dataString
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = intent.dataString
        if (uri != null) {
            if (channel == null) launchUri = uri else channel?.invokeMethod("openUri", uri)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getLaunchUri" -> {
                        result.success(launchUri)
                        launchUri = null
                    }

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

                    "querySongs" -> {
                        try {
                            result.success(querySongs())
                        } catch (error: Exception) {
                            result.error("scan_failed", error.message, null)
                        }
                    }

                    "queryArtwork" -> {
                        val songId = (call.argument<Number>("songId") ?: 0).toLong()
                        val size = call.argument<Int>("size") ?: 400
                        result.success(queryArtwork(songId, size))
                    }

                    "deleteSongs" -> {
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        deleteSongs(uris, result)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /** All music files MediaStore knows about, newest first. */
    private fun querySongs(): List<Map<String, Any?>> {
        val songs = ArrayList<Map<String, Any?>>()
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DISPLAY_NAME
        )
        val selection =
            "${MediaStore.Audio.Media.IS_MUSIC} != 0 AND ${MediaStore.Audio.Media.DURATION} > 0"
        val sortOrder = "${MediaStore.Audio.Media.DATE_ADDED} DESC"

        contentResolver.query(collection, projection, selection, null, sortOrder)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val dateCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val item = HashMap<String, Any?>()
                item["id"] = id.toInt()
                item["title"] = cursor.getString(titleCol) ?: ""
                item["artist"] = cursor.getString(artistCol) ?: ""
                item["album"] = cursor.getString(albumCol) ?: ""
                item["albumId"] = cursor.getLong(albumIdCol).toInt()
                item["durationMs"] = cursor.getLong(durationCol).toInt()
                item["path"] = cursor.getString(dataCol) ?: ""
                item["uri"] = ContentUris.withAppendedId(collection, id).toString()
                item["dateAdded"] = cursor.getLong(dateCol).toInt()
                item["size"] = cursor.getLong(sizeCol).toInt()
                item["displayName"] = cursor.getString(nameCol) ?: ""
                songs.add(item)
            }
        }
        return songs
    }

    /**
     * Album artwork for one song, as JPEG bytes.
     * Tries the picture embedded in the file first, then the album art
     * MediaStore keeps, then Android's own thumbnail loader.
     */
    private fun queryArtwork(songId: Long, size: Int): ByteArray? {
        val uri = ContentUris.withAppendedId(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            songId
        )

        var path: String? = null
        var albumId: Long = -1
        try {
            contentResolver.query(
                uri,
                arrayOf(
                    MediaStore.Audio.Media.DATA,
                    MediaStore.Audio.Media.ALBUM_ID
                ),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    path = cursor.getString(0)
                    albumId = cursor.getLong(1)
                }
            }
        } catch (_: Exception) {
        }

        // 1. Picture embedded in the file (ID3 APIC, MP4 cover, FLAC picture).
        if (!path.isNullOrEmpty()) {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(path)
                val art = retriever.embeddedPicture
                if (art != null && art.isNotEmpty()) return art
            } catch (_: Exception) {
            } finally {
                try {
                    retriever.release()
                } catch (_: Exception) {
                }
            }
        }

        // 2. The album art MediaStore caches for this album.
        if (albumId > 0) {
            try {
                val albumUri = ContentUris.withAppendedId(
                    Uri.parse("content://media/external/audio/albumart"),
                    albumId
                )
                contentResolver.openInputStream(albumUri)?.use { input ->
                    val bytes = input.readBytes()
                    if (bytes.isNotEmpty()) return bytes
                }
            } catch (_: Exception) {
            }
        }

        // 2b. A cover image sitting in the same folder as the song.
        if (!path.isNullOrEmpty()) {
            try {
                val dir = java.io.File(path).parentFile
                if (dir != null) {
                    val names = arrayOf(
                        "cover.jpg", "cover.jpeg", "cover.png",
                        "folder.jpg", "folder.jpeg",
                        "albumart.jpg", "albumartsmall.jpg"
                    )
                    for (name in names) {
                        val file = java.io.File(dir, name)
                        if (file.exists() && file.length() > 0) {
                            return file.readBytes()
                        }
                    }
                }
            } catch (_: Exception) {
            }
        }

        // 3. Android's thumbnail loader.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val bitmap = contentResolver.loadThumbnail(uri, Size(size, size), null)
                val out = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
                bitmap.recycle()
                val bytes = out.toByteArray()
                if (bytes.isNotEmpty()) return bytes
            } catch (_: Exception) {
            }
        }

        return null
    }

    private fun applyEffects(sessionId: Int, bass: Int, virt: Int) {
        if (sessionId == 0) return

        if (effectSessionId != sessionId) {
            releaseEffects()
            bassBoost = BassBoost(0, sessionId)
            virtualizer = Virtualizer(0, sessionId)
            effectSessionId = sessionId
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
        effectSessionId = 0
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

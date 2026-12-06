package com.nexorasync

import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "nexorasync/audio_library"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listAudioFiles" -> listAudioFiles(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun listAudioFiles(result: MethodChannel.Result) {
        Thread {
            try {
                val files = queryAudioFiles()
                runOnUiThread { result.success(files) }
            } catch (error: Exception) {
                runOnUiThread {
                    result.error(
                        "audio_scan_failed",
                        error.message ?: "No se pudo consultar MediaStore",
                        null,
                    )
                }
            }
        }.start()
    }

    private fun queryAudioFiles(): List<Map<String, Any?>> {
        val files = mutableListOf<Map<String, Any?>>()
        val seenPaths = HashSet<String>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val volumes = MediaStore.getExternalVolumeNames(this)
            if (volumes.isEmpty()) {
                queryCollection(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                    files,
                    seenPaths,
                )
            } else {
                for (volume in volumes) {
                    queryCollection(
                        MediaStore.Audio.Media.getContentUri(volume),
                        files,
                        seenPaths,
                    )
                }
            }
        } else {
            queryCollection(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                files,
                seenPaths,
            )
        }

        return files
    }

    private fun queryCollection(
        collection: Uri,
        output: MutableList<Map<String, Any?>>,
        seenPaths: MutableSet<String>,
    ) {
        val projection = arrayOf(
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DISPLAY_NAME,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
        )
        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        val sortOrder = "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"

        contentResolver.query(
            collection,
            projection,
            selection,
            null,
            sortOrder,
        )?.use { cursor ->
            val pathIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val nameIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
            val titleIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val durationIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val sizeIndex = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)

            while (cursor.moveToNext()) {
                val path = cursor.getString(pathIndex)
                if (path.isNullOrEmpty() || !seenPaths.add(path)) continue

                val fileName = cursor.getString(nameIndex)
                    ?.takeIf { it.isNotBlank() }
                    ?: path.substringAfterLast('/')

                output.add(
                    mapOf<String, Any?>(
                        "path" to path,
                        "fileName" to fileName,
                        "title" to cursor.getString(titleIndex),
                        "artist" to cursor.getString(artistIndex),
                        "album" to cursor.getString(albumIndex),
                        "durationMs" to cursor.getLong(durationIndex),
                        "sizeBytes" to cursor.getLong(sizeIndex),
                    )
                )
            }
        }
    }
}

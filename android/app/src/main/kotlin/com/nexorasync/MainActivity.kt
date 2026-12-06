package com.nexorasync

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.storage.StorageManager
import android.os.storage.StorageVolume
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val audioChannelName = "nexorasync/audio_library"
    private val folderChannelName = "nexorasync/library_folder"
    private var pendingFolderResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listAudioFiles" -> listAudioFiles(
                        call.arguments as? Map<*, *>,
                        result,
                    )
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, folderChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFolder" -> pickFolder(result)
                    else -> result.notImplemented()
                }
            }
    }

    // ---------------------------------------------------------------------
    // Escaneo acotado a una carpeta
    // ---------------------------------------------------------------------

    private fun listAudioFiles(arguments: Map<*, *>?, result: MethodChannel.Result) {
        val volume = (arguments?.get("volume") as? String)?.trim().orEmpty()
        val relativePath = normalizeRelativePath(
            arguments?.get("relativePath") as? String,
        )
        val absolutePath = (arguments?.get("absolutePath") as? String)
            ?.trim()
            ?.trimEnd('/')
            .orEmpty()

        if (relativePath.isEmpty()) {
            result.error(
                "folder_missing",
                "Elegí una carpeta específica para la biblioteca.",
                null,
            )
            return
        }

        Thread {
            try {
                val files = queryAudioFiles(volume, relativePath, absolutePath)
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

    private fun queryAudioFiles(
        volume: String,
        relativePath: String,
        absolutePath: String,
    ): List<Map<String, Any?>> {
        val files = mutableListOf<Map<String, Any?>>()
        val seenPaths = HashSet<String>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val pattern = "${escapeLike(relativePath)}%"
            val selectionArgs = mutableListOf<String>(pattern)
            var selection =
                "${MediaStore.Audio.Media.RELATIVE_PATH} LIKE ? ESCAPE '\\'"

            if (volume.isNotEmpty()) {
                selection +=
                    " AND ${MediaStore.MediaColumns.VOLUME_NAME} = ? COLLATE NOCASE"
                selectionArgs.add(volume)
            }

            queryCollection(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                selection,
                selectionArgs.toTypedArray(),
                files,
                seenPaths,
            )
        } else {
            // En Android 8–9 no existe RELATIVE_PATH; se filtra por ruta.
            if (absolutePath.isEmpty()) {
                return emptyList()
            }
            val selection = "${MediaStore.Audio.Media.DATA} LIKE ? ESCAPE '\\'"
            queryCollection(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                selection,
                arrayOf("${escapeLike(absolutePath)}/%"),
                files,
                seenPaths,
            )
        }

        return files
    }

    private fun queryCollection(
        collection: Uri,
        selection: String,
        selectionArgs: Array<String>,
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
        val sortOrder = "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"

        contentResolver.query(
            collection,
            projection,
            selection,
            selectionArgs,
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
                    ),
                )
            }
        }
    }

    private fun escapeLike(value: String): String {
        return value
            .replace("\\", "\\\\")
            .replace("%", "\\%")
            .replace("_", "\\_")
    }

    // ---------------------------------------------------------------------
    // Selector de carpeta (SAF) con permiso persistente
    // ---------------------------------------------------------------------

    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingFolderResult != null) {
            result.error(
                "picker_busy",
                "Ya hay un selector de carpetas abierto.",
                null,
            )
            return
        }
        pendingFolderResult = result

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PREFIX_URI_PERMISSION)
        }

        try {
            startActivityForResult(intent, REQUEST_PICK_FOLDER)
        } catch (error: Exception) {
            pendingFolderResult = null
            result.error(
                "picker_failed",
                error.message ?: "No se pudo abrir el selector de carpetas.",
                null,
            )
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PICK_FOLDER) return

        val result = pendingFolderResult ?: return
        pendingFolderResult = null

        if (resultCode != Activity.RESULT_OK) {
            result.success(null)
            return
        }

        val uri = data?.data
        if (uri == null) {
            result.error(
                "picker_failed",
                "No se recibió ninguna carpeta.",
                null,
            )
            return
        }

        try {
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        } catch (_: SecurityException) {
            // Algunos proveedores no admiten permisos persistentes; el
            // escaneo por MediaStore sigue funcionando igual.
        }

        try {
            result.success(describeTree(uri))
        } catch (error: FolderPickException) {
            result.error(error.code, error.message, null)
        } catch (error: Exception) {
            result.error(
                "picker_failed",
                error.message ?: "No se pudo leer la carpeta elegida.",
                null,
            )
        }
    }

    private fun describeTree(uri: Uri): Map<String, Any?> {
        if (uri.authority != EXTERNAL_STORAGE_PROVIDER) {
            throw FolderPickException(
                "unsupported_provider",
                "Elegí una carpeta desde Almacenamiento interno o desde la " +
                    "tarjeta SD.",
            )
        }

        val documentId = DocumentsContract.getTreeDocumentId(uri)
        val separator = documentId.indexOf(':')
        if (separator <= 0) {
            throw FolderPickException(
                "picker_failed",
                "La carpeta elegida no es válida.",
            )
        }

        val rawVolume = documentId.substring(0, separator)
        val relativePath = normalizeRelativePath(
            decode(documentId.substring(separator + 1)),
        )
        if (relativePath.isEmpty()) {
            throw FolderPickException(
                "root_not_allowed",
                "Elegí una carpeta dentro del almacenamiento, no la raíz.",
            )
        }

        val volume = if (rawVolume.equals("primary", ignoreCase = true)) {
            MediaStore.VOLUME_EXTERNAL_PRIMARY
        } else {
            rawVolume
        }
        val displayName = Uri.decode(relativePath.trimEnd('/').substringAfterLast('/'))
            .takeIf { it.isNotBlank() }
            ?: "Carpeta"

        return mapOf<String, Any?>(
            "volume" to volume,
            "relativePath" to relativePath,
            "treeUri" to uri.toString(),
            "displayName" to displayName,
            "path" to (absolutePathFor(volume, rawVolume, relativePath) ?: ""),
        )
    }

    private fun absolutePathFor(
        volume: String,
        rawVolume: String,
        relativePath: String,
    ): String? {
        val root = if (volume == MediaStore.VOLUME_EXTERNAL_PRIMARY) {
            Environment.getExternalStorageDirectory().absolutePath
        } else {
            volumeRootPath(rawVolume)
        }
        if (root.isNullOrBlank()) return null
        return "$root/$relativePath".trimEnd('/')
    }

    private fun volumeRootPath(volumeId: String): String? {
        val manager = getSystemService(Context.STORAGE_SERVICE) as? StorageManager
            ?: return null
        val volume = manager.storageVolumes.firstOrNull {
            it.uuid?.equals(volumeId, ignoreCase = true) == true
        } ?: return null

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            return volume.directory?.absolutePath
        }

        return try {
            StorageVolume::class.java.getMethod("getPath").invoke(volume) as? String
        } catch (_: Exception) {
            null
        }
    }

    private fun normalizeRelativePath(value: String?): String {
        val trimmed = value?.trim()?.trim('/') ?: return ""
        return if (trimmed.isEmpty()) "" else "$trimmed/"
    }

    private fun decode(value: String): String {
        return try {
            Uri.decode(value)
        } catch (_: Exception) {
            value
        }
    }

    override fun onDestroy() {
        pendingFolderResult = null
        super.onDestroy()
    }

    private class FolderPickException(
        val code: String,
        override val message: String,
    ) : Exception(message)

    private companion object {
        const val REQUEST_PICK_FOLDER = 20051
        const val EXTERNAL_STORAGE_PROVIDER =
            "com.android.externalstorage.documents"
    }
}

package com.example.mytimo

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val PDF_CHANNEL = "com.example.mytimo/pdf"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PDF_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "savePdfToDownloads" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val rawName = call.argument<String>("fileName") ?: "laporan_mytimo.pdf"
                        val fileName = rawName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
                        if (bytes == null) {
                            result.error("INVALID_ARGS", "PDF bytes kosong", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val response = savePdfToDevice(bytes, fileName)
                            result.success(response)
                        } catch (e: Exception) {
                            result.error("PDF_SAVE_ERROR", e.message, null)
                        }
                    }
                    "openPdf" -> {
                        val contentUri = call.argument<String>("contentUri")
                        val cachePath = call.argument<String>("cachePath")
                        result.success(openPdfIntent(contentUri, cachePath))
                    }
                    "sharePdf" -> {
                        val contentUri = call.argument<String>("contentUri")
                        val cachePath = call.argument<String>("cachePath")
                        val fileName = call.argument<String>("fileName") ?: "laporan_mytimo.pdf"
                        result.success(sharePdfIntent(contentUri, cachePath, fileName))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun savePdfToDevice(bytes: ByteArray, fileName: String): Map<String, String> {
        val pdfCacheDir = File(cacheDir, "pdfs")
        if (!pdfCacheDir.exists()) {
            pdfCacheDir.mkdirs()
        }
        val cacheFile = File(pdfCacheDir, fileName)
        FileOutputStream(cacheFile).use { it.write(bytes) }

        var contentUriString = ""
        var displayLocation = "Download/$fileName"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/pdf")
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val insertedUri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            if (insertedUri != null) {
                resolver.openOutputStream(insertedUri)?.use { out ->
                    out.write(bytes)
                }
                values.clear()
                values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(insertedUri, values, null, null)
                contentUriString = insertedUri.toString()
            }
        } else {
            val downloadsDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS
            )
            if (!downloadsDir.exists()) {
                downloadsDir.mkdirs()
            }
            val targetFile = try {
                val f = File(downloadsDir, fileName)
                FileOutputStream(f).use { it.write(bytes) }
                f
            } catch (_: Exception) {
                val appDir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
                val f = File(appDir, fileName)
                FileOutputStream(f).use { it.write(bytes) }
                displayLocation = f.absolutePath
                f
            }
            contentUriString = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                targetFile
            ).toString()
        }

        if (contentUriString.isEmpty()) {
            contentUriString = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                cacheFile
            ).toString()
        }

        return mapOf(
            "fileName" to fileName,
            "contentUri" to contentUriString,
            "cachePath" to cacheFile.absolutePath,
            "displayLocation" to displayLocation
        )
    }

    private fun resolvePdfUri(contentUri: String?, cachePath: String?): Uri? {
        if (!cachePath.isNullOrBlank()) {
            val file = File(cachePath)
            if (file.exists()) {
                return FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            }
        }
        if (!contentUri.isNullOrBlank()) {
            return Uri.parse(contentUri)
        }
        return null
    }

    private fun openPdfIntent(contentUri: String?, cachePath: String?): Boolean {
        val uri = if (!contentUri.isNullOrBlank()) {
            Uri.parse(contentUri)
        } else {
            resolvePdfUri(contentUri, cachePath)
        } ?: return false

        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/pdf")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            val fallbackUri = resolvePdfUri(null, cachePath) ?: return false
            val chooser = Intent.createChooser(
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(fallbackUri, "application/pdf")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                },
                "Buka Laporan PDF"
            )
            try {
                startActivity(chooser)
                true
            } catch (_: Exception) {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun sharePdfIntent(contentUri: String?, cachePath: String?, fileName: String): Boolean {
        val uri = resolvePdfUri(contentUri, cachePath) ?: return false
        val shareIntent = Intent(Intent.ACTION_SEND).apply {
            type = "application/pdf"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, fileName)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        return try {
            startActivity(Intent.createChooser(shareIntent, "Bagikan Laporan PDF"))
            true
        } catch (_: Exception) {
            false
        }
    }
}

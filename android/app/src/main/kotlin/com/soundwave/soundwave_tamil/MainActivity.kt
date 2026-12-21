package com.soundwave.soundwave_tamil

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

// AudioServiceActivity is required by just_audio_background for lock-screen
// and notification playback controls.
//
// The "isaialai/downloads" channel saves the admin Download Gallery's MP3s in
// the phone's Download/IsaiAlai folder, opens them in a music player and
// deletes them.
class MainActivity : AudioServiceActivity() {
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler(::onCall)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "tempDir" -> result.success(cacheDir.absolutePath)
                "ensurePermission" -> ensurePermission(result)
                "save" -> save(call.argument<String>("path")!!, call.argument<String>("name")!!, result)
                "open" -> result.success(open(Uri.parse(call.argument<String>("uri")!!)))
                "delete" -> result.success(delete(Uri.parse(call.argument<String>("uri")!!)))
                "exists" -> result.success(exists(Uri.parse(call.argument<String>("uri")!!)))
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("downloads", e.message ?: e.toString(), null)
        }
    }

    /** Android 9 and older need the storage permission to write to Download/. */
    private fun ensurePermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q ||
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        permissionResult?.success(false)
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), PERMISSION_REQUEST)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != PERMISSION_REQUEST) return
        permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
    }

    /** Copies the finished temp file into Download/IsaiAlai and deletes the temp
     *  file. Replies { uri, name }; the name may get " (1)" if it was taken. */
    private fun save(path: String, name: String, result: MethodChannel.Result) {
        Thread {
            try {
                val temp = File(path)
                val saved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) saveToMediaStore(temp, name) else saveLegacy(temp, name)
                temp.delete()
                if (saved.first == null) {
                    runOnUiThread { result.success(null) }
                    return@Thread
                }
                runOnUiThread { result.success(mapOf("uri" to saved.first.toString(), "name" to saved.second)) }
            } catch (e: Exception) {
                runOnUiThread { result.error("downloads", e.message ?: e.toString(), null) }
            }
        }.start()
    }

    private fun saveToMediaStore(temp: File, name: String): Pair<Uri?, String> {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            put(MediaStore.MediaColumns.MIME_TYPE, "audio/mpeg")
            put(MediaStore.MediaColumns.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/$FOLDER")
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IllegalStateException("Could not create the file in Download/$FOLDER")
        try {
            contentResolver.openOutputStream(uri)!!.use { out -> temp.inputStream().use { it.copyTo(out) } }
            contentResolver.update(uri, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            contentResolver.delete(uri, null, null)
            throw e
        }
        return uri to (displayName(uri) ?: name)
    }

    @Suppress("DEPRECATION")
    private fun saveLegacy(temp: File, name: String): Pair<Uri?, String> {
        val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), FOLDER)
        if (!dir.isDirectory && !dir.mkdirs()) throw IllegalStateException("Could not create Download/$FOLDER")
        var target = File(dir, name)
        var n = 1
        while (target.exists()) target = File(dir, "${name.substringBeforeLast('.')} (${n++}).mp3")
        temp.copyTo(target)
        // The media scanner adds the file to the phone's music library and
        // gives a content:// address other apps may open.
        val lock = Object()
        var scanned: Uri? = null
        synchronized(lock) {
            MediaScannerConnection.scanFile(this, arrayOf(target.absolutePath), arrayOf("audio/mpeg")) { _, uri ->
                synchronized(lock) { scanned = uri; lock.notifyAll() }
            }
            lock.wait(5000)
        }
        return (scanned ?: Uri.fromFile(target)) to target.name
    }

    private fun displayName(uri: Uri): String? =
        contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        }

    private fun exists(uri: Uri): Boolean = try {
        contentResolver.query(uri, arrayOf(MediaStore.MediaColumns._ID), null, null, null)?.use { it.count > 0 } ?: false
    } catch (e: Exception) {
        false
    }

    /** Plays the file in whichever music player the phone uses. */
    private fun open(uri: Uri): Boolean = try {
        startActivity(
            Intent(Intent.ACTION_VIEW).setDataAndType(uri, "audio/mpeg")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    /** False when Android doesn't let the app delete it (for example a file
     *  saved before the app was reinstalled). */
    private fun delete(uri: Uri): Boolean = try {
        contentResolver.delete(uri, null, null) > 0
    } catch (e: SecurityException) {
        false
    }

    companion object {
        private const val CHANNEL = "isaialai/downloads"
        private const val FOLDER = "IsaiAlai"
        private const val PERMISSION_REQUEST = 4207
    }
}

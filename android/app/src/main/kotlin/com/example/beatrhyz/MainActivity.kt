package com.example.beatrhyz

import android.content.ContentValues
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    private val DEEPLINK_CHANNEL = "com.example.beatrhyz/deeplink"
    private val RINGTONE_CHANNEL = "com.example.beatrhyz/ringtone"
    private var pendingLink: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── Deep link channel ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEEPLINK_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> { result.success(pendingLink); pendingLink = null }
                    "onLink"         -> result.success(null)
                    else             -> result.notImplemented()
                }
            }

        // ── Ringtone channel ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RINGTONE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    "canWriteSettings" -> {
                        val can = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                            Settings.System.canWrite(this) else true
                        result.success(can)
                    }

                    "openWriteSettingsPage" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            startActivity(Intent(
                                Settings.ACTION_MANAGE_WRITE_SETTINGS,
                                Uri.parse("package:$packageName")
                            ))
                        }
                        result.success(null)
                    }

                    "setRingtone" -> {
                        val filePath = call.argument<String>("filePath") ?: ""
                        val title    = call.argument<String>("title")    ?: "Beatrhyz Ringtone"
                        try {
                            result.success(setAsRingtone(filePath, title))
                        } catch (e: Exception) {
                            result.error("RINGTONE_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun setAsRingtone(filePath: String, title: String): Boolean {
        val file = File(filePath)
        if (!file.exists()) return false

        val safe = title.replace(Regex("[^\\w ]"), "").trim()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // ── Android 10+ : use MediaStore without DATA column ──
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME,   "$safe.mp3")
                put(MediaStore.MediaColumns.TITLE,          title)
                put(MediaStore.MediaColumns.MIME_TYPE,      "audio/mpeg")
                put(MediaStore.MediaColumns.RELATIVE_PATH,  "Ringtones/")
                put(MediaStore.Audio.Media.IS_RINGTONE,     1)
                put(MediaStore.Audio.Media.IS_NOTIFICATION, 0)
                put(MediaStore.Audio.Media.IS_ALARM,        0)
                put(MediaStore.Audio.Media.IS_MUSIC,        0)
            }

            // Remove old entry with same display name
            contentResolver.delete(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                "${MediaStore.MediaColumns.DISPLAY_NAME}=?",
                arrayOf("$safe.mp3")
            )

            val uri = contentResolver.insert(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values
            ) ?: return false

            // Write bytes
            contentResolver.openOutputStream(uri)?.use { out ->
                file.inputStream().use { it.copyTo(out) }
            }

            RingtoneManager.setActualDefaultRingtoneUri(
                this, RingtoneManager.TYPE_RINGTONE, uri)
            return true

        } else {
            // ── Android 9 and below ──
            val ringtoneDir = File("/storage/emulated/0/Ringtones").also { it.mkdirs() }
            val dest = File(ringtoneDir, "$safe.mp3")
            file.copyTo(dest, overwrite = true)

            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DATA,           dest.absolutePath)
                put(MediaStore.MediaColumns.TITLE,          title)
                put(MediaStore.MediaColumns.MIME_TYPE,      "audio/mp3")
                put(MediaStore.MediaColumns.SIZE,           dest.length())
                put(MediaStore.Audio.Media.IS_RINGTONE,     true)
                put(MediaStore.Audio.Media.IS_NOTIFICATION, false)
                put(MediaStore.Audio.Media.IS_ALARM,        false)
                put(MediaStore.Audio.Media.IS_MUSIC,        false)
            }

            contentResolver.delete(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                "${MediaStore.MediaColumns.DATA}=?",
                arrayOf(dest.absolutePath)
            )

            val uri = contentResolver.insert(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values
            ) ?: return false

            RingtoneManager.setActualDefaultRingtoneUri(
                this, RingtoneManager.TYPE_RINGTONE, uri)
            return true
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
        flutterEngine?.dartExecutor?.binaryMessenger?.let {
            MethodChannel(it, DEEPLINK_CHANNEL).invokeMethod("onLink", intent.data?.toString())
        }
    }

    private fun handleIntent(intent: Intent?) {
        val data = intent?.data
        if (data != null && data.scheme == "beatrhyz") pendingLink = data.toString()
    }
}
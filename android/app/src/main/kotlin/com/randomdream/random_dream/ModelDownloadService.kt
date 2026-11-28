package com.randomdream.random_dream

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Downloads a model package in a foreground service so it survives the user
 * leaving the app or the Flutter isolate being suspended. Progress is written
 * to SharedPreferences; the Dart side polls it through the platform channel.
 *
 * Files are written to `<destDir>/<path>.part` and resumed with a Range
 * request, matching the in-app Dart downloader's layout so a download can be
 * continued by either path.
 */
class ModelDownloadService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val NOTIFICATION_ID = 2001
        private const val CHANNEL_ID = "model_download"
        const val STATUS_KEY = "model_download_status_v1"
        const val PREFS_NAME = "randomdream_prefs"
        const val ACTION_CANCEL = "cancel_download"
        private val cancelled = AtomicBoolean(false)
    }

    override fun onCreate() {
        super.onCreate()
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_CANCEL) {
            cancelled.set(true)
            publish(
                JSONObject().apply {
                    put("state", "cancelled")
                    put("modelId", intent.getStringExtra("modelId") ?: "")
                },
            )
            stopForeground(true)
            stopSelf()
            return START_NOT_STICKY
        }

        val modelId = intent?.getStringExtra("modelId") ?: return START_NOT_STICKY
        val modelName = intent.getStringExtra("modelName") ?: modelId
        val filesJson = intent.getStringExtra("files") ?: return START_NOT_STICKY
        val baseUrl = intent.getStringExtra("baseUrl") ?: return START_NOT_STICKY
        val destDir = intent.getStringExtra("destDir") ?: return START_NOT_STICKY

        cancelled.set(false)
        startForeground(NOTIFICATION_ID, buildNotification(modelName, 0f, "准备中"))

        Thread {
            try {
                runDownload(modelId, modelName, filesJson, baseUrl, destDir)
            } catch (e: Exception) {
                publish(
                    JSONObject().apply {
                        put("state", "error")
                        put("modelId", modelId)
                        put("error", e.message ?: e.toString())
                    },
                )
            } finally {
                stopForeground(true)
                stopSelf(startId)
            }
        }.start()
        return START_NOT_STICKY
    }

    private fun runDownload(
        modelId: String,
        modelName: String,
        filesJson: String,
        baseUrl: String,
        destDir: String,
    ) {
        val files = JSONArray(filesJson)
        var completed = 0L
        var total = 0L
        for (i in 0 until files.length()) total += files.getJSONObject(i).optLong("size", 0)

        for (i in 0 until files.length()) {
            if (cancelled.get()) throw InterruptedException("cancelled")
            val entry = files.getJSONObject(i)
            val path = entry.getString("path")
            val size = entry.optLong("size", 0)
            val target = File(File(destDir, modelId), path)
            target.parentFile?.mkdirs()

            if (target.exists() && (size <= 0 || target.length() == size)) {
                completed += size
                continue
            }

            val part = File(target.absolutePath + ".part")
            var start = if (part.exists()) part.length() else 0L
            if (size > 0 && start >= size) {
                part.renameTo(target)
                completed += size
                continue
            }

            val url = URL(baseUrl + encodePath(path))
            val conn = url.openConnection() as HttpURLConnection
            conn.connectTimeout = 15000
            conn.readTimeout = 30000
            conn.instanceFollowRedirects = true
            if (start > 0) conn.setRequestProperty("Range", "bytes=$start-")
            try {
                val code = conn.responseCode
                if (code == 200 && start > 0) {
                    part.delete()
                    start = 0
                } else if (code != 200 && code != 206) {
                    throw IllegalStateException("HTTP $code: $path")
                }

                val totalBytes = if (size > 0) size else {
                    val len = conn.contentLengthLong
                    if (len > 0) start + len else 0
                }
                FileOutputStream(part, true).use { out ->
                    conn.inputStream.use { input ->
                        val buffer = ByteArray(64 * 1024)
                        var downloaded = start
                        var lastPublish = 0L
                        while (true) {
                            if (cancelled.get()) throw InterruptedException("cancelled")
                            val read = input.read(buffer)
                            if (read < 0) break
                            out.write(buffer, 0, read)
                            downloaded += read
                            val now = System.currentTimeMillis()
                            if (now - lastPublish > 250) {
                                lastPublish = now
                                val all = completed + (downloaded - start)
                                val allTotal = if (total > 0) total else 0
                                publish(
                                    JSONObject().apply {
                                        put("state", "running")
                                        put("modelId", modelId)
                                        put("fileName", path.substringAfterLast('/'))
                                        put("fileIndex", i + 1)
                                        put("fileCount", files.length())
                                        put("downloadedBytes", all)
                                        put("totalBytes", allTotal)
                                    },
                                )
                                if (allTotal > 0) {
                                    notificationManager.notify(
                                        NOTIFICATION_ID,
                                        buildNotification(modelName, all.toFloat() / allTotal, path.substringAfterLast('/')),
                                    )
                                }
                            }
                        }
                    }
                }
                val actual = part.length()
                if (size > 0 && actual != size) {
                    throw IllegalStateException("size mismatch $path: expected $size got $actual")
                }
                part.renameTo(target)
                completed += actual
            } finally {
                conn.disconnect()
            }
        }

        publish(
            JSONObject().apply {
                put("state", "done")
                put("modelId", modelId)
                put("downloadedBytes", completed)
                put("totalBytes", total)
            },
        )
        notificationManager.notify(NOTIFICATION_ID, buildNotification(modelName, 1f, "完成"))
    }

    private fun encodePath(path: String) =
        path.split('/').joinToString("/") { java.net.URLEncoder.encode(it, "UTF-8") }

    private fun publish(status: JSONObject) {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(STATUS_KEY, status.toString())
            .apply()
    }

    private val notificationManager: NotificationManager
        get() = getSystemService(NotificationManager::class.java)

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "模型下载",
            NotificationManager.IMPORTANCE_LOW,
        ).apply { description = "后台下载模型包" }
        notificationManager.createNotificationChannel(channel)
    }

    private fun buildNotification(name: String, progress: Float, label: String): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle("下载模型 · $name")
            .setContentText(label)
            .setProgress(100, (progress * 100).toInt(), progress <= 0f)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }
}

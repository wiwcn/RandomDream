package com.randomdream.random_dream

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.WallpaperManager
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.io.File
import java.util.Calendar
import java.util.Random

/**
 * Runs a single background generation + wallpaper swap without waking the
 * Flutter isolate. Native-only by design: this keeps night-time inference
 * cheap and avoids holding a Dart engine in the background.
 */
class BackgroundGenerationService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Thread {
            try {
                runGeneration()
            } finally {
                stopForeground(true)
                stopSelf(startId)
            }
        }.start()
        return START_NOT_STICKY
    }

    private fun runGeneration() {
        if (!InferenceBridge.isAvailable()) return

        val prefs = getSharedPreferences("randomdream_prefs", Context.MODE_PRIVATE)
        val settings = JSONObject(prefs.getString("app_settings_v1", "{}") ?: "{}")
        val prompt = settings.optString(
            "promptTemplate",
            "a dreamlike landscape, cinematic light, highly detailed, wallpaper",
        )
        val backend = settings.optString("preferredBackend", "mnn_cpu")
        val contextAware = settings.optBoolean("contextAware", true)

        val season = when (Calendar.getInstance().get(Calendar.MONTH) + 1) {
            in 3..5 -> "spring"
            in 6..8 -> "summer"
            in 9..11 -> "autumn"
            else -> "winter"
        }
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        val timeOfDay = when (hour) {
            in 5..8 -> "early morning"
            in 9..11 -> "morning"
            in 12..16 -> "afternoon"
            in 17..19 -> "golden hour"
            else -> "night"
        }
        val composed = if (contextAware) "$prompt, $season, $timeOfDay" else prompt

        val dir = File(getExternalFilesDir(null), "wallpapers")
        if (!dir.exists()) dir.mkdirs()

        val request = mapOf<String, Any?>(
            "prompt" to composed,
            "negativePrompt" to settings.optString("negativePrompt", "text, watermark"),
            "seed" to Random().nextInt(Int.MAX_VALUE - 1),
            "width" to 512,
            "height" to 512,
            "steps" to 20,
            "backend" to backend,
            "outputDirectory" to dir.absolutePath,
        )

        val path = InferenceBridge.generate(request)
        val bitmap = BitmapFactory.decodeFile(path) ?: return
        val manager = WallpaperManager.getInstance(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            manager.setBitmap(
                bitmap,
                null,
                true,
                WallpaperManager.FLAG_SET_SYSTEM or WallpaperManager.FLAG_SET_LOCKSCREEN,
            )
        } else {
            @Suppress("DEPRECATION")
            manager.setBitmap(bitmap)
        }
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "壁纸生成",
            NotificationManager.IMPORTANCE_LOW,
        ).apply { description = "深夜充电时生成本地壁纸" }
        getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_menu_gallery)
            .setContentTitle("RandomDream")
            .setContentText("正在本地生成新壁纸")
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "randomdream_background"
        private const val NOTIFICATION_ID = 1001
    }
}

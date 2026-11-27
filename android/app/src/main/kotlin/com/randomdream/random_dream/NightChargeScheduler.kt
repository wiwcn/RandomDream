package com.randomdream.random_dream

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/** Mirrors the Dart-side scheduler policy into a daily RTC alarm. */
object NightChargeScheduler {
    private const val REQUEST_CODE = 1001

    fun schedule(context: Context, enabled: Boolean, startHour: Int, endHour: Int) {
        val prefs = context.getSharedPreferences("randomdream_prefs", Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean("night_job_enabled", enabled)
            .putInt("night_start_hour", startHour)
            .putInt("night_end_hour", endHour)
            .apply()

        val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pendingIntent = pendingIntent(context)
        alarm.cancel(pendingIntent)
        if (!enabled) return

        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, startHour)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarm.setInexactRepeating(
                AlarmManager.RTC_WAKEUP,
                calendar.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                pendingIntent,
            )
        } else {
            @Suppress("DEPRECATION")
            alarm.setRepeating(
                AlarmManager.RTC_WAKEUP,
                calendar.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                pendingIntent,
            )
        }
    }

    fun isWithinWindow(context: Context): Boolean {
        val prefs = context.getSharedPreferences("randomdream_prefs", Context.MODE_PRIVATE)
        val start = prefs.getInt("night_start_hour", 23)
        val end = prefs.getInt("night_end_hour", 6)
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return if (start > end) hour >= start || hour < end else hour in start until end
    }

    private fun pendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, NightGenerationReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, REQUEST_CODE, intent, flags)
    }
}

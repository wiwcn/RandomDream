package com.randomdream.random_dream

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build

/** Wakes up at night and decides whether conditions allow background generation. */
class NightGenerationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences("randomdream_prefs", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("night_job_enabled", false)) return

        val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        val battery = context.registerReceiver(null, filter)
        val plugged = battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val charging = plugged != 0

        val settings = org.json.JSONObject(
            prefs.getString("app_settings_v1", "{}") ?: "{}",
        )
        val chargingOnly = settings.optBoolean("onlyWhenCharging", false)
        val nightOnly = settings.optBoolean("onlyAtNight", true)

        if (chargingOnly && !charging) return
        if (nightOnly && !NightChargeScheduler.isWithinWindow(context)) return
        if (!charging && level >= 0 && scale > 0 && level * 100 / scale < 15) return

        val serviceIntent = Intent(context, BackgroundGenerationService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            @Suppress("DEPRECATION")
            context.startService(serviceIntent)
        }
    }
}

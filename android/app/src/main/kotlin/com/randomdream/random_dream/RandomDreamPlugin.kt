package com.randomdream.random_dream

import android.Manifest
import android.app.Activity
import android.app.WallpaperManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.location.LocationManager
import android.os.BatteryManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/** Native implementation of the Dart `RandomDreamPlatform` facade. */
class RandomDreamPlugin(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val context: Context = activity.applicationContext
    private val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        private const val CHANNEL = "com.randomdream.random_dream/core"
        private const val PREFS_NAME = "randomdream_prefs"

        fun register(engine: FlutterEngine, activity: Activity) {
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
                .setMethodCallHandler(RandomDreamPlugin(activity))
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getDeviceCapabilities" -> result.success(deviceCapabilities())
            "getDeviceInfo" -> result.success(deviceInfo())
            "getStorageDirectory" -> result.success(outputDirectory())
            "getCurrentLocation" -> result.success(currentLocation())
            "readSetting" -> {
                val key = call.argument<String>("key")
                result.success(if (key == null) null else prefs.getString(key, null))
            }
            "writeSetting" -> {
                val key = call.argument<String>("key")
                val value = call.argument<String>("value")
                if (key != null && value != null) {
                    prefs.edit().putString(key, value).apply()
                }
                result.success(null)
            }
            "startInference" -> startInference(call, result)
            "cancelInference" -> {
                InferenceBridge.cancel()
                result.success(null)
            }
            "setWallpaper" -> setWallpaper(call, result)
            "listModels" -> result.success(listModels())
            "importModel" -> importModel(call, result)
            "scheduleNightJob" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val start = call.argument<Int>("startHour") ?: 23
                val end = call.argument<Int>("endHour") ?: 6
                NightChargeScheduler.schedule(context, enabled, start, end)
                result.success(null)
            }
            "requestIgnoreBatteryOptimizations" -> {
                requestBatteryOptimizationExemption()
                result.success(null)
            }
            "shareFile" -> shareFile(call, result)
            "startModelDownload" -> startModelDownload(call, result)
            "queryModelDownload" -> {
                val raw = prefs.getString(ModelDownloadService.STATUS_KEY, null)
                if (raw == null) {
                    result.success(null)
                } else {
                    try {
                        result.success(jsonToMap(org.json.JSONObject(raw)))
                    } catch (_: Exception) {
                        result.success(null)
                    }
                }
            }
            "cancelModelDownload" -> {
                val intent = Intent(context, ModelDownloadService::class.java).apply {
                    action = ModelDownloadService.ACTION_CANCEL
                    putExtra("modelId", call.argument<String>("modelId") ?: "")
                }
                context.startService(intent)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun deviceCapabilities(): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val nativeOk = InferenceBridge.isAvailable
        val diagnostic = InferenceBridge.diagnostic

        // The MNN runtime is bundled in every release APK. Report the CPU
        // backend as available whenever the native libs loaded, so the app
        // actually attempts real inference instead of silently using the demo.
        // GPU is opt-in (OpenCL may be absent on some devices).
        if (nativeOk) {
            list.add(
                mapOf(
                    "backend" to "mnn_cpu",
                    "available" to true,
                    "reason" to "MNN SD 1.5 · ARM NEON 就绪",
                    "estimatedMemoryMb" to 1536,
                ),
            )
            list.add(
                mapOf(
                    "backend" to "mnn_gpu",
                    "available" to true,
                    "reason" to "MNN SD 1.5 · OpenCL / Vulkan",
                    "estimatedMemoryMb" to 2048,
                ),
            )
        } else {
            // Native libs failed to load. Still surface mnn_cpu as a capability
            // but mark it unavailable WITH the real error in reason, so the UI
            // shows the cause instead of silently switching to "demo mode".
            list.add(
                mapOf(
                    "backend" to "mnn_cpu",
                    "available" to false,
                    "reason" to "端侧推理库不可用：$diagnostic",
                    "estimatedMemoryMb" to 0,
                ),
            )
            // Always leave the demo selectable when native inference is broken,
            // otherwise the settings screen has zero clickable backends and the
            // user is stuck. Real inference is preferred the moment native loads.
            list.add(
                mapOf(
                    "backend" to "demo_renderer",
                    "available" to true,
                    "reason" to "端侧推理不可用，暂用演示渲染（见上方原因）",
                ),
            )
        }
        if (InferenceBridge.isQnnAvailable()) {
            list.add(
                mapOf(
                    "backend" to "qnn_npu",
                    "available" to true,
                    "reason" to "Hexagon NPU 就绪 · W8A16 静态量化",
                    "estimatedMemoryMb" to 1024,
                ),
            )
        }
        if (list.isEmpty()) {
            list.add(
                mapOf(
                    "backend" to "demo_renderer",
                    "available" to true,
                    "reason" to "未编译端侧推理库，使用确定性演示渲染",
                ),
            )
        }
        android.util.Log.w("RandomDream", "deviceCapabilities: nativeOk=$nativeOk $diagnostic")
        return list
    }

    private fun deviceInfo(): Map<String, Any?> {
        val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        val battery = context.registerReceiver(null, filter)
        val level = battery?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = battery?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val plugged = battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0
        val percent = if (level >= 0 && scale > 0) level * 100 / scale else -1
        return mapOf(
            "model" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "soc" to (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) Build.SOC_MODEL else Build.HARDWARE),
            "isCharging" to (plugged != 0),
            "batteryLevel" to percent,
            "androidVersion" to Build.VERSION.RELEASE,
        )
    }

    private fun outputDirectory(): String {
        val dir = File(context.getExternalFilesDir(null), "wallpapers")
        if (!dir.exists()) dir.mkdirs()
        return dir.absolutePath
    }

    private fun currentLocation(): List<Double>? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
            != PackageManager.PERMISSION_GRANTED
        ) {
            return null
        }
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
            ?: return null
        val location = manager.getLastKnownLocation(LocationManager.PASSIVE_PROVIDER)
            ?: return null
        return listOf(location.latitude, location.longitude)
    }

    private fun startInference(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val source = call.arguments as? Map<String, Any?> ?: emptyMap()
        // Give the native pipeline the on-device models root so it can locate
        // a downloaded SD 1.5 package without the UI knowing its layout.
        val modelsRoot = File(context.getExternalFilesDir(null), "models").absolutePath
        val request = source + mapOf("modelsRoot" to modelsRoot)
        executor.execute {
            try {
                val path = InferenceBridge.generate(request)
                mainHandler.post { result.success(path) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("INFERENCE_FAILED", e.message ?: "unknown error", null)
                }
            }
        }
    }

    private fun setWallpaper(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("filePath")
        val target = call.argument<Int>("target") ?: 1
        if (path == null) {
            result.error("NO_FILE", "filePath is required", null)
            return
        }
        executor.execute {
            try {
                val manager = WallpaperManager.getInstance(context)
                val options = BitmapFactory.Options().apply { inPreferredConfig = android.graphics.Bitmap.Config.ARGB_8888 }
                val bitmap = BitmapFactory.decodeFile(path, options)
                    ?: throw IllegalArgumentException("Cannot decode $path")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val flags = when (target) {
                        2 -> WallpaperManager.FLAG_LOCK
                        3 -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                        else -> WallpaperManager.FLAG_SYSTEM
                    }
                    manager.setBitmap(bitmap, null, true, flags)
                } else {
                    @Suppress("DEPRECATION")
                    manager.setBitmap(bitmap)
                }
                mainHandler.post { result.success(null) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("WALLPAPER_FAILED", e.message ?: "unknown error", null)
                }
            }
        }
    }

    private fun listModels(): List<Map<String, Any?>> {
        val dir = File(context.getExternalFilesDir(null), "models")
        if (!dir.exists()) return emptyList()
        return dir.listFiles { file ->
            file.extension in setOf("mnn", "dlc") && file.isFile
        }?.map { file ->
            mapOf<String, Any?>(
                "id" to file.name,
                "name" to file.nameWithoutExtension,
                "format" to file.extension,
                "backend" to if (file.extension == "dlc") "qnn_npu" else "mnn_cpu",
                "sizeMb" to (file.length() / (1024 * 1024)).toInt(),
                "path" to file.absolutePath,
                "installed" to true,
            )
        } ?: emptyList()
    }

    private fun importModel(call: MethodCall, result: MethodChannel.Result) {
        val source = call.argument<String>("sourcePath")
        if (source == null) {
            result.error("NO_FILE", "sourcePath is required", null)
            return
        }
        executor.execute {
            try {
                val dir = File(context.getExternalFilesDir(null), "models")
                if (!dir.exists()) dir.mkdirs()
                val sourceFile = File(source)
                val target = File(dir, sourceFile.name)
                sourceFile.copyTo(target, overwrite = true)
                mainHandler.post { result.success(target.absolutePath) }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("IMPORT_FAILED", e.message ?: "unknown error", null)
                }
            }
        }
    }

    private fun requestBatteryOptimizationExemption() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val pm = context.getSystemService(PowerManager::class.java)
            if (pm != null && !pm.isIgnoringBatteryOptimizations(context.packageName)) {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(android.net.Uri.parse("package:${context.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
            }
        }
    }

    /** Shares a private file via FileProvider so debug logs can be exported. */
    private fun shareFile(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path")
        val mime = call.argument<String>("mimeType") ?: "text/plain"
        if (path == null) {
            result.success(false)
            return
        }
        try {
            val file = File(path)
            if (!file.exists()) {
                result.success(false)
                return
            }
            val uri = androidx.core.content.FileProvider.getUriForFile(
                context, "${context.packageName}.fileprovider", file
            )
            val intent = Intent(Intent.ACTION_SEND)
                .setType(mime)
                .putExtra(Intent.EXTRA_STREAM, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            val chooser = Intent.createChooser(intent, "分享日志")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(chooser)
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    private fun startModelDownload(call: MethodCall, result: MethodChannel.Result) {
        val modelId = call.argument<String>("modelId")
        val files = call.argument<String>("files")
        val baseUrl = call.argument<String>("baseUrl")
        val destDir = call.argument<String>("destDir")
        if (modelId == null || files == null || baseUrl == null || destDir == null) {
            result.success(false)
            return
        }
        try {
            val intent = Intent(context, ModelDownloadService::class.java).apply {
                putExtra("modelId", modelId)
                putExtra("modelName", call.argument<String>("modelName") ?: modelId)
                putExtra("files", files)
                putExtra("baseUrl", baseUrl)
                putExtra("destDir", destDir)
            }
            // Foreground service must be started from the foreground on Android 12+.
            // Use the activity context (not applicationContext) for that guarantee.
            activity.startForegroundService(intent)
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    private fun jsonToMap(json: org.json.JSONObject): Map<String, Any?> {
        val map = HashMap<String, Any?>()
        val keys = json.keys()
        while (keys.hasNext()) {
            val key = keys.next()
            val value = json.get(key)
            map[key] = if (value is org.json.JSONObject) jsonToMap(value) else value
        }
        return map
    }
}

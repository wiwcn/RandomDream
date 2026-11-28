package com.randomdream.random_dream

import org.json.JSONObject

/**
 * JNI wrapper around the C++ inference adapter.
 *
 * The native libraries are bundled in every release APK (MNN 2.9.0 runtime +
 * the SD pipeline bridge). Loading is always attempted and, importantly, any
 * failure is RECORDED and surfaced to Dart through [diagnostic] instead of
 * being silently swallowed — a silent failure used to make the whole app fall
 * back to the demo renderer with no explanation on real devices.
 */
object InferenceBridge {
    private var loaded = false
    private var loadError: String? = null

    init {
        // Load in dependency order. Android resolves DT_NEEDED automatically,
        // but loading explicitly gives precise per-library error attribution.
        val libs = listOf("c++_shared", "MNN", "MNN_Express", "MNNOpenCV", "randomdream_inference")
        val errors = mutableListOf<String>()
        for (lib in libs) {
            try {
                System.loadLibrary(lib)
                if (lib == "randomdream_inference") loaded = true
            } catch (e: Throwable) {
                // UnsatisfiedLinkError on failure; keep the message for diagnostics.
                errors.add("$lib(${e.javaClass.simpleName}): ${e.message ?: "no message"}")
            }
        }
        if (!loaded) {
            loadError = errors.joinToString(" | ")
        }
    }

    /** Short, human-readable native status, safe to show in UI / logs. */
    val diagnostic: String
        get() = if (loaded) "native libs loaded" else "native load FAILED: $loadError"

    val isAvailable: Boolean
        get() = loaded && nativeIsAvailable()

    fun isQnnAvailable(): Boolean = loaded && nativeHasQnn()

    fun isMnnAvailable(): Boolean = loaded && nativeHasMnn()

    fun generate(request: Map<String, Any?>): String {
        if (!loaded) {
            throw IllegalStateException("端侧推理库加载失败：$loadError")
        }
        val json = JSONObject(request).toString()
        return nativeGenerate(json)
    }

    fun cancel() {
        if (loaded) nativeCancel()
    }

    @JvmStatic
    private external fun nativeIsAvailable(): Boolean

    @JvmStatic
    private external fun nativeHasQnn(): Boolean

    @JvmStatic
    private external fun nativeHasMnn(): Boolean

    @JvmStatic
    private external fun nativeGenerate(requestJson: String): String

    @JvmStatic
    private external fun nativeCancel()
}

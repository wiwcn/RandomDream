package com.randomdream.random_dream

import org.json.JSONObject

/**
 * JNI wrapper around the C++ inference adapter.
 *
 * The native library is intentionally optional: a plain `flutter build apk`
 * produces a fully usable app with the deterministic demo renderer. Building
 * with `-PenableNativeInference=true` (Android SDK NDK + CMake installed,
 * MNN headers/libs present) compiles `src/main/cpp` and unlocks MNN/QNN.
 */
object InferenceBridge {
    private var loaded = false

    init {
        try {
            System.loadLibrary("randomdream_inference")
            loaded = true
        } catch (e: UnsatisfiedLinkError) {
            loaded = false
        }
    }

    val isAvailable: Boolean
        get() = loaded && nativeIsAvailable()

    fun isQnnAvailable(): Boolean = loaded && nativeHasQnn()

    fun isMnnAvailable(): Boolean = loaded && nativeHasMnn()

    fun generate(request: Map<String, Any?>): String {
        if (!loaded) {
            throw IllegalStateException("Native inference library is not bundled in this build")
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

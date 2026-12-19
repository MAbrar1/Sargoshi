// @summary Android host activity for the Flutter shell and the real platform channel for device facts and persisted settings.
// SG:ENG-06 — supplies RAM, low-RAM flag, SoC strings, SDK level and thermal status; all reads happen on the platform thread.
// SG:STG-06 — stores Lite UI mode and tier override in private SharedPreferences.
// SG:STL-01 — stores app language and number style in private SharedPreferences.
package app.sargoshi

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "app.sargoshi/platform"
    private val prefsName = "sargoshi_settings"
    private val allowedKeys = setOf("lite_ui_mode", "tier_override", "app_language", "number_style")
    private val allowedLiteModes = setOf("auto", "on", "off")
    private val allowedTiers = setOf("", "t1", "t2", "t3")
    private val allowedLanguages = setOf("system", "en", "ur")
    private val allowedNumberStyles = setOf("western", "easternArabic")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "readDeviceFacts" -> result.success(readDeviceFacts())
                    "readSetting" -> {
                        val key = call.argument<String>("key")
                        if (key == null || key !in allowedKeys) {
                            result.error("bad_key", "Unknown setting key: $key", null)
                        } else {
                            val stored = prefs().getString(key, null)
                            result.success(if (stored != null && isValidValue(key, stored)) stored else null)
                        }
                    }
                    "writeSetting" -> {
                        val key = call.argument<String>("key")
                        val value = call.argument<String>("value")
                        if (key == null || key !in allowedKeys) {
                            result.error("bad_key", "Unknown setting key: $key", null)
                        } else if (value == null || !isValidValue(key, value)) {
                            result.error("bad_value", "Invalid value for $key: $value", null)
                        } else {
                            val saved = prefs().edit().putString(key, value).commit()
                            if (saved) result.success(null) else result.error("write_failed", "Could not save $key", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("platform_error", error.message, null)
            }
        }
    }

    private fun prefs() = getSharedPreferences(prefsName, Context.MODE_PRIVATE)

    private fun isValidValue(key: String, value: String): Boolean = when (key) {
        "lite_ui_mode" -> value in allowedLiteModes
        "tier_override" -> value in allowedTiers
        "app_language" -> value in allowedLanguages
        "number_style" -> value in allowedNumberStyles
        else -> false
    }

    private fun readDeviceFacts(): Map<String, Any> {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        val thermalStatus = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            powerManager.currentThermalStatus
        } else {
            0
        }
        val socManufacturer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Build.SOC_MANUFACTURER ?: ""
        } else {
            ""
        }
        val socModel = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Build.SOC_MODEL ?: ""
        } else {
            ""
        }
        return mapOf(
            "totalRamBytes" to memoryInfo.totalMem,
            "isLowRamDevice" to activityManager.isLowRamDevice,
            "socManufacturer" to socManufacturer,
            "socModel" to socModel,
            "androidSdkInt" to Build.VERSION.SDK_INT,
            "thermalStatus" to thermalStatus,
        )
    }
}

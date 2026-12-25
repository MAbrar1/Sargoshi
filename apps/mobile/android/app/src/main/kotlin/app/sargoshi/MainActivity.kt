// @summary Android host activity for the Flutter shell and the real platform channel for device facts and persisted settings.
// SG:ENG-06 — supplies RAM, low-RAM flag, SoC strings, SDK level and thermal status; all reads happen on the platform thread.
// SG:STG-06 — stores Lite UI mode and tier override in private SharedPreferences.
// SG:STL-01 — stores app language and number style in private SharedPreferences.
// SG:ENG-27 — creates and wraps the SQLCipher database key with an Android Keystore AES-GCM key; only wrapped bytes are stored.
// SG:STN-15 — stores the Database check mode in private SharedPreferences.
// SG:ENG-27 — saveDatabaseKey replaces the wrapped SQLCipher key after rotation or recovery handoff.
package app.sargoshi

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64

import android.app.ActivityManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.auth.api.phone.SmsRetrieverClient
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "app.sargoshi/platform"
    private val smsChannelName = "app.sargoshi/sms_retriever"
    private var smsChannel: MethodChannel? = null
    private var smsReceiver: BroadcastReceiver? = null
    private val prefsName = "sargoshi_settings"
    private val allowedKeys = setOf("lite_ui_mode", "tier_override", "app_language", "number_style", "database_check_mode")
    private val allowedLiteModes = setOf("auto", "on", "off")
    private val allowedTiers = setOf("", "t1", "t2", "t3")
    private val allowedLanguages = setOf("system", "en", "ur")
    private val allowedNumberStyles = setOf("western", "easternArabic")
    private val allowedCheckModes = setOf("run_now", "daily")
    private val keyPrefsName = "sargoshi_db_key"
    private val keyAlias = "sargoshi_database_key_v1"
    private val crashPrefsName = "sargoshi_crash"
    private val crashWindowMs = 5 * 60 * 1000L
    private val crashThreshold = 3

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "readDeviceFacts" -> result.success(readDeviceFacts())
                    "loadOrCreateDatabaseKey" -> result.success(loadOrCreateDatabaseKey())
                    "saveDatabaseKey" -> {
                        val raw = call.arguments as? ByteArray
                        if (raw == null || raw.size != 32) {
                            result.error("bad_key", "Database key must be 32 bytes", null)
                        } else {
                            saveDatabaseKey(raw)
                            result.success(null)
                        }
                    }
                    "beginStartup" -> result.success(beginStartup())
                    "markStartupHealthy" -> {
                        markStartupHealthy()
                        result.success(null)
                    }
                    "clearCrashHistory" -> {
                        crashPrefs().edit().clear().commit()
                        result.success(null)
                    }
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
        val sms = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, smsChannelName)
        smsChannel = sms
        sms.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "startSmsRetriever" -> {
                        startSmsRetriever()
                        result.success(appSignatureHash())
                    }
                    "stopSmsRetriever" -> {
                        stopSmsRetriever()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("platform_error", error.message, null)
            }
        }
    }

    override fun onDestroy() {
        stopSmsRetriever()
        super.onDestroy()
    }

    private fun appSignatureHash(): String {
        val packageInfo = packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
        val digest = MessageDigest.getInstance("SHA-256")
        digest.update(packageName.toByteArray())
        val signatures = packageInfo.signatures
        if (signatures != null) {
            for (signature in signatures) {
                digest.update(signature.toByteArray())
            }
        }
        val hash = Base64.encodeToString(
            digest.digest(),
            Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING,
        )
        return hash.take(11)
    }

    private fun startSmsRetriever() {
        stopSmsRetriever()
        val client: SmsRetrieverClient = SmsRetriever.getClient(applicationContext)
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
                val extras = intent.extras
                val status = extras?.get(SmsRetriever.EXTRA_STATUS) as? Status
                if (status?.statusCode == CommonStatusCodes.SUCCESS) {
                    val message = extras?.getString(SmsRetriever.EXTRA_SMS_MESSAGE)
                    if (!message.isNullOrEmpty()) {
                        smsChannel?.invokeMethod("smsCodeReceived", message)
                    }
                }
                stopSmsRetriever()
            }
        }
        val filter = IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(receiver, filter)
        }
        smsReceiver = receiver
        client.startSmsRetriever()
    }

    private fun stopSmsRetriever() {
        val receiver = smsReceiver ?: return
        smsReceiver = null
        try {
            unregisterReceiver(receiver)
        } catch (ignored: IllegalArgumentException) {
            // The receiver was already unregistered by the system.
        }
    }

    private fun prefs() = getSharedPreferences(prefsName, Context.MODE_PRIVATE)

    private fun isValidValue(key: String, value: String): Boolean = when (key) {
        "lite_ui_mode" -> value in allowedLiteModes
        "tier_override" -> value in allowedTiers
        "app_language" -> value in allowedLanguages
        "number_style" -> value in allowedNumberStyles
        "database_check_mode" -> value in allowedCheckModes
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

    private fun loadOrCreateDatabaseKey(): ByteArray {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val secretKey = (keyStore.getEntry(keyAlias, null) as? KeyStore.SecretKeyEntry)?.secretKey
            ?: createDatabaseKey()
        val prefs = getSharedPreferences(keyPrefsName, Context.MODE_PRIVATE)
        val storedIv = prefs.getString("iv", null)
        val wrapped = prefs.getString("wrapped_key", null)
        if (storedIv != null && wrapped != null) {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(
                Cipher.DECRYPT_MODE,
                secretKey,
                GCMParameterSpec(128, Base64.decode(storedIv, Base64.NO_WRAP)),
            )
            val plain = cipher.doFinal(Base64.decode(wrapped, Base64.NO_WRAP))
            if (plain.size != 32) {
                throw IllegalStateException("Stored database key has an invalid length")
            }
            return plain
        }
        val keyBytes = ByteArray(32)
        SecureRandom().nextBytes(keyBytes)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, secretKey)
        val encrypted = cipher.doFinal(keyBytes)
        val saved = prefs.edit()
            .putString("iv", Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            .putString("wrapped_key", Base64.encodeToString(encrypted, Base64.NO_WRAP))
            .commit()
        if (!saved) {
            keyBytes.fill(0)
            throw IllegalStateException("Could not store the wrapped database key")
        }
        return keyBytes
    }

    private fun crashPrefs() = getSharedPreferences(crashPrefsName, Context.MODE_PRIVATE)

    private fun readCrashCandidates(prefs: android.content.SharedPreferences): MutableList<Long> {
        val raw = prefs.getString("candidates", "") ?: ""
        if (raw.isEmpty()) return mutableListOf()
        return raw.split(",").mapNotNull { it.toLongOrNull() }.toMutableList()
    }

    private fun beginStartup(): Map<String, Any> {
        val now = System.currentTimeMillis()
        val prefs = crashPrefs()
        val recent = readCrashCandidates(prefs)
            .filter { now - it >= 0 && now - it < crashWindowMs }
            .toMutableList()
        recent.add(now)
        val saved = prefs.edit()
            .putString("candidates", recent.joinToString(","))
            .putLong("active_start", now)
            .commit()
        if (!saved) throw IllegalStateException("Could not record startup")
        return mapOf(
            "recentCrashes" to recent.size,
            "safeMode" to (recent.size >= crashThreshold),
        )
    }

    private fun markStartupHealthy() {
        val prefs = crashPrefs()
        val active = prefs.getLong("active_start", -1L)
        val remaining = readCrashCandidates(prefs).filter { it != active }
        val saved = prefs.edit()
            .putString("candidates", remaining.joinToString(","))
            .remove("active_start")
            .commit()
        if (!saved) throw IllegalStateException("Could not record healthy startup")
    }

    private fun saveDatabaseKey(keyBytes: ByteArray) {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val secretKey = (keyStore.getEntry(keyAlias, null) as? KeyStore.SecretKeyEntry)?.secretKey
            ?: createDatabaseKey()
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, secretKey)
        val encrypted = cipher.doFinal(keyBytes)
        val prefs = getSharedPreferences(keyPrefsName, Context.MODE_PRIVATE)
        val saved = prefs.edit()
            .putString("iv", Base64.encodeToString(cipher.iv, Base64.NO_WRAP))
            .putString("wrapped_key", Base64.encodeToString(encrypted, Base64.NO_WRAP))
            .commit()
        if (!saved) {
            throw IllegalStateException("Could not store the wrapped database key")
        }
    }

    private fun createDatabaseKey(): SecretKey {
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            keyAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .setRandomizedEncryptionRequired(true)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }
}

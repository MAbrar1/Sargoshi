// @summary Android host activity for the Flutter shell and the real platform channel for device facts and persisted settings.
// SG:ENG-06 — supplies RAM, low-RAM flag, SoC strings, SDK level and thermal status; all reads happen on the platform thread.
// SG:STG-06 — stores Lite UI mode and tier override in private SharedPreferences.
// SG:STL-01 — stores app language and number style in private SharedPreferences.
// SG:ENG-27 — creates and wraps the SQLCipher database key with an Android Keystore AES-GCM key; only wrapped bytes are stored.
// SG:STN-15 — stores the Database check mode in private SharedPreferences.
// SG:ENG-27 — saveDatabaseKey replaces the wrapped SQLCipher key after rotation or recovery handoff.
// SG:ACC-06 — Android document picker returns profile photo bytes up to 2 MB.
// SG:ACC-22 — name pronunciation recording and playback, share card save to Pictures, share sheet and print.
// SG:EXP-07 — share card save, share and print actions.
// SG:PRV-14 — biometric prompt and app lock setting persistence for the whole-app lock.
// SG:STC-01 — stores the App lock mode in private SharedPreferences.
// SG:STC-02 — stores the Lock after preset in private SharedPreferences.
// SG:ACC-09 — stores registration lock status metadata in private SharedPreferences.
// SG:ACC-13 — Recovery Kit QR scan and recovery metadata keys.
// SG:ACC-07 — passkeys and security keys through Credential Manager.
// SG:ACC-20 — cross-platform security keys and passkey metadata keys.
// SG:GRW-03 — Play Install Referrer is read once so invite links survive install.
// SG:ACC-08 — creates one Android notification channel per account.
// SG:ACC-16 — clearLocalKeys erases app-lock, registration-lock and recovery credentials on remote wipe.
// SG:MSG-12 — schedules and cancels one device reminder alarm per reminder; STE-15 stores the Message info switch.
// SG:ORG-04 — share-sheet and widget quick capture into Saved Messages; one pending payload is kept in private storage and consumed once.
package app.sargoshi

import android.app.AlarmManager
import android.app.PendingIntent

import android.Manifest
import android.app.KeyguardManager
import android.content.DialogInterface
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.os.CancellationSignal
import android.content.ContentValues
import android.graphics.BitmapFactory
import android.graphics.pdf.PdfDocument
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentAdapter.LayoutResultCallback
import android.print.PrintDocumentAdapter.WriteResultCallback
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.FileProvider
import androidx.core.content.IntentCompat
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64

import android.app.ActivityManager
import android.app.NotificationChannel
import android.app.NotificationManager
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
import androidx.credentials.CreateCredentialResponse
import androidx.credentials.CreatePublicKeyCredentialRequest
import androidx.credentials.CreatePublicKeyCredentialResponse
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.GetPublicKeyCredentialOption
import androidx.credentials.PublicKeyCredential
import androidx.credentials.exceptions.CreateCredentialException
import androidx.credentials.exceptions.GetCredentialException
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import java.util.concurrent.Executor
import java.util.concurrent.atomic.AtomicBoolean
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "app.sargoshi/platform"
    private val smsChannelName = "app.sargoshi/sms_retriever"
    private var smsChannel: MethodChannel? = null
    private var smsReceiver: BroadcastReceiver? = null
    private val prefsName = "sargoshi_settings"
    private val quickCapturePrefsName = "sargoshi_quick_capture"
    private val quickCaptureKey = "pending"
    private val quickCaptureAction = SgQuickCaptureWidgetProvider.ACTION_QUICK_CAPTURE
    private val savedRoute = "/chats/saved"
    private val maxQuickCaptureBytes = 25L * 1024 * 1024
    private val maxQuickCaptureChars = 32 * 1024
    private val allowedKeys = setOf(
        "lite_ui_mode", "tier_override", "app_language", "number_style", "database_check_mode",
        "app_lock_mode", "lock_after", "app_lock_credential", "app_lock_failed_attempts",
        "app_lock_next_attempt_ms", "reg_lock_enabled", "reg_lock_last_confirmed_ms",
        "recovery_kit_saved_at_ms", "recovery_quiz_passed_at_ms", "recovery_signin_allowed",
        "pending_invite", "wiped_notice", "remote_wipe_on_signout",
        "undo_send", "mention_recency",
        "chat_list_density", "archived_chats", "chat_swipe_actions",
        "chat_swipe_previewed", "chat_folders",
        "read_receipts", "typing_indicator", "link_previews", "activity_indicators",
        "show_their_time", "rich_text", "forward_max_recipients",
        "message_info", "peek_without_read", "forward_many_pause",
        "pakistani_formats", "emoji_recents", "emoji_skin_tone",
    )
    private val allowedLiteModes = setOf("auto", "on", "off")
    private val allowedTiers = setOf("", "t1", "t2", "t3")
    private val allowedLanguages = setOf("system", "en", "ur")
    private val allowedNumberStyles = setOf("western", "easternArabic")
    private val allowedCheckModes = setOf("run_now", "daily")
    private val allowedAppLockModes = setOf("off", "pin", "biometrics")
    private val allowedLockAfter = setOf("immediately", "1m", "5m", "30m")
    private val credentialPattern = Regex("^v1:[0-9a-f]{32}:[0-9a-f]{64}$")
    private val countPattern = Regex("^[0-9]{1,6}$")
    private val timestampPattern = Regex("^[0-9]{1,15}$")
    private val pendingInvitePattern = Regex("^(none|invite:[a-z][a-z0-9_]{2,31}|c:[A-Za-z0-9_-]{16,128})$")
    private var installReferrerResult: MethodChannel.Result? = null
    private var installReferrerTimeout: Runnable? = null
    private var biometricResult: MethodChannel.Result? = null
    private var biometricCancellation: CancellationSignal? = null
    private val keyPrefsName = "sargoshi_db_key"
    private val keyAlias = "sargoshi_database_key_v1"
    private val crashPrefsName = "sargoshi_crash"
    private val crashWindowMs = 5 * 60 * 1000L
    private val crashThreshold = 3
    private val photoRequestCode = 4101
    private val audioPermissionRequestCode = 4102
    private val maxPhotoBytes = 2 * 1024 * 1024
    private var photoPickResult: MethodChannel.Result? = null
    private var pendingAudioPermissionResult: MethodChannel.Result? = null
    private var mediaRecorder: MediaRecorder? = null
    private var mediaPlayer: MediaPlayer? = null
    private var audioStartedAtMs = 0L
    private val messageChannelId = "sg_messages"

    override fun onCreate(savedInstanceState: Bundle?) {
        captureSharedContentIfNeeded(intent)
        super.onCreate(savedInstanceState)
    }

    public override fun getInitialRoute(): String? {
        intent?.getStringExtra("sg_chat_id")?.let { chatId ->
            if (chatId.isNotBlank()) return "/chats/" + Uri.encode(chatId)
        }
        val action = intent?.action
        if (action == Intent.ACTION_SEND || action == quickCaptureAction) return savedRoute
        return super.getInitialRoute()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra("sg_chat_id")?.let { chatId ->
            if (chatId.isNotBlank()) {
                flutterEngine?.navigationChannel?.pushRoute("/chats/" + Uri.encode(chatId))
            }
        }
        val action = intent.action
        if (action == Intent.ACTION_SEND) captureSharedContentIfNeeded(intent)
        if (action == Intent.ACTION_SEND || action == quickCaptureAction) {
            flutterEngine?.navigationChannel?.pushRoute(savedRoute)
        }
    }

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
                    "pickPhoto" -> pickPhoto(result)
                    "startAudioRecording" -> startAudioRecording(result)
                    "stopAudioRecording" -> stopAudioRecording(result)
                    "playVoiceNote" -> playVoiceNote(call.argument<String>("base64"), result)
                    "playAudio" -> playAudio(call.argument<String>("path"), result)
                    "stopAudio" -> {
                        stopPlayback()
                        result.success(null)
                    }
                    "deleteAudio" -> {
                        call.argument<String>("path")?.let { File(it).delete() }
                        result.success(null)
                    }
                    "saveShareImage" -> saveShareImage(
                        call.argument<ByteArray>("bytes"),
                        call.argument<String>("filename"),
                        result,
                    )
                    "shareShareImage" -> shareShareImage(
                        call.argument<ByteArray>("bytes"),
                        call.argument<String>("filename"),
                        call.argument<String>("text") ?: "",
                        result,
                    )
                    "printShareImage" -> printShareImage(
                        call.argument<ByteArray>("bytes"),
                        call.argument<String>("title"),
                        result,
                    )
                    "isPasskeyAvailable" -> result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    "createPasskey" -> createPasskey(
                        call.argument<String>("requestJson") ?: "",
                        result,
                    )
                    "getPasskeyAssertion" -> getPasskeyAssertion(
                        call.argument<String>("requestJson") ?: "",
                        result,
                    )
                    "scanRecoveryQr" -> scanRecoveryQr(result)
                    "readInstallReferrer" -> readInstallReferrer(result)
                    "clearLocalKeys" -> clearLocalKeys(result)
                    "ensureAccountChannel" -> ensureAccountChannel(
                        call.argument<String>("channelId"),
                        call.argument<String>("name"),
                        call.argument<String>("description"),
                        result,
                    )
                    "consumeQuickCapture" -> {
                        val pending = quickCapturePrefs().getString(quickCaptureKey, null)
                        if (pending != null) quickCapturePrefs().edit().remove(quickCaptureKey).commit()
                        result.success(pending)
                    }
                    "scheduleReminder" -> scheduleReminder(call, result)
                    "notifyMessage" -> notifyMessage(call, result)
                    "cancelReminder" -> cancelReminder(call, result)
                    "isBiometricAvailable" -> result.success(isBiometricAvailable())
                    "authenticateBiometric" -> authenticateBiometric(
                        call.argument<String>("reason") ?: "Unlock Sargoshi",
                        call.argument<String>("fallbackLabel") ?: "Use PIN",
                        result,
                    )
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
        installReferrerTimeout?.let { Handler(Looper.getMainLooper()).removeCallbacks(it) }
        installReferrerTimeout = null
        val pendingReferrer = installReferrerResult
        installReferrerResult = null
        pendingReferrer?.success(null)
        finishBiometric(false)
        stopPlayback()
        try {
            mediaRecorder?.release()
        } catch (ignored: Exception) {
            // Recorder was already stopped.
        }
        mediaRecorder = null
        stopSmsRetriever()
        super.onDestroy()
    }

    @Deprecated("Activity result is the platform channel photo picker contract")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == photoRequestCode) {
            val pending = photoPickResult
            photoPickResult = null
            if (pending == null) return
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                pending.success(null)
                return
            }
            try {
                val stream = contentResolver.openInputStream(uri)
                if (stream == null) {
                    pending.error("photo_unreadable", "Could not open photo", null)
                    return
                }
                val bytes = stream.use { input ->
                    val out = ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    while (true) {
                        val read = input.read(buffer)
                        if (read <= 0) break
                        out.write(buffer, 0, read)
                        if (out.size() > maxPhotoBytes) {
                            pending.error("photo_too_large", "Photo is larger than 2 MB", null)
                            return
                        }
                    }
                    out.toByteArray()
                }
                pending.success(bytes)
            } catch (error: Exception) {
                pending.error("photo_error", "Could not read photo", null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == audioPermissionRequestCode) {
            val pending = pendingAudioPermissionResult
            pendingAudioPermissionResult = null
            if (pending == null) return
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                startAudioRecording(pending)
            } else {
                pending.success(false)
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun pickPhoto(result: MethodChannel.Result) {
        if (photoPickResult != null) {
            result.error("busy", "Photo picker is already open", null)
            return
        }
        photoPickResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "image/*"
            }
            startActivityForResult(intent, photoRequestCode)
        } catch (error: Exception) {
            photoPickResult = null
            result.error("picker_unavailable", error.message, null)
        }
    }

    // SG-ALLOW: deprecated MediaRecorder API is required for the supported min SDK and audio recording path.
    @Suppress("DEPRECATION")
    private fun startAudioRecording(result: MethodChannel.Result) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            if (pendingAudioPermissionResult != null) {
                result.success(false)
                return
            }
            pendingAudioPermissionResult = result
            requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), audioPermissionRequestCode)
            return
        }
        if (mediaRecorder != null) {
            result.success(false)
            return
        }
        stopPlayback()
        try {
            val file = File(filesDir, "name_pronunciation.m4a")
            val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                MediaRecorder()
            }
            recorder.setAudioSource(MediaRecorder.AudioSource.MIC)
            recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            recorder.setOutputFile(file.absolutePath)
            recorder.prepare()
            recorder.start()
            mediaRecorder = recorder
            audioStartedAtMs = System.currentTimeMillis()
            result.success(true)
        } catch (error: Exception) {
            try {
                mediaRecorder?.release()
            } catch (ignored: Exception) {
                // Ignore release failures after a failed start.
            }
            mediaRecorder = null
            result.success(false)
        }
    }

    private fun stopAudioRecording(result: MethodChannel.Result) {
        val recorder = mediaRecorder
        mediaRecorder = null
        if (recorder == null) {
            result.success(null)
            return
        }
        try {
            recorder.stop()
            recorder.release()
            val file = File(filesDir, "name_pronunciation.m4a")
            val duration = maxOf(1L, System.currentTimeMillis() - audioStartedAtMs)
            // SG:MSG-38 — return the recorded bytes so a voice note never needs a UI-isolate read.
            val bytes = if (file.length() <= 2L * 1024 * 1024) file.readBytes() else ByteArray(0)
            val encoded = if (bytes.isEmpty()) "" else Base64.encodeToString(bytes, Base64.NO_WRAP)
            result.success(
                mapOf(
                    "path" to file.absolutePath,
                    "durationMs" to duration,
                    "base64" to encoded,
                ),
            )
        } catch (error: Exception) {
            try {
                recorder.release()
            } catch (ignored: Exception) {
                // Ignore release failures after a failed stop.
            }
            File(filesDir, "name_pronunciation.m4a").delete()
            result.success(null)
        }
    }

    private fun playVoiceNote(encoded: String?, result: MethodChannel.Result) {
        if (encoded.isNullOrEmpty()) {
            result.error("bad_audio", "Missing audio data", null)
            return
        }
        try {
            val bytes = Base64.decode(encoded, Base64.NO_WRAP)
            val file = File(cacheDir, "voice_note_play.m4a")
            file.writeBytes(bytes)
            playAudio(file.absolutePath, result)
        } catch (error: Exception) {
            result.error("play_failed", "Could not play audio", null)
        }
    }

    private fun playAudio(path: String?, result: MethodChannel.Result) {
        if (path.isNullOrEmpty()) {
            result.error("bad_path", "Missing audio path", null)
            return
        }
        stopPlayback()
        try {
            val player = MediaPlayer()
            player.setDataSource(path)
            player.setOnCompletionListener { stopPlayback() }
            player.prepare()
            player.start()
            mediaPlayer = player
            result.success(null)
        } catch (error: Exception) {
            stopPlayback()
            result.error("play_failed", "Could not play audio", null)
        }
    }

    private fun stopPlayback() {
        val player = mediaPlayer
        mediaPlayer = null
        if (player != null) {
            try {
                if (player.isPlaying) player.stop()
            } catch (ignored: Exception) {
                // Ignore stop failures from an ended clip.
            }
            try {
                player.release()
            } catch (ignored: Exception) {
                // Ignore release failures from an ended clip.
            }
        }
    }

    private fun sanitizedFilename(raw: String?): String {
        val base = (raw ?: "sargoshi-card.png").substringAfterLast('/').substringAfterLast('\\')
        val cleaned = base.filter { it.isLetterOrDigit() || it == '-' || it == '_' || it == '.' }
        return if (cleaned.isEmpty() || !cleaned.lowercase().endsWith(".png")) {
            "sargoshi-card.png"
        } else {
            cleaned.take(80)
        }
    }

    private fun saveShareImage(bytes: ByteArray?, filename: String?, result: MethodChannel.Result) {
        if (bytes == null || bytes.isEmpty()) {
            result.error("bad_image", "Missing image bytes", null)
            return
        }
        val name = sanitizedFilename(filename)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, name)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(
                        MediaStore.Images.Media.RELATIVE_PATH,
                        Environment.DIRECTORY_PICTURES + "/Sargoshi",
                    )
                }
                val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                if (uri == null) {
                    result.error("save_failed", "Could not create image", null)
                    return
                }
                val stream = contentResolver.openOutputStream(uri)
                if (stream == null) {
                    result.error("save_failed", "Could not open image", null)
                    return
                }
                stream.use { it.write(bytes) }
                result.success(uri.toString())
            } else {
                val dir = File(getExternalFilesDir(Environment.DIRECTORY_PICTURES) ?: filesDir, "Sargoshi")
                if (!dir.exists()) dir.mkdirs()
                val file = File(dir, name)
                FileOutputStream(file).use { it.write(bytes) }
                result.success(file.absolutePath)
            }
        } catch (error: SecurityException) {
            result.error("permission_denied", "Storage permission denied", null)
        } catch (error: Exception) {
            result.error("save_failed", "Could not save image", null)
        }
    }

    private fun shareShareImage(
        bytes: ByteArray?,
        filename: String?,
        text: String,
        result: MethodChannel.Result,
    ) {
        if (bytes == null || bytes.isEmpty()) {
            result.error("bad_image", "Missing image bytes", null)
            return
        }
        try {
            val dir = File(cacheDir, "share")
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, sanitizedFilename(filename))
            FileOutputStream(file).use { it.write(bytes) }
            val uri: Uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_TEXT, text)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, null))
            result.success(true)
        } catch (error: SecurityException) {
            result.error("permission_denied", "Share permission denied", null)
        } catch (error: Exception) {
            result.error("share_failed", "Could not share image", null)
        }
    }

    private fun printShareImage(bytes: ByteArray?, title: String?, result: MethodChannel.Result) {
        if (bytes == null || bytes.isEmpty()) {
            result.error("bad_image", "Missing image bytes", null)
            return
        }
        try {
            val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                ?: throw IllegalStateException("Could not decode image")
            val printManager = getSystemService(Context.PRINT_SERVICE) as PrintManager
            val jobName = title?.takeIf { it.isNotBlank() } ?: "Sargoshi card"
            val adapter = object : PrintDocumentAdapter() {
                override fun onLayout(
                    oldAttributes: PrintAttributes?,
                    newAttributes: PrintAttributes?,
                    cancellationSignal: android.os.CancellationSignal?,
                    callback: LayoutResultCallback?,
                    extras: android.os.Bundle?,
                ) {
                    val info = PrintDocumentInfo.Builder("$jobName.pdf")
                        .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
                        .build()
                    callback?.onLayoutFinished(info, true)
                }

                override fun onWrite(
                    pages: Array<out PageRange>?,
                    destination: android.os.ParcelFileDescriptor?,
                    cancellationSignal: android.os.CancellationSignal?,
                    callback: WriteResultCallback?,
                ) {
                    try {
                        val document = PdfDocument()
                        val pageInfo = PdfDocument.PageInfo.Builder(bitmap.width, bitmap.height, 1).create()
                        val page = document.startPage(pageInfo)
                        page.canvas.drawBitmap(bitmap, 0f, 0f, null)
                        document.finishPage(page)
                        destination?.let { descriptor ->
                            FileOutputStream(descriptor.fileDescriptor).use { out -> document.writeTo(out) }
                        }
                        document.close()
                        callback?.onWriteFinished(arrayOf(PageRange(0, 0)))
                    } catch (error: Exception) {
                        callback?.onWriteFailed(error.message)
                    }
                }

                override fun onFinish() {
                    bitmap.recycle()
                }
            }
            printManager.print(jobName, adapter, PrintAttributes.Builder().build())
            result.success(true)
        } catch (error: Exception) {
            result.error("print_failed", "Could not print image", null)
        }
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
        "app_lock_mode" -> value in allowedAppLockModes
        "lock_after" -> value in allowedLockAfter
        "app_lock_credential" -> credentialPattern.matches(value)
        "app_lock_failed_attempts" -> countPattern.matches(value)
        "app_lock_next_attempt_ms" -> timestampPattern.matches(value)
        "reg_lock_enabled" -> value == "true" || value == "false"
        "reg_lock_last_confirmed_ms" -> timestampPattern.matches(value)
        "recovery_kit_saved_at_ms" -> timestampPattern.matches(value)
        "recovery_quiz_passed_at_ms" -> timestampPattern.matches(value)
        "recovery_signin_allowed" -> value == "allow" || value == "disallow"
        "pending_invite" -> pendingInvitePattern.matches(value)
        "wiped_notice" -> value == "pending" || value == "none"
        "remote_wipe_on_signout" -> value == "ask" || value == "always" || value == "never"
        "undo_send" -> value == "off" || value == "5s"
        "mention_recency" -> value.isEmpty() || Regex("^[a-z0-9_,]{1,512}$").matches(value)
        "chat_list_density" -> value == "compact" || value == "comfortable" || value == "cards"
        "archived_chats" -> value == "stay_archived" || value == "unarchive_on_message"
        "chat_swipe_actions" -> Regex("^[a-z_]+,[a-z_]+$").matches(value)
        "chat_swipe_previewed" -> value == "true" || value == "false"
        "chat_folders" -> value == "none" || value == "manual" || value == "auto_rules"
        "read_receipts", "typing_indicator", "link_previews", "show_their_time", "rich_text",
        "message_info", "peek_without_read", "forward_many_pause", "pakistani_formats" ->
            value == "on" || value == "off"
        "emoji_recents" -> value.length <= 512 && Regex("^[^,\\n\\r]{1,24}(,[^,\\n\\r]{1,24}){0,23}$").matches(value)
        "emoji_skin_tone" -> value in setOf("default", "light", "mediumLight", "medium", "mediumDark", "dark")
        "activity_indicators" -> Regex("^(on|off),(on|off),(on|off)$").matches(value)
        "forward_max_recipients" -> value == "1" || value == "2" || value == "3" || value == "4" ||
            value == "5" || value == "6" || value == "7" || value == "8" || value == "9" || value == "10"
        else -> false
    }

    private fun clearLocalKeys(result: MethodChannel.Result) {
        val editor = prefs().edit()
        for (key in listOf(
            "app_lock_credential",
            "app_lock_failed_attempts",
            "app_lock_next_attempt_ms",
            "reg_lock_enabled",
            "reg_lock_last_confirmed_ms",
            "recovery_kit_saved_at_ms",
            "recovery_quiz_passed_at_ms",
            "recovery_signin_allowed",
        )) {
            editor.remove(key)
        }
        editor.putString("app_lock_mode", "off")
        editor.putString("lock_after", "1m")
        if (editor.commit()) result.success(null) else result.error("write_failed", "Could not clear local keys", null)
    }

    private fun scheduleReminder(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("id")
        val atMs = call.argument<Number>("atMs")?.toLong()
        val title = call.argument<String>("title")?.trim() ?: ""
        val body = call.argument<String>("body")?.trim() ?: ""
        if (id == null || id <= 0 || atMs == null || atMs <= 0) {
            result.error("bad_value", "Reminder needs an id and a time", null)
            return
        }
        if (body.isEmpty() || body.length > 180 || title.length > 80) {
            result.error("bad_value", "Reminder text is invalid", null)
            return
        }
        val intent = Intent(this, SgReminderReceiver::class.java).apply {
            action = SgReminderReceiver.ACTION_FIRE
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
        }
        val pending = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarms = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // Inexact wake-up alarm: the OS may batch it in Doze, and Do Not Disturb
        // or a Focus profile still decides whether the notification sounds. SG:MSG-12
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, atMs, pending)
        result.success(null)
    }

    private fun cancelReminder(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("id")
        if (id == null || id <= 0) {
            result.error("bad_value", "Reminder id is invalid", null)
            return
        }
        val intent = Intent(this, SgReminderReceiver::class.java).apply {
            action = SgReminderReceiver.ACTION_FIRE
        }
        val pending = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pending != null) {
            val alarms = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarms.cancel(pending)
            pending.cancel()
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(id)
        result.success(null)
    }

    /// Shows one incoming message notification. The Dart layer already applied
    /// the Space notification profile, so this method only posts the alert.
    /// SG:SPC-01 STE-32
    private fun notifyMessage(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("id")
        val chatId = call.argument<String>("chatId")?.trim() ?: ""
        val title = call.argument<String>("title")?.trim() ?: ""
        val body = call.argument<String>("body")?.trim() ?: ""
        if (id == null || id <= 0 || chatId.isEmpty() || chatId.length > 128 || title.length > 80 || body.length > 180) {
            result.error("bad_value", "Notification arguments are invalid", null)
            return
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(messageChannelId) == null) {
            val channel = NotificationChannel(messageChannelId, "Messages", NotificationManager.IMPORTANCE_DEFAULT)
            channel.description = "New message alerts"
            manager.createNotificationChannel(channel)
        }
        val open = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("sg_chat_id", chatId)
        }
        val openPending = PendingIntent.getActivity(
            this,
            id,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(this, messageChannelId)
            .setSmallIcon(android.R.drawable.ic_dialog_email)
            .setContentTitle(title)
            .setContentIntent(openPending)
            .setAutoCancel(true)
        if (body.isNotEmpty()) builder.setContentText(body)
        try {
            NotificationManagerCompat.from(this).notify(id, builder.build())
        } catch (_: SecurityException) {
            // Notification permission denied: the OS drops the notification.
        }
        result.success(null)
    }

    private fun ensureAccountChannel(
        channelId: String?,
        name: String?,
        description: String?,
        result: MethodChannel.Result,
    ) {
        val cleanName = name?.trim() ?: ""
        val cleanDescription = description?.trim() ?: ""
        if (channelId == null || !Regex("^sg_account_[A-Za-z0-9_]{1,64}$").matches(channelId)) {
            result.error("bad_value", "Invalid notification channel id", null)
            return
        }
        if (cleanName.isEmpty() || cleanName.length > 80) {
            result.error("bad_value", "Invalid notification channel name", null)
            return
        }
        if (cleanDescription.isEmpty() || cleanDescription.length > 120) {
            result.error("bad_value", "Invalid notification channel description", null)
            return
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(channelId, cleanName, NotificationManager.IMPORTANCE_DEFAULT)
        channel.description = cleanDescription
        manager.createNotificationChannel(channel)
        result.success(null)
    }

    private fun readInstallReferrer(result: MethodChannel.Result) {
        if (prefs().getBoolean("install_referrer_checked", false)) {
            result.success(null)
            return
        }
        if (installReferrerResult != null) {
            result.error("busy", "Install referrer read already running", null)
            return
        }
        installReferrerResult = result
        val client = try {
            InstallReferrerClient.newBuilder(this).build()
        } catch (error: Exception) {
            installReferrerResult = null
            result.success(null)
            return
        }
        val finished = AtomicBoolean(false)
        fun finish(referrer: String?, markChecked: Boolean) {
            if (!finished.compareAndSet(false, true)) return
            runOnUiThread {
                installReferrerTimeout?.let { Handler(Looper.getMainLooper()).removeCallbacks(it) }
                installReferrerTimeout = null
                try {
                    client.endConnection()
                } catch (_: Exception) {
                }
                if (markChecked) {
                    prefs().edit().putBoolean("install_referrer_checked", true).apply()
                }
                val pending = installReferrerResult
                installReferrerResult = null
                pending?.success(referrer)
            }
        }
        val timeout = Runnable { finish(null, false) }
        installReferrerTimeout = timeout
        Handler(Looper.getMainLooper()).postDelayed(timeout, 8000L)
        try {
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    when (responseCode) {
                        InstallReferrerClient.InstallReferrerResponse.OK -> {
                            val referrer = try {
                                client.installReferrer.installReferrer
                            } catch (_: Exception) {
                                null
                            }
                            finish(referrer, true)
                        }
                        InstallReferrerClient.InstallReferrerResponse.FEATURE_NOT_SUPPORTED ->
                            finish(null, true)
                        else -> finish(null, false)
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    finish(null, false)
                }
            })
        } catch (_: Exception) {
            finish(null, false)
        }
    }

    private fun isBiometricAvailable(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (!keyguard.isDeviceSecure) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val biometric = getSystemService(Context.BIOMETRIC_SERVICE) as BiometricManager
            if (biometric.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK) != BiometricManager.BIOMETRIC_SUCCESS) {
                return false
            }
        } else {
            val fingerprint = getSystemService(Context.FINGERPRINT_SERVICE) as FingerprintManager
            if (!fingerprint.isHardwareDetected || !fingerprint.hasEnrolledFingerprints()) return false
        }
        return true
    }

    private fun authenticateBiometric(reason: String, fallbackLabel: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P || !isBiometricAvailable()) {
            result.success(false)
            return
        }
        if (biometricResult != null) {
            result.error("biometric_busy", "Biometric prompt is already open", null)
            return
        }
        val prompt = BiometricPrompt.Builder(this)
            .setTitle(getString(applicationInfo.labelRes))
            .setSubtitle(reason)
            .setNegativeButton(fallbackLabel, mainExecutor, DialogInterface.OnClickListener { _, _ ->
                finishBiometric(false)
            })
            .build()
        biometricResult = result
        val cancellation = CancellationSignal()
        biometricCancellation = cancellation
        prompt.authenticate(cancellation, mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(authenticationResult: BiometricPrompt.AuthenticationResult) {
                finishBiometric(true)
            }

            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                finishBiometric(false)
            }
        })
    }

    private fun finishBiometric(ok: Boolean) {
        biometricCancellation?.cancel()
        biometricCancellation = null
        val pending = biometricResult
        biometricResult = null
        pending?.success(ok)
    }

    private fun base64Url(bytes: ByteArray): String =
        Base64.encodeToString(bytes, Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)

    private fun createPasskey(
        requestJson: String,
        result: MethodChannel.Result,
    ) {
        if (requestJson.isBlank()) {
            result.error("passkey_failed", "Missing passkey creation options", null)
            return
        }
        try {
            val manager = CredentialManager.create(this)
            val request = CreatePublicKeyCredentialRequest(requestJson)
            manager.createCredentialAsync(
                this,
                request,
                null,
                Executor { it.run() },
                object : CredentialManagerCallback<CreateCredentialResponse, CreateCredentialException> {
                    override fun onResult(response: CreateCredentialResponse) {
                        val json = (response as? CreatePublicKeyCredentialResponse)?.registrationResponseJson
                        runOnUiThread { result.success(json?.ifEmpty { null }) }
                    }

                    override fun onError(error: CreateCredentialException) {
                        runOnUiThread { result.error("passkey_failed", error.message ?: "Passkey creation failed", null) }
                    }
                },
            )
        } catch (error: Exception) {
            result.error("passkey_failed", error.message ?: "Passkey creation failed", null)
        }
    }

    private fun getPasskeyAssertion(
        requestJson: String,
        result: MethodChannel.Result,
    ) {
        if (requestJson.isBlank()) {
            result.error("passkey_failed", "Missing passkey request options", null)
            return
        }
        try {
            val manager = CredentialManager.create(this)
            val request = GetCredentialRequest(listOf(GetPublicKeyCredentialOption(requestJson)))
            manager.getCredentialAsync(
                this,
                request,
                null,
                Executor { it.run() },
                object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                    override fun onResult(response: GetCredentialResponse) {
                        val json = (response.credential as? PublicKeyCredential)?.authenticationResponseJson
                        runOnUiThread { result.success(json?.ifEmpty { null }) }
                    }

                    override fun onError(error: GetCredentialException) {
                        runOnUiThread { result.error("passkey_failed", error.message ?: "Passkey assertion failed", null) }
                    }
                },
            )
        } catch (error: Exception) {
            result.error("passkey_failed", error.message ?: "Passkey assertion failed", null)
        }
    }

    private fun scanRecoveryQr(result: MethodChannel.Result) {
        try {
            val options = GmsBarcodeScannerOptions.Builder()
                .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
                .enableAutoZoom()
                .build()
            GmsBarcodeScanning.getClient(this, options).startScan()
                .addOnSuccessListener { barcode -> result.success(barcode.rawValue) }
                .addOnCanceledListener { result.success(null) }
                .addOnFailureListener { error ->
                    result.error("scan_failed", error.message ?: "QR scan failed", null)
                }
        } catch (error: Exception) {
            result.error("scan_failed", error.message ?: "QR scan failed", null)
        }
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

    private fun quickCapturePrefs() = getSharedPreferences(quickCapturePrefsName, Context.MODE_PRIVATE)

    private fun storeQuickCapture(payload: String) {
        quickCapturePrefs().edit().putString(quickCaptureKey, payload).commit()
    }

    private fun captureSharedContentIfNeeded(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND) return
        try {
            val type = intent.type ?: return
            if (type.startsWith("text/")) {
                val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim().orEmpty()
                if (text.isEmpty()) return
                val payload = JSONObject()
                    .put("kind", "text")
                    .put("text", text.take(maxQuickCaptureChars))
                    .toString()
                storeQuickCapture(payload)
                return
            }
            val uri = IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java) ?: return
            val originalName = sharedDisplayName(uri)
            val dir = File(filesDir, "quick_capture")
            if (!dir.exists() && !dir.mkdirs()) return
            val extension = originalName
                ?.substringAfterLast('.', "")
                ?.takeIf { it.isNotEmpty() && it.length <= 10 && it.all { c -> c.isLetterOrDigit() } }
            val target = File(
                dir,
                "share_${System.currentTimeMillis()}${if (extension != null) ".$extension" else ""}",
            )
            val input = contentResolver.openInputStream(uri) ?: return
            var copied = false
            input.use { stream ->
                target.outputStream().use { output ->
                    val buffer = ByteArray(8192)
                    var total = 0L
                    var ok = true
                    while (true) {
                        val read = stream.read(buffer)
                        if (read <= 0) break
                        total += read
                        if (total > maxQuickCaptureBytes) {
                            ok = false
                            break
                        }
                        output.write(buffer, 0, read)
                    }
                    copied = ok
                }
            }
            if (!copied) {
                target.delete()
                return
            }
            val payload = JSONObject()
                .put("kind", "file")
                .put("path", target.absolutePath)
                .put("name", originalName ?: target.name)
                .toString()
            storeQuickCapture(payload)
        } catch (_: Exception) {
            // Unreadable shares are ignored so the app never crashes.
        }
    }

    private fun sharedDisplayName(uri: Uri): String? {
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (index >= 0) {
                        val value = cursor.getString(index)?.trim()
                        if (!value.isNullOrEmpty()) return value.take(120)
                    }
                }
            }
        } catch (_: Exception) {
            // Fall back to the URI segment below.
        }
        return uri.lastPathSegment?.substringAfterLast('/')?.takeIf { it.isNotEmpty() }?.take(120)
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

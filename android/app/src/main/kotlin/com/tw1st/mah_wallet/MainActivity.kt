package com.tw1st.mah_wallet

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.tw1st.mah_wallet/native"
    private var pendingExportJson: String? = null
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingImportResult: MethodChannel.Result? = null
    private val REQ_EXPORT = 4401
    private val REQ_IMPORT = 4402

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "canAuthenticateDevice" -> {
                    val bm = BiometricManager.from(this)
                    val auth = BiometricManager.Authenticators.BIOMETRIC_WEAK or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL
                    result.success(bm.canAuthenticate(auth) == BiometricManager.BIOMETRIC_SUCCESS)
                }
                "authenticateDevice" -> {
                    val title = call.argument<String>("title") ?: "Unlock Mah Wallet"
                    val subtitle = call.argument<String>("subtitle") ?: "Use your fingerprint, face, PIN, or pattern"
                    runOnUiThread {
                        val executor = ContextCompat.getMainExecutor(this)
                        val prompt = BiometricPrompt(this, executor, object : BiometricPrompt.AuthenticationCallback() {
                            override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult) {
                                result.success(true)
                            }
                            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                                result.success(false)
                            }
                        })
                        val info = BiometricPrompt.PromptInfo.Builder()
                            .setTitle(title)
                            .setSubtitle(subtitle)
                            .setAllowedAuthenticators(
                                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                                    BiometricManager.Authenticators.DEVICE_CREDENTIAL
                            )
                            .build()
                        try {
                            prompt.authenticate(info)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                }
                "openAppSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "exportBackupJson" -> {
                    val json = call.argument<String>("json") ?: "{}"
                    pendingExportJson = json
                    pendingExportResult = result
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, "MahWallet_Backup.json")
                    }
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, REQ_EXPORT)
                }
                "importBackupJson" -> {
                    pendingImportResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, REQ_IMPORT)
                }
                "shareAppApk" -> {
                    Thread {
                        try {
                            val srcApk = File(applicationInfo.sourceDir)
                            val outApk = File(cacheDir, "MahWallet_v0.4.apk")
                            srcApk.copyTo(outApk, overwrite = true)
                            runOnUiThread {
                                val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", outApk)
                                val intent = Intent(Intent.ACTION_SEND).apply {
                                    type = "application/vnd.android.package-archive"
                                    putExtra(Intent.EXTRA_STREAM, uri)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(Intent.createChooser(intent, "Share Mah Wallet APK"))
                                result.success(true)
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.success(false) }
                        }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_EXPORT) {
            val res = pendingExportResult
            val json = pendingExportJson
            pendingExportResult = null
            pendingExportJson = null
            if (resultCode == RESULT_OK && data?.data != null && json != null) {
                try {
                    contentResolver.openOutputStream(data.data!!)?.use { out ->
                        out.write(json.toByteArray(Charsets.UTF_8))
                    }
                    res?.success(true)
                } catch (_: Exception) {
                    res?.success(false)
                }
            } else {
                res?.success(false)
            }
            return
        }
        if (requestCode == REQ_IMPORT) {
            val res = pendingImportResult
            pendingImportResult = null
            if (resultCode == RESULT_OK && data?.data != null) {
                try {
                    val content = contentResolver.openInputStream(data.data!!)?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }
                    res?.success(content)
                } catch (_: Exception) {
                    res?.success(null)
                }
            } else {
                res?.success(null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}

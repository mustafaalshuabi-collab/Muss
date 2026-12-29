package com.muss.app

import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val updateChannel = "com.muss.app/update"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isInstalledFromPlayStore" -> result.success(isInstalledFromPlayStore())
                    "canRequestPackageInstalls" -> result.success(canRequestPackageInstalls())
                    "openInstallPermissionSettings" -> {
                        openInstallPermissionSettings()
                        result.success(null)
                    }
                    "openApkInstaller" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.success(mapOf("status" to "failed"))
                        } else {
                            result.success(openApkInstaller(path))
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isInstalledFromPlayStore(): Boolean {
        val installer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.getInstallSourceInfo(packageName).installingPackageName
        } else {
            @Suppress("DEPRECATION")
            packageManager.getInstallerPackageName(packageName)
        }
        return installer == "com.android.vending"
    }

    private fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallPermissionSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName")
            )
            startActivity(intent)
        } catch (_: Exception) {
            // The user can still grant install permission manually in Settings.
        }
    }

    private fun openApkInstaller(path: String): Map<String, Any?> {
        return try {
            val updatesDir = File(filesDir, "updates").canonicalFile
            val file = File(path).canonicalFile
            if (!file.isFile || !file.exists() || !file.name.endsWith(".apk")) {
                return mapOf("status" to "failed")
            }
            if (!file.path.startsWith(updatesDir.path + File.separator)) {
                return mapOf("status" to "failed")
            }
            if (!canRequestPackageInstalls()) {
                return mapOf("status" to "permissionRequired")
            }
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.updates.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                clipData = ClipData.newRawUri("muss-update", uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            mapOf("status" to "started")
        } catch (error: Exception) {
            mapOf("status" to "failed", "message" to error.message)
        }
    }
}

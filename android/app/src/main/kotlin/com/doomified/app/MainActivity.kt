package com.doomified.app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import com.doomified.app.launcher.AppLauncher
import com.doomified.app.permissions.PermissionChecker
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL_NAME = "com.doomified.app/native"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 13+: needed for the silent "Doomified is running" notification.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val permissionChecker = PermissionChecker(applicationContext)
        val appLauncher = AppLauncher(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> result.success(permissionChecker.statusMap())
                    "openUsageAccessSettings" -> result.success(permissionChecker.openUsageAccessSettings())
                    "openAccessibilitySettings" -> result.success(permissionChecker.openAccessibilitySettings())
                    "openAppInfoSettings" -> result.success(permissionChecker.openAppInfoSettings())
                    "getInstalledApps" -> result.success(appLauncher.getInstalledApps())
                    "launchApp" -> {
                        val pkg = call.argument<String>("packageName")
                        if (pkg.isNullOrBlank()) {
                            result.success(
                                mapOf("launched" to false, "error" to "Missing package name."),
                            )
                        } else {
                            result.success(appLauncher.launchApp(pkg))
                        }
                    }
                    "getDatabasePath" -> {
                        result.success(File(applicationContext.filesDir, "doomscroll_tracker.db").absolutePath)
                    }
                    "getDefaultBackupPath" -> {
                        result.success(File(applicationContext.filesDir, "doomscroll_backup.json").absolutePath)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

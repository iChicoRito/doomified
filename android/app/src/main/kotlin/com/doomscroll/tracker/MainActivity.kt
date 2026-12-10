package com.doomscroll.tracker

import com.doomscroll.tracker.permissions.PermissionChecker
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL_NAME = "com.doomscroll.tracker/native"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val permissionChecker = PermissionChecker(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> result.success(permissionChecker.statusMap())
                    "openUsageAccessSettings" -> result.success(permissionChecker.openUsageAccessSettings())
                    "openAccessibilitySettings" -> result.success(permissionChecker.openAccessibilitySettings())
                    "openAppInfoSettings" -> result.success(permissionChecker.openAppInfoSettings())
                    else -> result.notImplemented()
                }
            }
    }
}

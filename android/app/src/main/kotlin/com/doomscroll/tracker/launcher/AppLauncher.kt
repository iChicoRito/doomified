package com.doomscroll.tracker.launcher

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.SystemClock
import uniffi.doomscroll_core.recordLaunchOrigin
import java.io.ByteArrayOutputStream

class AppLauncher(private val context: Context) {

    data class SupportedApp(
        val canonicalPackage: String,
        val candidatePackages: List<String>,
        val displayName: String,
    )

    companion object {
        private const val ICON_SIZE_PX = 96

        val SUPPORTED_APPS = listOf(
            SupportedApp(
                canonicalPackage = "com.zhiliaoapp.musically",
                candidatePackages = listOf(
                    "com.zhiliaoapp.musically",
                    "com.ss.android.ugc.trill",
                ),
                displayName = "TikTok",
            ),
            SupportedApp(
                canonicalPackage = "com.instagram.android",
                candidatePackages = listOf("com.instagram.android"),
                displayName = "Instagram",
            ),
            SupportedApp(
                canonicalPackage = "com.facebook.katana",
                candidatePackages = listOf("com.facebook.katana"),
                displayName = "Facebook",
            ),
        )
    }

    fun getInstalledApps(): List<Map<String, Any?>> {
        val pm = context.packageManager
        return SUPPORTED_APPS.map { app ->
            val resolvedPkg = app.candidatePackages.firstOrNull { pkg ->
                pm.getLaunchIntentForPackage(pkg) != null
            }
            val iconBytes = if (resolvedPkg != null) {
                runCatching {
                    drawableToPngBytes(pm.getApplicationIcon(resolvedPkg))
                }.getOrNull()
            } else {
                null
            }
            mapOf(
                "packageName" to app.canonicalPackage,
                "resolvedPackageName" to resolvedPkg,
                "displayName" to app.displayName,
                "installed" to (resolvedPkg != null),
                "iconBytes" to iconBytes,
            )
        }
    }

    fun launchApp(packageName: String): Map<String, Any?> {
        val pm = context.packageManager
        val app = SUPPORTED_APPS.firstOrNull {
            it.canonicalPackage == packageName || it.candidatePackages.contains(packageName)
        }
        val candidates = app?.candidatePackages ?: listOf(packageName)
        val resolvedPkg = candidates.firstOrNull { pm.getLaunchIntentForPackage(it) != null }
            ?: return mapOf(
                "launched" to false,
                "error" to "${app?.displayName ?: packageName} is not installed on this device.",
            )

        val intent = pm.getLaunchIntentForPackage(resolvedPkg)
            ?: return mapOf(
                "launched" to false,
                "error" to "Unable to resolve launch intent for ${app?.displayName ?: resolvedPkg}.",
            )

        return try {
            runCatching {
                recordLaunchOrigin(resolvedPkg, true, SystemClock.elapsedRealtime())
            }
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            mapOf("launched" to true, "error" to null)
        } catch (e: Exception) {
            mapOf(
                "launched" to false,
                "error" to (e.message ?: "Failed to launch ${app?.displayName ?: resolvedPkg}."),
            )
        }
    }

    private fun drawableToPngBytes(drawable: Drawable): ByteArray {
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, ICON_SIZE_PX, ICON_SIZE_PX, true)
        } else {
            val bmp = Bitmap.createBitmap(ICON_SIZE_PX, ICON_SIZE_PX, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        return out.toByteArray()
    }
}

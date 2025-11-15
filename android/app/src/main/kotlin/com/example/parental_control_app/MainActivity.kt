package com.example.parental_control_app

import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "child_tracking"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkUsageStatsPermission" -> {
                    result.success(checkUsageStatsPermission())
                }
                "requestUsageStatsPermission" -> {
                    requestUsageStatsPermission()
                    result.success(true)
                }
                "startUrlTracking" -> {
                    startUrlTracking()
                    result.success(true)
                }
                "startAppUsageTracking" -> {
                    startAppUsageTracking()
                    result.success(true)
                }
                "stopAllTracking" -> {
                    stopAllTracking()
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun checkUsageStatsPermission(): Boolean {
        val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val time = System.currentTimeMillis()
        val stats = usageStatsManager.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY,
            time - 1000 * 60 * 60 * 24,
            time
        )
        return stats != null && stats.isNotEmpty()
    }

    private fun requestUsageStatsPermission() {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
        startActivity(intent)
    }

    private fun startUrlTracking() {
        // Start accessibility service for URL tracking
        val intent = Intent(this, UrlAccessibilityService::class.java)
        startService(intent)
    }

    private fun startAppUsageTracking() {
        // Start app usage monitoring
        // This will be handled by the accessibility service
    }

    private fun stopAllTracking() {
        // Stop all tracking services
        val intent = Intent(this, UrlAccessibilityService::class.java)
        stopService(intent)
    }
}

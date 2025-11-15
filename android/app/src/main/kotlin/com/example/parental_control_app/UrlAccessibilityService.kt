package com.example.parental_control_app

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.util.*

class UrlAccessibilityService : AccessibilityService() {
    private var methodChannel: MethodChannel? = null
    private var usageStatsManager: UsageStatsManager? = null
    private var lastAppPackage: String? = null
    private var appStartTime: Long = 0

    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d("UrlAccessibilityService", "Service connected")
        
        // Setup method channel
        setupMethodChannel()
        
        // Initialize usage stats manager
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        
        // Configure service info
        val info = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or 
                        AccessibilityEvent.TYPE_VIEW_CLICKED or
                        AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS or
                   AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS
            notificationTimeout = 0
        }
        serviceInfo = info
    }

    private fun setupMethodChannel() {
        try {
            val flutterEngine = FlutterEngineCache.getInstance().get("main")
            if (flutterEngine != null) {
                methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "child_tracking")
            }
        } catch (e: Exception) {
            Log.e("UrlAccessibilityService", "Error setting up method channel: $e")
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event?.let { handleAccessibilityEvent(it) }
    }

    private fun handleAccessibilityEvent(event: AccessibilityEvent) {
        when (event.eventType) {
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                handleWindowStateChanged(event)
            }
            AccessibilityEvent.TYPE_VIEW_CLICKED -> {
                handleViewClicked(event)
            }
            AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED -> {
                handleTextChanged(event)
            }
        }
    }

    private fun handleWindowStateChanged(event: AccessibilityEvent) {
        val packageName = event.packageName?.toString()
        val className = event.className?.toString()
        
        if (packageName != null && packageName != lastAppPackage) {
            // App switched
            if (lastAppPackage != null) {
                // Record previous app usage
                recordAppUsage(lastAppPackage!!, System.currentTimeMillis() - appStartTime)
            }
            
            // Start tracking new app
            lastAppPackage = packageName
            appStartTime = System.currentTimeMillis()
            
            Log.d("UrlAccessibilityService", "App switched to: $packageName")
            
            // Send app launch event to Flutter
            sendAppLaunchEvent(packageName, className)
        }
    }

    private fun handleViewClicked(event: AccessibilityEvent) {
        // Handle URL clicks and other interactions
        val nodeInfo = event.source
        if (nodeInfo != null) {
            checkForUrlClick(nodeInfo)
        }
    }

    private fun handleTextChanged(event: AccessibilityEvent) {
        // Handle text input for URL detection
        val text = event.text?.toString()
        if (text != null && isUrl(text)) {
            Log.d("UrlAccessibilityService", "URL detected: $text")
            sendUrlVisitedEvent(text, "Unknown", event.packageName?.toString())
        }
    }

    private fun checkForUrlClick(nodeInfo: AccessibilityNodeInfo) {
        // Check if the clicked element contains a URL
        val text = nodeInfo.text?.toString()
        val contentDescription = nodeInfo.contentDescription?.toString()
        
        if (text != null && isUrl(text)) {
            sendUrlVisitedEvent(text, "Click", nodeInfo.packageName?.toString())
        } else if (contentDescription != null && isUrl(contentDescription)) {
            sendUrlVisitedEvent(contentDescription, "Click", nodeInfo.packageName?.toString())
        }
        
        // Recursively check child nodes
        for (i in 0 until nodeInfo.childCount) {
            val child = nodeInfo.getChild(i)
            if (child != null) {
                checkForUrlClick(child)
                child.recycle()
            }
        }
    }

    private fun isUrl(text: String): Boolean {
        return text.contains("http://") || text.contains("https://") || 
               text.contains("www.") || text.contains(".com") || 
               text.contains(".org") || text.contains(".net")
    }

    private fun recordAppUsage(packageName: String, duration: Long) {
        Log.d("UrlAccessibilityService", "App usage: $packageName for ${duration}ms")
        
        // Send app usage data to Flutter
        methodChannel?.invokeMethod("onAppUsageUpdated", mapOf(
            "packageName" to packageName,
            "usageDuration" to duration,
            "launchCount" to 1,
            "lastUsed" to System.currentTimeMillis()
        ))
    }

    private fun sendAppLaunchEvent(packageName: String, className: String?) {
        methodChannel?.invokeMethod("onAppLaunched", mapOf(
            "packageName" to packageName,
            "className" to className,
            "timestamp" to System.currentTimeMillis()
        ))
    }

    private fun sendUrlVisitedEvent(url: String, source: String, packageName: String?) {
        methodChannel?.invokeMethod("onUrlVisited", mapOf(
            "url" to url,
            "title" to "Unknown",
            "packageName" to (packageName ?: "Unknown"),
            "browserName" to getBrowserName(packageName),
            "source" to source,
            "timestamp" to System.currentTimeMillis()
        ))
    }

    private fun getBrowserName(packageName: String?): String {
        return when (packageName) {
            "com.android.chrome" -> "Chrome"
            "org.mozilla.firefox" -> "Firefox"
            "com.microsoft.emmx" -> "Edge"
            "com.opera.browser" -> "Opera"
            "com.sec.android.app.sbrowser" -> "Samsung Browser"
            else -> "Unknown Browser"
        }
    }

    override fun onInterrupt() {
        Log.d("UrlAccessibilityService", "Service interrupted")
    }

    override fun onDestroy() {
        super.onDestroy()
        Log.d("UrlAccessibilityService", "Service destroyed")
    }
}

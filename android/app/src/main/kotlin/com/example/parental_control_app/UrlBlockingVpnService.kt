package com.example.parental_control_app

import android.content.Intent
import android.net.VpnService
import android.util.Log

class UrlBlockingVpnService : VpnService() {
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d("UrlBlockingVpnService", "VPN service started")
        return START_STICKY
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d("UrlBlockingVpnService", "VPN service destroyed")
    }
}

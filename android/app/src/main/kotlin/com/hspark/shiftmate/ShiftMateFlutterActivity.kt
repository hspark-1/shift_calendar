package com.hspark.shiftmate

import android.content.Intent
import android.util.DisplayMetrics
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

open class ShiftMateFlutterActivity : FlutterActivity() {
    private var display_channel: MethodChannel? = null
    private var invitation_channel: MethodChannel? = null
    private var pending_invitation: String? = null

    override fun configureFlutterEngine(flutter_engine: FlutterEngine) {
        super.configureFlutterEngine(flutter_engine)
        display_channel = MethodChannel(
            flutter_engine.dartExecutor.binaryMessenger,
            "shiftmate/display_metrics",
        ).apply {
            setMethodCallHandler { call, result ->
                if (call.method == "getDisplayMetrics") {
                    val reference_density =
                        DisplayMetrics.DENSITY_DEVICE_STABLE.toDouble() / DisplayMetrics.DENSITY_DEFAULT
                    result.success(mapOf("reference_density" to reference_density))
                } else {
                    result.notImplemented()
                }
            }
        }
        invitation_channel = MethodChannel(
            flutter_engine.dartExecutor.binaryMessenger,
            "shiftmate/invitation_links",
        ).apply {
            setMethodCallHandler { call, result ->
                if (call.method == "takeLink") {
                    val pending = pending_invitation
                    pending_invitation = null
                    result.success(pending)
                } else {
                    result.notImplemented()
                }
            }
        }
        receiveInvitation(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receiveInvitation(intent)
    }

    private fun receiveInvitation(intent: Intent?) {
        if (intent?.action != Intent.ACTION_VIEW ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return

        val uri = intent.data ?: return
        val scheme = uri.scheme ?: return
        val https_invitation = scheme == "https" && uri.host == "www.shiftmate.co.kr" &&
            uri.encodedPath?.startsWith("/invite/") == true
        val kakao_invitation = scheme.startsWith("kakao") && uri.host == "kakaolink"
        if (https_invitation || kakao_invitation) {
            pending_invitation = intent.dataString
            invitation_channel?.invokeMethod("linkAvailable", null)
        }
    }

    override fun cleanUpFlutterEngine(flutter_engine: FlutterEngine) {
        display_channel?.setMethodCallHandler(null)
        display_channel = null
        invitation_channel?.setMethodCallHandler(null)
        invitation_channel = null
        super.cleanUpFlutterEngine(flutter_engine)
    }
}

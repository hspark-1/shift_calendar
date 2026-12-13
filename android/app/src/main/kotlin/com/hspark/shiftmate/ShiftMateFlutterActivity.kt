package com.hspark.shiftmate

import android.util.DisplayMetrics
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

open class ShiftMateFlutterActivity : FlutterActivity() {
    private var display_channel: MethodChannel? = null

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
    }

    override fun cleanUpFlutterEngine(flutter_engine: FlutterEngine) {
        display_channel?.setMethodCallHandler(null)
        display_channel = null
        super.cleanUpFlutterEngine(flutter_engine)
    }
}

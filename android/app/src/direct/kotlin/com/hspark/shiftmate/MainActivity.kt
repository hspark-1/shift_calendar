package com.hspark.shiftmate

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var apk_installer: ApkUpdateInstaller? = null

    override fun configureFlutterEngine(flutter_engine: FlutterEngine) {
        super.configureFlutterEngine(flutter_engine)
        apk_installer = ApkUpdateInstaller(this, flutter_engine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutter_engine: FlutterEngine) {
        apk_installer?.close()
        apk_installer = null
        super.cleanUpFlutterEngine(flutter_engine)
    }
}

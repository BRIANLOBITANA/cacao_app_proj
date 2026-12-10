package com.example.cacao_app_prototype

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cacao_app/timezone")
            .setMethodCallHandler { call, result ->
                if (call.method == "getLocalTimezone") result.success(TimeZone.getDefault().id)
                else result.notImplemented()
            }
    }
}

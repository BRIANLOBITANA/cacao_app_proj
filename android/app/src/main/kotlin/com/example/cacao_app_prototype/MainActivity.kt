package com.example.cacao_app_prototype

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone
import android.os.Bundle
import android.view.WindowManager
import android.os.SystemClock
import android.provider.Settings
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cacao_app/timezone")
            .setMethodCallHandler { call, result ->
                if (call.method == "getLocalTimezone") result.success(TimeZone.getDefault().id)
                else result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cacao_app/clock")
            .setMethodCallHandler { call, result ->
                if (call.method == "checkpoint") result.success(mapOf(
                    "bootCount" to Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, -1),
                    "elapsedSeconds" to SystemClock.elapsedRealtime() / 1000
                )) else result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cacao_app/restart")
            .setMethodCallHandler { call, result ->
                if (call.method != "restart") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val launch = packageManager.getLaunchIntentForPackage(packageName)
                if (launch == null) {
                    result.error("unavailable", "Could not restart the app", null)
                    return@setMethodCallHandler
                }
                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
                val pending = PendingIntent.getActivity(this, 417, launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                alarm.set(AlarmManager.ELAPSED_REALTIME_WAKEUP, SystemClock.elapsedRealtime() + 500, pending)
                result.success(null)
                finishAffinity()
                android.os.Process.killProcess(android.os.Process.myPid())
            }
    }
}

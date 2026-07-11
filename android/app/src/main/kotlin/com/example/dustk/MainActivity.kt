package com.example.dustk

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "dustk/home_widget_pin",
    ).setMethodCallHandler { call, result ->
      when (call.method) {
        "requestPinWidget" -> result.success(requestPinWidget())
        else -> result.notImplemented()
      }
    }
  }

  private fun requestPinWidget(): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
      return false
    }

    val appWidgetManager = getSystemService(AppWidgetManager::class.java)
    if (!appWidgetManager.isRequestPinAppWidgetSupported) {
      return false
    }

    val provider = ComponentName(this, DustkHomeWidgetProvider::class.java)
    return appWidgetManager.requestPinAppWidget(provider, null, null)
  }
}

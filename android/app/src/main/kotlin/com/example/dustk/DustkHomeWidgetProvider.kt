package com.example.dustk

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class DustkHomeWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(
    context: Context,
    appWidgetManager: AppWidgetManager,
    appWidgetIds: IntArray,
    widgetData: SharedPreferences,
  ) {
    appWidgetIds.forEach { widgetId ->
      updateWidget(context, appWidgetManager, widgetId, widgetData)
    }
  }

  override fun onAppWidgetOptionsChanged(
    context: Context,
    appWidgetManager: AppWidgetManager,
    appWidgetId: Int,
    newOptions: Bundle,
  ) {
    super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
    updateWidget(
      context,
      appWidgetManager,
      appWidgetId,
      HomeWidgetPlugin.getData(context),
      newOptions,
    )
  }

  private fun updateWidget(
    context: Context,
    appWidgetManager: AppWidgetManager,
    widgetId: Int,
    widgetData: SharedPreferences,
    widgetOptions: Bundle? = null,
  ) {
    val options = widgetOptions ?: appWidgetManager.getAppWidgetOptions(widgetId)
    val isCompact = isCompactSize(options)
    if (context.isDebuggable()) {
      val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
      val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
      val maxWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
      val maxHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
      Log.d(
        "DustkWidget",
        "widgetId=$widgetId minWidth=$minWidth minHeight=$minHeight " +
          "maxWidth=$maxWidth maxHeight=$maxHeight compact=$isCompact",
      )
    }
    val layout = if (isCompact) {
      R.layout.dustk_home_widget_compact
    } else {
      R.layout.dustk_home_widget
    }
    val accent = widgetData.color("accentColor", 0xFF7CFF5B.toInt())
    val stationName = widgetData.getString("stationName", null) ?: "DUSTK"
    val pm10 = widgetData.getString("pm10", null) ?: "--"
    val pm25 = widgetData.getString("pm25", null) ?: "--"
    val updatedAt = widgetData.getString("updatedAt", null) ?: "SYNC_WAIT"

    val views = RemoteViews(context.packageName, layout)
    val launchIntent = HomeWidgetLaunchIntent.getActivity(
      context,
      MainActivity::class.java,
    )

    views.setOnClickPendingIntent(R.id.dustk_widget_container, launchIntent)
    val chipBackground = chipBackgroundFor(accent, isCompact)
    views.setInt(R.id.dustk_widget_pm10_chip, "setBackgroundResource", chipBackground)
    views.setInt(R.id.dustk_widget_pm25_chip, "setBackgroundResource", chipBackground)
    views.setTextColor(R.id.dustk_widget_pm10_value, accent)
    views.setTextColor(R.id.dustk_widget_pm25_value, accent)
    views.setTextViewText(R.id.dustk_widget_pm10_value, pm10)
    views.setTextViewText(R.id.dustk_widget_pm25_value, pm25)

    if (!isCompact) {
      views.setTextViewText(R.id.dustk_widget_station, stationName)
      views.setTextViewText(R.id.dustk_widget_update, compactUpdatedAt(updatedAt))
    }

    appWidgetManager.updateAppWidget(widgetId, views)
  }

  private fun SharedPreferences.color(key: String, fallback: Int): Int {
    return when (val value = all[key]) {
      is Int -> value
      is Long -> value.toInt()
      is String -> value.toLongOrNull()?.toInt() ?: fallback
      else -> fallback
    }
  }

  private fun Context.isDebuggable(): Boolean {
    return (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
  }

  private fun compactUpdatedAt(value: String): String {
    return if (value.length >= 16 && value[4] == '-' && value[7] == '-') {
      value.substring(5, 16)
    } else {
      value
    }
  }

  private fun isCompactSize(options: Bundle): Boolean {
    val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
    val maxWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
    val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
    val maxHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
    val width = when {
      minWidth > 0 -> minWidth
      maxWidth > 0 -> maxWidth
      else -> return false
    }
    val height = when {
      minHeight > 0 -> minHeight
      maxHeight > 0 -> maxHeight
      else -> 0
    }
    val aspectRatio = if (height > 0) width.toFloat() / height.toFloat() else null
    return width < 145 || (aspectRatio != null && aspectRatio <= 2.25f)
  }

  private fun chipBackgroundFor(accent: Int, isCompact: Boolean): Int {
    return when (accent and 0x00FFFFFF) {
      0x57C7FF -> if (isCompact) R.drawable.dustk_widget_chip_compact_clear else R.drawable.dustk_widget_chip_clear
      0x7CFF5B -> if (isCompact) R.drawable.dustk_widget_chip_compact_normal else R.drawable.dustk_widget_chip_normal
      0xFF9B42 -> if (isCompact) R.drawable.dustk_widget_chip_compact_bad else R.drawable.dustk_widget_chip_bad
      0xFF4A3D -> if (isCompact) R.drawable.dustk_widget_chip_compact_critical else R.drawable.dustk_widget_chip_critical
      0xD5DDD2 -> if (isCompact) R.drawable.dustk_widget_chip_compact_sensor_error else R.drawable.dustk_widget_chip_sensor_error
      else -> if (isCompact) R.drawable.dustk_widget_chip_compact_background else R.drawable.dustk_widget_chip_background
    }
  }
}

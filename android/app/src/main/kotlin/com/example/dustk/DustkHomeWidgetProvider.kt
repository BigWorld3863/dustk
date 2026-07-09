package com.example.dustk

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class DustkHomeWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(
    context: Context,
    appWidgetManager: AppWidgetManager,
    appWidgetIds: IntArray,
    widgetData: SharedPreferences,
  ) {
    appWidgetIds.forEach { widgetId ->
      val accent = widgetData.color("accentColor", 0xFF7CFF5B.toInt())
      val stationName = widgetData.getString("stationName", null) ?: "DUSTK"
      val locationLabel = widgetData.getString("locationLabel", null) ?: "GPS WAIT"
      val kernelState = widgetData.getString("kernelState", null) ?: "BOOT_WAIT"
      val sensorLabel = widgetData.getString("sensorLabel", null) ?: "대기중"
      val pm10 = widgetData.getString("pm10", null) ?: "--"
      val pm25 = widgetData.getString("pm25", null) ?: "--"
      val updatedAt = widgetData.getString("updatedAt", null) ?: "SYNC_WAIT"
      val syncStatus = widgetData.getString("syncStatus", null) ?: "SYNC_WAIT"

      val views = RemoteViews(context.packageName, R.layout.dustk_home_widget)
      val launchIntent = HomeWidgetLaunchIntent.getActivity(
        context,
        MainActivity::class.java,
      )

      views.setOnClickPendingIntent(R.id.dustk_widget_container, launchIntent)
      views.setInt(R.id.dustk_widget_status_bar, "setBackgroundColor", accent)
      views.setTextColor(R.id.dustk_widget_title, accent)
      views.setTextColor(R.id.dustk_widget_state, accent)
      views.setTextColor(R.id.dustk_widget_pm10_value, accent)
      views.setTextColor(R.id.dustk_widget_pm25_value, accent)
      views.setTextColor(R.id.dustk_widget_update, accent)
      views.setTextColor(R.id.dustk_widget_sync, accent)

      views.setTextViewText(R.id.dustk_widget_station, stationName)
      views.setTextViewText(R.id.dustk_widget_location, locationLabel)
      views.setTextViewText(R.id.dustk_widget_state, kernelState)
      views.setTextViewText(R.id.dustk_widget_sensor, sensorLabel)
      views.setTextViewText(R.id.dustk_widget_pm10_value, pm10)
      views.setTextViewText(R.id.dustk_widget_pm25_value, pm25)
      views.setTextViewText(R.id.dustk_widget_update, "UPDATE $updatedAt")
      views.setTextViewText(R.id.dustk_widget_sync, syncStatus)

      appWidgetManager.updateAppWidget(widgetId, views)
    }
  }

  private fun SharedPreferences.color(key: String, fallback: Int): Int {
    return when (val value = all[key]) {
      is Int -> value
      is Long -> value.toInt()
      is String -> value.toLongOrNull()?.toInt() ?: fallback
      else -> fallback
    }
  }
}

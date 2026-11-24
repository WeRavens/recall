package com.recall.app.recall

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

class RecallHomeWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "recall_widget_prefs"
        const val KEY_DUE_COUNT = "due_count"
        const val KEY_STREAK_DAYS = "streak_days"
        const val KEY_TOTAL_CARDS = "total_cards"

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, RecallHomeWidgetProvider::class.java)
            val appWidgetIds = manager.getAppWidgetIds(componentName)
            for (appWidgetId in appWidgetIds) {
                updateAppWidget(context, manager, appWidgetId)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val dueCount = prefs.getInt(KEY_DUE_COUNT, 0)
            val streakDays = prefs.getInt(KEY_STREAK_DAYS, 0)
            val totalCards = prefs.getInt(KEY_TOTAL_CARDS, 0)

            val views = RemoteViews(context.packageName, R.layout.recall_home_widget)
            views.setTextViewText(R.id.widget_streak, "$streakDays Hari")
            views.setTextViewText(R.id.widget_due_count, "$dueCount Kartu Due")
            views.setTextViewText(
                R.id.widget_subtitle,
                if (dueCount > 0) "Total $totalCards kartu • Ketuk untuk review"
                else "Semua beres! Total $totalCards kartu",
            )

            val intent = Intent(context, MainActivity::class.java)
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getActivity(context, 0, intent, flags)
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

package com.example.wordbloom

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class WordBloomWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->

            val views = RemoteViews(
                context.packageName,
                R.layout.wordbloom_widget
            )

            val word = widgetData.getString(
                "daily_word",
                "Welcome to WordBloom"
            )

            val details = widgetData.getString(
                "daily_word_details",
                "Grow your vocabulary"
            )

            val definition = widgetData.getString(
                "daily_word_definition",
                "Open WordBloom to discover your word."
            )

            views.setTextViewText(R.id.widget_word, word)
            views.setTextViewText(R.id.widget_word_details, details)
            views.setTextViewText(R.id.widget_definition, definition)

            val intent = Intent(context, MainActivity::class.java)

            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

            views.setOnClickPendingIntent(
                R.id.widget_root,
                pendingIntent
            )

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
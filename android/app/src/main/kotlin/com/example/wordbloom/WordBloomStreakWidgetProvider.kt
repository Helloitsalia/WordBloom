
package com.example.wordbloom

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class WordBloomStreakWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->

            val views = RemoteViews(
                context.packageName,
                R.layout.wordbloom_streak_widget
            )

            val streak = widgetData.getInt(
                "streak_count",
                0
            )

            val practicedToday = widgetData.getBoolean(
                "streak_practiced_today",
                false
            )

            val todayIndex = widgetData.getInt(
                "streak_today_index",
                -1
            )

            val weeklyActivity = widgetData.getString(
                "streak_weekly_activity",
                "0000000"
            ) ?: "0000000"

            val message = when {
                streak == 0 -> "A fresh start."
                practicedToday -> "You're on fire!"
                else -> "Keep your spark alive."
            }

            views.setTextViewText(
                R.id.streak_count,
                streak.toString()
            )

            views.setTextViewText(
                R.id.streak_title,
                if (streak == 1) "Day streak!" else "Days streak!"
            )

            views.setTextViewText(
                R.id.streak_message,
                message
            )

            val dayViews = intArrayOf(
                R.id.streak_monday,
                R.id.streak_tuesday,
                R.id.streak_wednesday,
                R.id.streak_thursday,
                R.id.streak_friday,
                R.id.streak_saturday,
                R.id.streak_sunday
            )

            val labels = arrayOf(
                "M", "T", "W", "T", "F", "S", "S"
            )

            dayViews.forEachIndexed { index, viewId ->

                val active =
                    weeklyActivity.getOrNull(index) == '1'

                val background = when {
                    active && index == todayIndex ->
                        R.drawable.widget_streak_day_today

                    active ->
                        R.drawable.widget_streak_day_active

                    else ->
                        R.drawable.widget_streak_day_inactive
                }

                views.setInt(
                    viewId,
                    "setBackgroundResource",
                    background
                )

                views.setTextViewText(
                    viewId,
                    if (active) "\u2713" else labels[index]
                )

                views.setTextColor(
                    viewId,
                    if (active) Color.WHITE
                    else Color.parseColor("#C53649")
                )

                views.setContentDescription(
                    viewId,
                    "${labels[index]}: " +
                        if (active) "Practiced" else "Not practiced"
                )
            }

            val intent = Intent(
                context,
                MainActivity::class.java
            )

            val pendingIntent = PendingIntent.getActivity(
                context,
                1,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

            views.setOnClickPendingIntent(
                R.id.streak_root,
                pendingIntent
            )

            appWidgetManager.updateAppWidget(
                widgetId,
                views
            )
        }
    }
}

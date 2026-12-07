package com.example.wordbloom

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import kotlin.math.roundToInt

class WordBloomGardenWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val milestones = listOf(
            20, 50, 100, 250, 500, 750, 1000
        )

        val plantedCount = widgetData.getInt(
            "garden_planted_count",
            0
        ).coerceAtLeast(0)

        val theme = widgetData.getString(
            "garden_widget_theme",
            "desert_bloom"
        )

        val goal = milestones.firstOrNull {
            it > plantedCount
        } ?: 1000

        val previousGoal = milestones.lastOrNull {
            it < goal
        } ?: 0

        val progress = if (plantedCount >= 1000) {
            100
        } else {
            (
                (plantedCount - previousGoal).toDouble() /
                    (goal - previousGoal) * 100
            ).roundToInt().coerceIn(0, 100)
        }

        val milestoneMessage = if (plantedCount >= 1000) {
            "Your garden is in full bloom!"
        } else {
            "${goal - plantedCount} more to $goal"
        }

        val layoutResource = if (
            theme == "blossom_cactus"
        ) {
            R.layout.wordbloom_garden_blossom_widget
        } else {
            R.layout.wordbloom_garden_widget
        }

        appWidgetIds.forEach { widgetId ->

            val views = RemoteViews(
                context.packageName,
                layoutResource
            )

            views.setTextViewText(
                R.id.garden_widget_count,
                plantedCount.toString()
            )

            views.setTextViewText(
                R.id.garden_widget_title,
                if (plantedCount == 1) {
                    "Word planted"
                } else {
                    "Words planted"
                }
            )

            views.setProgressBar(
                R.id.garden_widget_progress,
                100,
                progress,
                false
            )

            views.setTextViewText(
                R.id.garden_widget_milestone,
                milestoneMessage
            )

            val intent = Intent(
                context,
                MainActivity::class.java
            )

            val pendingIntent = PendingIntent.getActivity(
                context,
                2,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

            views.setOnClickPendingIntent(
                R.id.garden_widget_root,
                pendingIntent
            )

            appWidgetManager.updateAppWidget(
                widgetId,
                views
            )
        }
    }
}

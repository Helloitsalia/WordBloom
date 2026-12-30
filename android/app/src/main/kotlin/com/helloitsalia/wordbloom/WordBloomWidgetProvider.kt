
package com.helloitsalia.wordbloom

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

open class WordBloomWidgetProvider : HomeWidgetProvider() {

    protected open val widgetLayout: Int
        get() = R.layout.wordbloom_widget

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->

            val views = RemoteViews(
                context.packageName,
                widgetLayout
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

            val background = widgetData.getInt(
                "widget_background",
                0xFFDCE7D6.toInt()
            )

            val foreground = widgetData.getInt(
                "widget_foreground",
                0xFF365A48.toInt()
            )

            val accent = widgetData.getInt(
                "widget_accent",
                0xFF70896A.toInt()
            )

            val backgroundResource = when (background) {
                0xFFDCE7D6.toInt() -> R.drawable.widget_original_bloom
                0xFF302820.toInt() -> R.drawable.widget_dark_academia
                0xFFF3DFE5.toInt() -> R.drawable.widget_cherry_blossom
                0xFF202B3B.toInt() -> R.drawable.widget_midnight_library
                0xFFEDE1C8.toInt() -> R.drawable.widget_vintage_paper
                0xFFF1F1EF.toInt() -> R.drawable.widget_minimalist
                0xFF29234D.toInt() -> R.drawable.widget_starry_night
                0xFFFFDBA5.toInt() -> R.drawable.widget_honey_bear
                0xFFC8DFCF.toInt() -> R.drawable.widget_little_owl
                0xFFDFD0FA.toInt() -> R.drawable.widget_dragon_tales
                0xFFF8D5E4.toInt() -> R.drawable.widget_flower_field
                0xFFBCDDF8.toInt() -> R.drawable.widget_cosmic_candy
                else -> R.drawable.widget_original_bloom
            }

            val decorationResource = when (background) {
                0xFF29234D.toInt() -> R.drawable.widget_decor_starry_night
                0xFFFFDBA5.toInt() -> R.drawable.widget_decor_honey_bear
                0xFFC8DFCF.toInt() -> R.drawable.widget_decor_little_owl
                0xFFDFD0FA.toInt() -> R.drawable.widget_decor_dragon_tales
                0xFFF8D5E4.toInt() -> R.drawable.widget_decor_flower_field
                0xFFBCDDF8.toInt() -> R.drawable.widget_decor_cosmic_candy
                else -> null
            }

            views.setInt(
                R.id.widget_root,
                "setBackgroundResource",
                backgroundResource
            )

            if (decorationResource != null) {
                views.setImageViewResource(
                    R.id.widget_decoration,
                    decorationResource
                )

                views.setViewVisibility(
                    R.id.widget_decoration,
                    View.VISIBLE
                )
            } else {
                views.setViewVisibility(
                    R.id.widget_decoration,
                    View.GONE
                )
            }

            views.setTextViewText(R.id.widget_word, word)
            views.setTextViewText(R.id.widget_word_details, details)
            views.setTextViewText(R.id.widget_definition, definition)

            views.setTextColor(R.id.widget_brand, accent)
            views.setTextColor(R.id.widget_word, foreground)
            views.setTextColor(R.id.widget_word_details, foreground)
            views.setTextColor(R.id.widget_definition, foreground)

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

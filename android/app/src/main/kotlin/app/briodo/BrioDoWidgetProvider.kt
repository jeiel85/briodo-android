package app.briodo

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import org.json.JSONException
import org.json.JSONObject

/**
 * 오늘 날짜와 남은 할 일. 누르면 앱이 열리고, + 는 입력창을 바로 연다.
 *
 * 내용은 Flutter의 services/home_widget_service.dart가 날짜별로 넘겨 둔다. 여기서는 그날 것을 골라 그린다.
 */
class BrioDoWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, render(context, appWidgetManager.getAppWidgetOptions(id), widgetData))
        }
    }

    /** 크기를 바꾸면 보이는 줄 수가 달라진다. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        appWidgetManager.updateAppWidget(
            appWidgetId,
            render(context, newOptions, HomeWidgetPlugin.getData(context)),
        )
    }

    private fun render(context: Context, options: Bundle, prefs: SharedPreferences): RemoteViews {
        val data = try {
            JSONObject(prefs.getString("widget.v3", null) ?: "{}")
        } catch (_: JSONException) {
            JSONObject()
        }
        val now = Date()
        val key = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
        val locale = data.optString("locale").takeIf { it.isNotEmpty() }?.let(Locale::forLanguageTag)
            ?: Locale.getDefault()
        val day = data.optJSONObject("days")?.optJSONObject(key)
        val items = day?.optJSONArray("items")
        val count = day?.optInt("count") ?: 0

        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
        val fits = ((height - 66) / 25).coerceIn(0, ROWS.size)
        val total = items?.length() ?: 0
        // 다 보이지 않으면 마지막 줄 자리에 남은 수를 적는다.
        val shown = if (count <= fits) total else (fits - 1).coerceIn(0, total)

        return RemoteViews(context.packageName, R.layout.briodo_widget_layout).apply {
            setTextViewText(R.id.widget_day, SimpleDateFormat("d", locale).format(now))
            setTextViewText(R.id.widget_weekday, SimpleDateFormat("EEEE", locale).format(now))
            ROWS.forEachIndexed { i, (row, text, time) ->
                if (i < shown && items != null) {
                    val item = items.getJSONArray(i)
                    setViewVisibility(row, View.VISIBLE)
                    setTextViewText(time, item.getString(0))
                    setTextViewText(text, item.getString(1))
                } else {
                    setViewVisibility(row, View.GONE)
                }
            }
            val rest = count - shown
            setTextViewText(
                R.id.widget_more,
                when {
                    count == 0 -> data.optString("empty")
                    rest > 0 -> "+$rest"
                    else -> ""
                },
            )
            setViewVisibility(R.id.widget_more, if (count == 0 || rest > 0) View.VISIBLE else View.GONE)
            setOnClickPendingIntent(R.id.widget_root, open(context, "briodo://open"))
            setOnClickPendingIntent(R.id.widget_add, open(context, "briodo://add"))
        }
    }

    private fun open(context: Context, uri: String) =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse(uri))

    private companion object {
        val ROWS = listOf(
            Triple(R.id.widget_row_0, R.id.widget_text_0, R.id.widget_time_0),
            Triple(R.id.widget_row_1, R.id.widget_text_1, R.id.widget_time_1),
            Triple(R.id.widget_row_2, R.id.widget_text_2, R.id.widget_time_2),
            Triple(R.id.widget_row_3, R.id.widget_text_3, R.id.widget_time_3),
            Triple(R.id.widget_row_4, R.id.widget_text_4, R.id.widget_time_4),
            Triple(R.id.widget_row_5, R.id.widget_text_5, R.id.widget_time_5),
        )
    }
}

package com.moment.moment

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.TextView

/**
 * Pick the events a countdown widget shows. None selected = the nearest event;
 * one = that event; several (up to 5) = the widget rotates through them.
 */
class CountdownConfigureActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        val widgetId = intent?.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }
        title = "Chọn sự kiện"
        val items = Snapshot.load(this)?.countdowns.orEmpty()
        val labels = items.map { "${it.title} · ${fmtDate(it.targetMs)}" }
        val max = 5

        val hint = TextView(this).apply {
            text = "Chọn 1 sự kiện, hoặc nhiều sự kiện (tối đa $max) để widget luân phiên. Không chọn = sự kiện gần nhất."
            setPadding(48, 32, 48, 16)
        }
        val list = ListView(this).apply {
            choiceMode = ListView.CHOICE_MODE_MULTIPLE
            adapter = ArrayAdapter(this@CountdownConfigureActivity, android.R.layout.simple_list_item_multiple_choice, labels)
        }
        val current = WidgetConfig.countdownsFor(this, widgetId)
        items.forEachIndexed { i, it -> if (it.id in current) list.setItemChecked(i, true) }
        list.setOnItemClickListener { _, _, position, _ ->
            // Over the limit: undo the tap that went past it.
            if (list.checkedItemCount > max) list.setItemChecked(position, false)
        }
        val done = Button(this).apply {
            text = "Xong"
            setOnClickListener {
                val picked = items.indices.filter { list.isItemChecked(it) }.take(max).map { items[it].id }
                WidgetConfig.setCountdowns(this@CountdownConfigureActivity, widgetId, picked)
                val mgr = AppWidgetManager.getInstance(this@CountdownConfigureActivity)
                mgr.getAppWidgetInfo(widgetId)?.provider?.let { provider ->
                    sendBroadcast(
                        Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                            .setComponent(provider)
                            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, intArrayOf(widgetId)),
                    )
                }
                setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
                finish()
            }
        }
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        root.addView(hint)
        root.addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        root.addView(done)
        setContentView(root)
    }
}

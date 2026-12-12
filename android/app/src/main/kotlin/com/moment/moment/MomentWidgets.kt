package com.moment.moment

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.time.LocalDate

/** Base class: render from the shared snapshot for every placed instance. */
abstract class MomentWidget : AppWidgetProvider() {
    abstract fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        val snap = Snapshot.load(ctx)
        for (id in ids) {
            val views = try {
                build(ctx, id, snap)
            } catch (e: Exception) {
                TextArt.inflate(ctx, R.layout.w_quick_add)
            }
            mgr.updateAppWidget(id, views)
        }
    }

    override fun onDeleted(ctx: Context, ids: IntArray) {
        WidgetConfig.clear(ctx, ids)
    }
}

private fun color(ctx: Context, res: Int) = ctx.getColor(res)

private fun RemoteViews.openOnTap(ctx: Context, id: Int, uri: String) =
    setOnClickPendingIntent(id, Links.open(ctx, uri))

private fun addTaskRows(
    ctx: Context, parent: RemoteViews, listId: Int, tasks: List<TaskItem>,
    rowLayout: Int = R.layout.w_task_row,
) {
    parent.removeAllViews(listId)
    for (t in tasks) {
        val row = TextArt.inflate(ctx, rowLayout)
        row.t(ctx, R.id.row_title, t.title)
        row.t(ctx, R.id.row_due, dueLabel(t))
        row.setOnClickPendingIntent(R.id.check, Links.complete(ctx, "task", t.id))
        row.setOnClickPendingIntent(R.id.row, Links.open(ctx, "moment://task/${t.id}"))
        parent.addView(listId, row)
    }
}

// ---------------------------------------------------------------- countdown

abstract class CountdownWidget(private val wide: Boolean) : MomentWidget() {
    private val pageLayout get() = if (wide) R.layout.w_countdown_wide else R.layout.w_countdown_small

    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val all = snap?.countdowns.orEmpty()
        val pinned = WidgetConfig.countdownsFor(ctx, widgetId).mapNotNull { id -> all.firstOrNull { it.id == id } }
            .take(MAX_PAGES)
        val items = pinned.ifEmpty { listOfNotNull(snap?.upcomingCountdowns()?.firstOrNull()) }
        if (items.size < 2) return page(ctx, items.firstOrNull(), snap == null, maxFrames = 3)
        // Several pinned events: one widget rotates through them (launcher-driven, app stays asleep).
        val v = TextArt.inflate(ctx, R.layout.w_countdown_multi)
        items.forEach { v.addView(R.id.pages, page(ctx, it, false, maxFrames = 1)) }
        return v
    }

    private fun page(ctx: Context, item: CountdownItem?, noData: Boolean, maxFrames: Int): RemoteViews {
        val v = TextArt.inflate(ctx, pageLayout)
        if (item == null) {
            if (wide) v.t(ctx, R.id.title, if (noData) "Mở Moment để bắt đầu" else "Chưa có đếm ngược")
            v.t(ctx, R.id.number, "+")
            v.t(ctx, R.id.unit, if (wide) "" else "CHƯA CÓ ĐẾM NGƯỢC")
            v.t(ctx, R.id.date, "Chạm để tạo")
            v.openOnTap(ctx, R.id.root, "moment://new/countdown")
            return v
        }
        val days = daysUntil(item.targetMs)
        val big = when { days == 0L -> "HÔM NAY"; days < 0 -> "ĐÃ DIỄN RA"; else -> days.toString() }
        v.t(ctx, R.id.number, big)
        v.t(ctx, R.id.unit, when { days > 0 -> "NGÀY CÒN LẠI"; days < 0 -> "${-days} NGÀY TRƯỚC"; else -> "" })
        if (wide) {
            v.t(ctx, R.id.title, item.title)
            v.t(ctx, R.id.date, "${weekdayName(dayOf(item.targetMs))}, ${fmtDate(item.targetMs)}")
        } else {
            v.t(ctx, R.id.date, "${item.title} · ${fmtDate(item.targetMs)}")
        }
        applyArt(ctx, v, item, maxFrames)
        v.openOnTap(ctx, R.id.root, "moment://countdown/${item.id}")
        if (wide) {
            v.openOnTap(ctx, R.id.zone_number, "moment://countdowns/all")
            v.openOnTap(ctx, R.id.zone_info, "moment://countdown/${item.id}/edit")
        }
        return v
    }

    /** Shows the pre-rendered event theme; falls back to the gradient if the files are missing. */
    private fun applyArt(ctx: Context, v: RemoteViews, item: CountdownItem, maxFrames: Int) {
        val art = item.art ?: return
        // Widgets have a light look only.
        val frames = (0 until item.frames.coerceIn(1, maxFrames)).mapNotNull { f ->
            val file = java.io.File(
                ctx.filesDir,
                "widget_art/${art}_${if (wide) "w" else "s"}_l_$f.png",
            )
            if (!file.exists()) null else android.graphics.BitmapFactory.decodeFile(file.path)
        }
        if (frames.isEmpty()) return
        v.setInt(R.id.root, "setBackgroundResource", 0)
        if (frames.size == 1) {
            v.setImageViewBitmap(R.id.bg_static, frames[0])
            v.setViewVisibility(R.id.bg_static, android.view.View.VISIBLE)
        } else {
            val ids = intArrayOf(R.id.bg_f0, R.id.bg_f1, R.id.bg_f2)
            frames.forEachIndexed { i, b -> v.setImageViewBitmap(ids[i], b) }
            v.setViewVisibility(R.id.bg_flip, android.view.View.VISIBLE)
        }
    }
}

private const val MAX_PAGES = 5

class CountdownSmallWidget : CountdownWidget(false)
class CountdownWideWidget : CountdownWidget(true)

// --------------------------------------------------------------------- todo

class TodoSmallWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_todo_small)
        val open = snap?.openTasks().orEmpty()
        val next = open.firstOrNull()
        v.t(ctx, R.id.count, (snap?.pending ?: 0).toString())
        v.t(ctx, R.id.count_label, "chưa xong")
        v.openOnTap(ctx, R.id.root, if (next != null) "moment://task/${next.id}" else "moment://new/task")
        if (next == null) {
            v.t(ctx, R.id.next, if (snap == null) "Mở Moment để bắt đầu" else "Không có việc nào")
            v.setViewVisibility(R.id.complete, android.view.View.GONE)
        } else {
            v.t(ctx, R.id.next, next.title)
            v.setViewVisibility(R.id.complete, android.view.View.VISIBLE)
            v.setOnClickPendingIntent(R.id.complete, Links.complete(ctx, "task", next.id))
        }
        return v
    }
}

class TodoMediumWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_todo_medium)
        val open = snap?.todayOpen().orEmpty()
        val done = snap?.todayDoneCount() ?: 0
        v.t(ctx, R.id.progress_text, "$done/${open.size + done}")
        v.openOnTap(ctx, R.id.header, "moment://new/task")
        addTaskRows(ctx, v, R.id.list, open.take(2), R.layout.w_task_row_s)
        if (open.isEmpty()) {
            v.setViewVisibility(R.id.empty, android.view.View.VISIBLE)
            v.t(
                ctx, R.id.empty,
                if (snap == null) "Mở Moment để bắt đầu"
                else if (done > 0) "Đã xong hết việc hôm nay" else "Không có việc hôm nay",
            )
        }
        v.openOnTap(ctx, R.id.root, "moment://tasks")
        return v
    }
}

class TodoLargeWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_todo_large)
        val open = snap?.todayOpen().orEmpty()
        val done = snap?.todayDoneCount() ?: 0
        val total = open.size + done
        v.t(ctx, R.id.progress_text, "$done/$total")
        v.setProgressBar(R.id.progress, 100, if (total == 0) 0 else done * 100 / total, false)
        v.openOnTap(ctx, R.id.header, "moment://new/task")
        addTaskRows(ctx, v, R.id.list, open.take(7))
        if (open.isEmpty()) {
            v.setViewVisibility(R.id.empty, android.view.View.VISIBLE)
            v.t(ctx, 
                R.id.empty,
                if (snap == null) "Mở Moment để bắt đầu"
                else if (done > 0) "Đã hoàn thành hết việc hôm nay" else "Không có việc hôm nay",
            )
        } else {
            v.setViewVisibility(R.id.empty, android.view.View.GONE)
        }
        return v
    }
}

// ----------------------------------------------------------------- reminder

class ReminderWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_reminder)
        val r = snap?.nextReminder()
        if (r == null) {
            v.t(ctx, R.id.title, if (snap == null) "Mở Moment để bắt đầu" else "Không có cuộc hẹn sắp tới")
            v.t(ctx, R.id.time, "Chạm để tạo nhắc hẹn")
            v.t(ctx, R.id.location, "")
            v.openOnTap(ctx, R.id.root, "moment://new/reminder")
            return v
        }
        v.t(ctx, R.id.title, r.title)
        v.t(ctx, R.id.time, fmtWhen(r.atMs))
        v.t(ctx, R.id.location, r.loc ?: "")
        v.openOnTap(ctx, R.id.root, "moment://reminder/${r.id}")
        return v
    }
}

// --------------------------------------------------------------- all-in-one

class AllInOneWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_all_in_one)
        val cd = snap?.upcomingCountdowns()?.firstOrNull()
        if (cd == null) {
            v.t(ctx, R.id.cd_title, "Chưa có đếm ngược")
            v.t(ctx, R.id.cd_days, "")
            v.openOnTap(ctx, R.id.cd_box, "moment://new/countdown")
        } else {
            val d = daysUntil(cd.targetMs)
            v.t(ctx, R.id.cd_title, cd.title)
            v.t(ctx, R.id.cd_days, if (d == 0L) "Hôm nay" else "$d ngày")
            v.openOnTap(ctx, R.id.cd_box, "moment://countdown/${cd.id}")
        }
        val open = snap?.todayOpen().orEmpty()
        addTaskRows(ctx, v, R.id.list, open.take(4))
        v.setViewVisibility(R.id.empty, if (open.isEmpty()) android.view.View.VISIBLE else android.view.View.GONE)
        v.t(ctx, R.id.empty, if (snap == null) "Mở Moment để bắt đầu" else "Không có việc hôm nay")
        val r = snap?.nextReminder()
        if (r == null) {
            v.t(ctx, R.id.rem_title, "Không có cuộc hẹn sắp tới")
            v.t(ctx, R.id.rem_time, "")
            v.openOnTap(ctx, R.id.rem_box, "moment://new/reminder")
        } else {
            v.t(ctx, R.id.rem_title, r.title)
            v.t(ctx, R.id.rem_time, fmtWhen(r.atMs) + (r.loc?.let { " · $it" } ?: ""))
            v.openOnTap(ctx, R.id.rem_box, "moment://reminder/${r.id}")
        }
        return v
    }
}

// ---------------------------------------------------------------- quick add

class QuickAddWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_quick_add)
        v.openOnTap(ctx, R.id.add_task, "moment://new/task")
        v.openOnTap(ctx, R.id.add_reminder, "moment://new/reminder")
        v.openOnTap(ctx, R.id.add_countdown, "moment://new/countdown")
        return v
    }
}

// -------------------------------------------------------------------- lunar

private fun nextHolidayLine(snap: Snapshot, from: LocalDate): String {
    for (i in 0..90) {
        val date = from.plusDays(i.toLong())
        val h = snap.dayItem(date)?.hol ?: continue
        return when (i) {
            0 -> "$h · hôm nay"
            else -> "$h · còn $i ngày"
        }
    }
    return "Không có ngày lễ sắp tới"
}

class LunarSmallWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_lunar_small)
        val t = today()
        val d = snap?.dayItem(t)
        v.t(ctx, R.id.weekday, weekdayName(t))
        v.t(ctx, R.id.solar, t.dayOfMonth.toString())
        v.t(ctx, R.id.lunar, if (d != null) "Âm ${lunarText(d)}" else "Mở Moment")
        v.t(ctx, R.id.year, if (d != null) "Năm ${d.ycc}" else "để cập nhật lịch")
        v.openOnTap(ctx, R.id.root, "moment://calendar")
        return v
    }
}

class LunarMediumWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_lunar_medium)
        val t = today()
        val d = snap?.dayItem(t)
        v.t(ctx, R.id.month, "Tháng ${t.monthValue}, ${t.year}")
        v.t(ctx, R.id.solar, t.dayOfMonth.toString())
        v.t(ctx, R.id.weekday, weekdayName(t))
        if (d == null || snap == null) {
            v.t(ctx, R.id.lunar, "Mở Moment để cập nhật lịch")
            v.t(ctx, R.id.canchi, "")
            v.t(ctx, R.id.holiday, "")
        } else {
            v.t(ctx, R.id.lunar, "Âm lịch: ${lunarText(d)}")
            v.t(ctx, R.id.canchi, "Ngày ${d.cc} · tháng ${d.mcc} · năm ${d.ycc}")
            v.t(ctx, R.id.holiday, nextHolidayLine(snap, t))
        }
        v.openOnTap(ctx, R.id.root, "moment://calendar")
        return v
    }
}

class LunarLargeWidget : MomentWidget() {
    override fun build(ctx: Context, widgetId: Int, snap: Snapshot?): RemoteViews {
        val v = TextArt.inflate(ctx, R.layout.w_lunar_large)
        val t = today()
        val first = t.withDayOfMonth(1)
        val offset = first.dayOfWeek.value - 1 // Monday first
        val weeks = (offset + first.lengthOfMonth() + 6) / 7
        val td = snap?.dayItem(t)
        v.t(ctx, 
            R.id.title,
            "Tháng ${t.monthValue}, ${t.year}" + (td?.let { " · Năm ${it.ycc}" } ?: ""),
        )
        v.removeAllViews(R.id.grid)
        for (w in 0 until weeks) {
            val row = TextArt.inflate(ctx, R.layout.w_cal_row)
            for (c in 0 until 7) {
                val date = first.plusDays((w * 7 + c - offset).toLong())
                row.addView(R.id.week_row, cell(ctx, date, t, snap, date.monthValue == t.monthValue))
            }
            v.addView(R.id.grid, row)
        }
        val parts = mutableListOf<String>()
        if (td != null) {
            parts += "Hôm nay: ngày ${td.cc} · ÂL ${lunarText(td)}"
            td.hol?.let { parts += it }
            td.evt?.let { parts += it }
        } else parts += "Mở Moment để cập nhật lịch"
        v.t(ctx, R.id.footer, parts.joinToString(" · "))
        v.openOnTap(ctx, R.id.root, "moment://calendar")
        return v
    }

    private fun cell(ctx: Context, date: LocalDate, today: LocalDate, snap: Snapshot?, inMonth: Boolean): RemoteViews {
        val c = TextArt.inflate(ctx, R.layout.w_cal_cell)
        val d = snap?.dayItem(date)
        val isToday = date == today
        val sunday = date.dayOfWeek.value == 7
        val numColor = when {
            isToday -> color(ctx, R.color.w_white)
            !inMonth -> color(ctx, R.color.w_text2)
            d?.hol != null || sunday -> color(ctx, R.color.w_danger)
            else -> color(ctx, R.color.w_text)
        }
        c.t(ctx, R.id.num, date.dayOfMonth.toString(), numColor)
        if (d != null) {
            val special = d.ld == 1 || d.ld == 15
            val lunColor = when {
                isToday -> color(ctx, R.color.w_white)
                special && inMonth -> color(ctx, R.color.w_primary)
                else -> color(ctx, R.color.w_text2)
            }
            c.t(ctx, R.id.lun, if (d.ld == 1) "${d.ld}/${d.lm}" else d.ld.toString(), lunColor)
            c.setViewVisibility(R.id.dot, if (d.evt != null) android.view.View.VISIBLE else android.view.View.INVISIBLE)
        } else {
            c.t(ctx, R.id.lun, "")
            c.setViewVisibility(R.id.dot, android.view.View.INVISIBLE)
        }
        if (isToday) c.setInt(R.id.cell, "setBackgroundResource", R.drawable.today_bg)
        return c
    }
}

// ------------------------------------------------------------------ refresh

val allProviders: List<Class<out MomentWidget>> = listOf(
    CountdownSmallWidget::class.java, CountdownWideWidget::class.java,
    TodoSmallWidget::class.java, TodoMediumWidget::class.java, TodoLargeWidget::class.java,
    ReminderWidget::class.java, AllInOneWidget::class.java, QuickAddWidget::class.java,
    LunarSmallWidget::class.java, LunarMediumWidget::class.java, LunarLargeWidget::class.java,
)

/**
 * Re-renders every widget when the date, time or timezone changes, after a
 * reboot or app update — no Flutter engine needed.
 */
class RefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val mgr = AppWidgetManager.getInstance(context)
        for (cls in allProviders) {
            val ids = mgr.getAppWidgetIds(ComponentName(context, cls))
            if (ids.isEmpty()) continue
            cls.getDeclaredConstructor().newInstance().onUpdate(context, mgr, ids)
        }
    }
}

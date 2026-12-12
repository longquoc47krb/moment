package com.moment.moment

import android.content.Context
import android.net.Uri
import android.app.PendingIntent
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

data class CountdownItem(
    val id: Int, val title: String, val targetMs: Long, val pinned: Boolean,
    /** Base name of the artwork Flutter rendered for this event's theme, if any. */
    val art: String? = null, val frames: Int = 1,
)
data class TaskItem(val id: Int, val title: String, val dueMs: Long?, val hasTime: Boolean, val done: Boolean)
data class ReminderItem(val id: Int, val title: String, val atMs: Long, val loc: String?)
data class DayItem(
    val y: Int, val m: Int, val d: Int,
    val ld: Int, val lm: Int, val ly: Int, val leap: Boolean,
    val cc: String, val mcc: String, val ycc: String,
    val hol: String?, val evt: String?,
) {
    val key: Int get() = y * 10000 + m * 100 + d
}

private fun JSONObject.str(k: String): String? = if (isNull(k)) null else getString(k)
private fun JSONObject.lng(k: String): Long? = if (isNull(k)) null else getLong(k)

/** The data Flutter publishes; widgets only read it and filter against "now". */
class Snapshot(root: JSONObject) {
    val countdowns: List<CountdownItem>
    val tasks: List<TaskItem>
    val reminders: List<ReminderItem>
    val days: Map<Int, DayItem>
    val pending: Int = root.optInt("pending", 0)

    init {
        val c = root.getJSONArray("countdowns")
        countdowns = (0 until c.length()).map {
            val o = c.getJSONObject(it)
            CountdownItem(
                o.getInt("id"), o.getString("title"), o.getLong("targetMs"), o.optBoolean("pinned"),
                o.str("art"), o.optInt("frames", 1),
            )
        }
        val t = root.getJSONArray("tasks")
        tasks = (0 until t.length()).map {
            val o = t.getJSONObject(it)
            TaskItem(o.getInt("id"), o.getString("title"), o.lng("dueMs"), o.optBoolean("hasTime"), o.optBoolean("done"))
        }
        val r = root.getJSONArray("reminders")
        reminders = (0 until r.length()).map {
            val o = r.getJSONObject(it)
            ReminderItem(o.getInt("id"), o.getString("title"), o.getLong("atMs"), o.str("loc"))
        }
        val d = root.getJSONArray("days")
        days = (0 until d.length()).map {
            val o = d.getJSONObject(it)
            DayItem(
                o.getInt("y"), o.getInt("m"), o.getInt("d"),
                o.getInt("ld"), o.getInt("lm"), o.getInt("ly"), o.optBoolean("leap"),
                o.getString("cc"), o.getString("mcc"), o.getString("ycc"),
                o.str("hol"), o.str("evt"),
            )
        }.associateBy { it.key }
    }

    /** Countdowns that have not passed yet, soonest/pinned first (Flutter's order). */
    fun upcomingCountdowns(): List<CountdownItem> =
        countdowns.filter { dayOf(it.targetMs) >= today() }

    fun nextReminder(): ReminderItem? =
        reminders.filter { it.atMs >= System.currentTimeMillis() }.minByOrNull { it.atMs }

    fun openTasks(): List<TaskItem> = tasks.filter { !it.done }

    /** Open tasks due today or overdue. */
    fun todayOpen(): List<TaskItem> = openTasks().filter { t ->
        t.dueMs != null && dayOf(t.dueMs) <= today()
    }

    fun todayDoneCount(): Int = tasks.count { it.done }

    fun dayItem(date: LocalDate): DayItem? =
        days[date.year * 10000 + date.monthValue * 100 + date.dayOfMonth]

    companion object {
        fun load(context: Context): Snapshot? {
            val raw = HomeWidgetPlugin.getData(context).getString("snapshot", null) ?: return null
            return try { Snapshot(JSONObject(raw)) } catch (e: Exception) { null }
        }
    }
}

val zone: ZoneId get() = ZoneId.systemDefault()
fun today(): LocalDate = LocalDate.now(zone)
fun dayOf(ms: Long): LocalDate = Instant.ofEpochMilli(ms).atZone(zone).toLocalDate()
fun daysUntil(ms: Long): Long = ChronoUnit.DAYS.between(today(), dayOf(ms))

private val dmy = DateTimeFormatter.ofPattern("dd/MM/yyyy")
private val dm = DateTimeFormatter.ofPattern("dd/MM")
private val hm = DateTimeFormatter.ofPattern("HH:mm")

fun fmtDate(ms: Long): String = dmy.format(Instant.ofEpochMilli(ms).atZone(zone))
fun fmtDayMonth(ms: Long): String = dm.format(Instant.ofEpochMilli(ms).atZone(zone))
fun fmtTime(ms: Long): String = hm.format(Instant.ofEpochMilli(ms).atZone(zone))

/** "Hôm nay, 14:00" / "Ngày mai, 14:00" / "12/12, 14:00". */
fun fmtWhen(ms: Long): String {
    val diff = daysUntil(ms)
    val day = when (diff) {
        0L -> "Hôm nay"
        1L -> "Ngày mai"
        else -> fmtDayMonth(ms)
    }
    return "$day, ${fmtTime(ms)}"
}

fun dueLabel(t: TaskItem): String {
    val due = t.dueMs ?: return ""
    val diff = daysUntil(due)
    return when {
        diff < 0 -> "Quá hạn · ${fmtDayMonth(due)}"
        diff == 0L -> if (t.hasTime) fmtTime(due) else "Hôm nay"
        else -> if (t.hasTime) "${fmtDayMonth(due)} ${fmtTime(due)}" else fmtDayMonth(due)
    }
}

val weekdays = arrayOf("Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy", "Chủ nhật")
fun weekdayName(d: LocalDate): String = weekdays[d.dayOfWeek.value - 1]

fun lunarText(d: DayItem): String = "${d.ld}/${d.lm}${if (d.leap) " nhuận" else ""}"

/** Taps: open a screen in the app, or complete a task without opening it. */
object Links {
    fun open(ctx: Context, uri: String): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(ctx, MainActivity::class.java, Uri.parse(uri))

    fun complete(ctx: Context, kind: String, id: Int): PendingIntent =
        HomeWidgetBackgroundIntent.getBroadcast(ctx, Uri.parse("moment://complete/$kind/$id"))
}

/** Per-widget settings that survive reboot (which countdown a widget shows). */
object WidgetConfig {
    private const val FILE = "moment_widget_config"
    private fun prefs(c: Context) = c.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun countdownFor(c: Context, widgetId: Int): Int? =
        prefs(c).getInt("cd_$widgetId", -1).takeIf { it >= 0 }

    fun setCountdown(c: Context, widgetId: Int, countdownId: Int?) {
        prefs(c).edit().apply {
            if (countdownId == null) remove("cd_$widgetId") else putInt("cd_$widgetId", countdownId)
        }.apply()
    }

    /** Events pinned to one widget, in order. Empty = automatic (nearest event). */
    fun countdownsFor(c: Context, widgetId: Int): List<Int> {
        val multi = prefs(c).getString("cds_$widgetId", null)
        if (!multi.isNullOrBlank()) return multi.split(',').mapNotNull { it.toIntOrNull() }
        return listOfNotNull(countdownFor(c, widgetId))
    }

    fun setCountdowns(c: Context, widgetId: Int, ids: List<Int>) {
        prefs(c).edit().apply {
            remove("cd_$widgetId")
            if (ids.isEmpty()) remove("cds_$widgetId") else putString("cds_$widgetId", ids.joinToString(","))
        }.apply()
    }

    fun clear(c: Context, ids: IntArray) {
        prefs(c).edit().apply { ids.forEach { remove("cd_$it"); remove("cds_$it") } }.apply()
    }
}

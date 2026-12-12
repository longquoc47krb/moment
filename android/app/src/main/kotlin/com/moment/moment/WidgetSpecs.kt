package com.moment.moment

// GENERATED from the widget layouts: text is drawn by TextArt so the widgets use the app fonts.
internal fun specsFor(layout: Int): Map<Int, TextSpec> = when (layout) {
    R.layout.w_all_in_one -> mapOf(
        R.id.cd_title to TextSpec(16.0f, R.color.w_white, true, false, 2, false, 0f, null, 280),
        R.id.cd_days to TextSpec(24.0f, R.color.w_white, true, false, 3, false, 0f, null, 280),
        R.id.w_all_in_one_t3 to TextSpec(14.0f, R.color.w_text2, false, false, 3, false, 0f, "Việc hôm nay", 280),
        R.id.empty to TextSpec(15.0f, R.color.w_text2, false, false, 3, false, 0f, null, 280),
        R.id.rem_title to TextSpec(16.0f, R.color.w_text, true, false, 1, false, 0f, null, 280),
        R.id.rem_time to TextSpec(14.0f, R.color.w_primary, false, false, 1, false, 0f, null, 280),
    )
    R.layout.w_cal_cell -> mapOf(
        R.id.num to TextSpec(15.0f, R.color.w_text, true, false, 3, false, 0f, null, 44),
        R.id.lun to TextSpec(11.0f, R.color.w_text2, false, false, 3, false, 0f, null, 44),
        R.id.dot to TextSpec(10.0f, R.color.w_secondary, false, false, 3, false, 0f, "•", 44),
    )
    R.layout.w_countdown -> mapOf(
        R.id.title to TextSpec(16.0f, R.color.w_white, true, false, 2, false, 0f, null, 170),
        R.id.number to TextSpec(42.0f, R.color.w_white, true, true, 1, false, 0f, null, 170),
        R.id.unit to TextSpec(16.0f, R.color.w_white70, false, false, 1, false, 0f, null, 170),
        R.id.date to TextSpec(14.0f, R.color.w_white70, false, false, 1, false, 0f, null, 170),
    )
    R.layout.w_countdown_small -> mapOf(
        R.id.number to TextSpec(124.0f, R.color.w_white, true, true, 1, true, 0f, null, 130, true),
        R.id.unit to TextSpec(11.0f, R.color.w_white70, true, false, 1, true, 0.12f, null, 130),
        R.id.date to TextSpec(12.0f, R.color.w_white, true, false, 1, true, 0f, null, 130),
    )
    R.layout.w_countdown_wide -> mapOf(
        R.id.number to TextSpec(110.0f, R.color.w_white, true, true, 1, true, 0f, null, 170, true),
        R.id.unit to TextSpec(10.0f, R.color.w_white70, true, false, 1, true, 0.1f, null, 170),
        R.id.title to TextSpec(20.0f, R.color.w_white, true, false, 2, false, 0f, null, 170),
        R.id.date to TextSpec(12.0f, R.color.w_white70, false, false, 2, false, 0f, null, 170),
    )
    R.layout.w_lunar_large -> mapOf(
        R.id.title to TextSpec(18.0f, R.color.w_text, true, false, 3, false, 0f, null, 300),
        R.id.w_lunar_large_t2 to TextSpec(13.0f, R.color.w_text2, false, false, 3, true, 0f, "T2", 300),
        R.id.w_lunar_large_t3 to TextSpec(13.0f, R.color.w_text2, false, false, 3, true, 0f, "T3", 300),
        R.id.w_lunar_large_t4 to TextSpec(13.0f, R.color.w_text2, false, false, 3, true, 0f, "T4", 300),
        R.id.w_lunar_large_t5 to TextSpec(13.0f, R.color.w_text2, false, false, 3, true, 0f, "T5", 300),
        R.id.w_lunar_large_t6 to TextSpec(13.0f, R.color.w_text2, false, false, 3, true, 0f, "T6", 300),
        R.id.w_lunar_large_t7 to TextSpec(13.0f, R.color.w_text2, false, false, 3, true, 0f, "T7", 300),
        R.id.w_lunar_large_t8 to TextSpec(13.0f, R.color.w_danger, false, false, 3, true, 0f, "CN", 300),
        R.id.footer to TextSpec(14.0f, R.color.w_text2, false, false, 2, false, 0f, null, 300),
    )
    R.layout.w_lunar_medium -> mapOf(
        R.id.month to TextSpec(14.0f, R.color.w_text2, false, false, 3, false, 0f, null, 200),
        R.id.solar to TextSpec(72.0f, R.color.w_primary, true, true, 3, false, 0f, null, 200),
        R.id.weekday to TextSpec(14.0f, R.color.w_text, false, false, 3, false, 0f, null, 200),
        R.id.lunar to TextSpec(18.0f, R.color.w_text, true, false, 1, false, 0f, null, 200),
        R.id.canchi to TextSpec(14.0f, R.color.w_text2, false, false, 2, false, 0f, null, 200),
        R.id.holiday to TextSpec(15.0f, R.color.w_danger, false, false, 2, false, 0f, null, 200),
    )
    R.layout.w_lunar_small -> mapOf(
        R.id.weekday to TextSpec(12.0f, R.color.w_text2, false, false, 3, false, 0f, null, 130),
        R.id.solar to TextSpec(120.0f, R.color.w_primary, true, true, 3, false, 0f, null, 130, true),
        R.id.lunar to TextSpec(12.0f, R.color.w_text, true, false, 3, false, 0f, null, 130),
        R.id.year to TextSpec(10.0f, R.color.w_text2, false, false, 3, false, 0f, null, 130),
    )
    R.layout.w_quick_add -> mapOf(
        R.id.w_quick_add_t1 to TextSpec(13.0f, R.color.w_text, false, false, 3, false, 0f, "Việc", 60),
        R.id.w_quick_add_t2 to TextSpec(13.0f, R.color.w_text, false, false, 3, false, 0f, "Hẹn", 60),
        R.id.w_quick_add_t3 to TextSpec(13.0f, R.color.w_text, false, false, 3, false, 0f, "Đếm", 60),
    )
    R.layout.w_reminder -> mapOf(
        R.id.w_reminder_t1 to TextSpec(14.0f, R.color.w_text2, false, false, 3, false, 0f, "Cuộc hẹn kế tiếp", 280),
        R.id.title to TextSpec(26.0f, R.color.w_text, true, false, 2, false, 0f, null, 280),
        R.id.time to TextSpec(17.0f, R.color.w_primary, false, false, 1, false, 0f, null, 280),
        R.id.location to TextSpec(14.0f, R.color.w_text2, false, false, 1, false, 0f, null, 280),
    )
    R.layout.w_task_row -> mapOf(
        R.id.row_title to TextSpec(16.0f, R.color.w_text, false, false, 1, false, 0f, null, 230),
        R.id.row_due to TextSpec(13.0f, R.color.w_text2, false, false, 1, false, 0f, null, 230),
    )
    R.layout.w_todo_large -> mapOf(
        R.id.w_todo_large_t1 to TextSpec(18.0f, R.color.w_text, true, false, 3, false, 0f, "Việc hôm nay", 300),
        R.id.progress_text to TextSpec(15.0f, R.color.w_primary, false, false, 3, false, 0f, null, 300),
        R.id.empty to TextSpec(16.0f, R.color.w_text2, false, false, 3, true, 0f, null, 300),
    )
    R.layout.w_todo_small -> mapOf(
        R.id.w_todo_small_t1 to TextSpec(12.0f, R.color.w_text2, false, false, 1, false, 0f, "Công việc", 130),
        R.id.count to TextSpec(80.0f, R.color.w_primary, true, true, 1, false, 0f, null, 130, true),
        R.id.count_label to TextSpec(12.0f, R.color.w_text2, false, false, 1, false, 0f, null, 80),
        R.id.next to TextSpec(13.0f, R.color.w_text, false, false, 2, false, 0f, null, 100),
    )
    R.layout.w_todo_medium -> mapOf(
        R.id.title to TextSpec(15.0f, R.color.w_text, true, false, 1, false, 0f, "Việc hôm nay", 130),
        R.id.progress_text to TextSpec(13.0f, R.color.w_primary, true, false, 1, false, 0f, null, 50),
        R.id.empty to TextSpec(14.0f, R.color.w_text2, false, false, 2, true, 0f, null, 170),
    )
    R.layout.w_task_row_s -> mapOf(
        R.id.row_title to TextSpec(14.0f, R.color.w_text, false, false, 1, false, 0f, null, 110),
        R.id.row_due to TextSpec(11.0f, R.color.w_text2, false, false, 1, false, 0f, null, 64),
    )
    else -> emptyMap()
}

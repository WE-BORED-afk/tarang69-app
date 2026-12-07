package com.example.tarang69

import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone
import kotlin.math.ceil

data class WidgetStatus(
    val subjectName: String,
    val timeStr: String,
    val statusBadge: String,
    val nextSubject: String,
    val laterSubject: String,
    val dayName: String,
    val countdownText: String,
    val remainingMillis: Long,
    val targetEndMillis: Long,
    val nextTransitionMillis: Long,
    val isBeforeSchool: Boolean,
    val isAfterSchool: Boolean,
    val isWeekend: Boolean,
    val isLiveCountdown: Boolean,
    val category: String? = null,
    val isBreak: Boolean = false
)

object WidgetScheduleCalculator {
    private data class ScheduleItem(
        val type: String,
        val period: String?,
        val periodStart: Int?,
        val periodEnd: Int?,
        val breakKey: String?,
        val category: String?,
        val code: String?,
        val name: String?,
        val title: String?
    )

    private data class ItemTimeRange(
        val start: Int,
        val end: Int,
        val timeStr: String,
        val title: String? = null
    )

    private val periodRegex = Regex("""(\d+)(?:\s*-\s*(\d+))?""")

    private val lightCategoryBarColors = mapOf(
        "math" to 0xFF007AFF.toInt(),
        "phys" to 0xFF5856D6.toInt(),
        "chem" to 0xFF00897B.toInt(),
        "bio" to 0xFF28A745.toInt(),
        "eng" to 0xFFD97706.toInt(),
        "thai" to 0xFFE0245E.toInt(),
        "social" to 0xFF9F3ED5.toInt(),
        "tech" to 0xFF0284C7.toInt(),
        "arts" to 0xFFB45309.toInt(),
        "activity" to 0xFF64748B.toInt(),
        "free" to 0xFFAEAEB2.toInt()
    )

    private val darkCategoryBarColors = mapOf(
        "math" to 0xFF0A84FF.toInt(),
        "phys" to 0xFF7D7AFF.toInt(),
        "chem" to 0xFF30D1C0.toInt(),
        "bio" to 0xFF30D158.toInt(),
        "eng" to 0xFFFF9F0A.toInt(),
        "thai" to 0xFFFF375F.toInt(),
        "social" to 0xFFBF5AF2.toInt(),
        "tech" to 0xFF38BDF8.toInt(),
        "arts" to 0xFFF59E0B.toInt(),
        "activity" to 0xFF94A3B8.toInt(),
        "free" to 0xFF636366.toInt()
    )

    fun accentColorFor(category: String?, isBreak: Boolean, isDark: Boolean): Int {
        if (isBreak) {
            return if (isDark) 0xFFFF453A.toInt() else 0xFFFF3B30.toInt()
        }
        val key = category?.trim()?.lowercase()
        val palette = if (isDark) darkCategoryBarColors else lightCategoryBarColors
        return palette[key] ?: if (isDark) 0xFF3A3A3C.toInt() else 0xFFD1D1D6.toInt()
    }

    fun resolveDailyPlanId(
        savedPlanId: String?,
        savedPlanDate: String?,
        nowMillis: Long = System.currentTimeMillis(),
        timeZone: TimeZone = TimeZone.getDefault()
    ): String {
        if (savedPlanId.isNullOrBlank() || savedPlanDate.isNullOrBlank()) {
            return "plan1"
        }
        val today = formatLocalDate(nowMillis, timeZone)
        return if (savedPlanDate == today) savedPlanId else "plan1"
    }

    private fun formatLocalDate(nowMillis: Long, timeZone: TimeZone): String {
        val cal = Calendar.getInstance(timeZone).apply { timeInMillis = nowMillis }
        val year = cal.get(Calendar.YEAR)
        val month = cal.get(Calendar.MONTH) + 1
        val day = cal.get(Calendar.DAY_OF_MONTH)
        return "%04d-%02d-%02d".format(year, month, day)
    }

    fun formatNextLine(
        nextSubject: String,
        isWeekend: Boolean = false,
        isAfterSchool: Boolean = false
    ): String {
        if (isWeekend || isAfterSchool || nextSubject == "-" || nextSubject.startsWith("คาบสุดท้าย")) {
            return nextSubject
        }
        return "ถัดไป: $nextSubject"
    }

    fun parsePeriodRange(period: String?): Pair<Int, Int>? {
        val match = periodRegex.find(period ?: "") ?: return null
        val start = match.groupValues[1].toInt()
        val endStr = match.groupValues[2]
        val end = if (endStr.isNotEmpty()) endStr.toInt() else start
        return Pair(start, end)
    }

    fun calculate(
        jsonString: String?,
        planId: String?,
        nowMillis: Long = System.currentTimeMillis(),
        timeZone: TimeZone = TimeZone.getDefault()
    ): WidgetStatus? {
        if (jsonString.isNullOrBlank()) return null
        val root = try {
            JSONObject(jsonString)
        } catch (_: Exception) {
            return null
        }

        val cal = Calendar.getInstance(timeZone).apply { timeInMillis = nowMillis }
        val midnightCal = (cal.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val nextMidnightMillis = (midnightCal.clone() as Calendar).apply {
            add(Calendar.DAY_OF_MONTH, 1)
        }.timeInMillis

        val (dayKey, dayName) = when (cal.get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> "จันทร์" to "วันจันทร์"
            Calendar.TUESDAY -> "อังคาร" to "วันอังคาร"
            Calendar.WEDNESDAY -> "พุธ" to "วันพุธ"
            Calendar.THURSDAY -> "พฤหัสบดี" to "วันพฤหัสบดี"
            Calendar.FRIDAY -> "ศุกร์" to "วันศุกร์"
            Calendar.SATURDAY -> null to "วันเสาร์"
            Calendar.SUNDAY -> null to "วันอาทิตย์"
            else -> null to "วันหยุด"
        }

        if (dayKey == null) {
            return WidgetStatus(
                subjectName = "วันหยุดสุดสัปดาห์",
                timeStr = "ไม่มีคาบเรียนวันนี้",
                statusBadge = "วันหยุด",
                nextSubject = "วันจันทร์เจอกันใหม่",
                laterSubject = "ดูตารางเรียนวันจันทร์ได้ในแอป",
                dayName = dayName,
                countdownText = "วันหยุด",
                remainingMillis = 0L,
                targetEndMillis = nextMidnightMillis,
                nextTransitionMillis = nextMidnightMillis,
                isBeforeSchool = false,
                isAfterSchool = false,
                isWeekend = true,
                isLiveCountdown = false,
                category = null,
                isBreak = false
            )
        }

        val scheduleObj = root.optJSONObject("schedule")?.optJSONObject(dayKey) ?: return null
        val bellPlansObj = root.optJSONObject("bellPlans") ?: return null
        val resolvedPlanId = if (!planId.isNullOrBlank() && bellPlansObj.has(planId)) {
            planId
        } else {
            "plan1"
        }
        val planPeriods = bellPlansObj.optJSONObject(resolvedPlanId)?.optJSONObject("periods")
            ?: return null
        val itemsArray = scheduleObj.optJSONArray("items") ?: return null

        if (itemsArray.length() == 0) {
            return WidgetStatus(
                subjectName = "ไม่มีคาบเรียน",
                timeStr = "ทั้งวัน",
                statusBadge = "พักผ่อน",
                nextSubject = "-",
                laterSubject = "",
                dayName = dayName,
                countdownText = "ตาราง 69",
                remainingMillis = 0L,
                targetEndMillis = nextMidnightMillis,
                nextTransitionMillis = nextMidnightMillis,
                isBeforeSchool = false,
                isAfterSchool = false,
                isWeekend = false,
                isLiveCountdown = false,
                category = null,
                isBreak = false
            )
        }

        val itemsWithTime = ArrayList<Pair<ScheduleItem, ItemTimeRange>>(itemsArray.length())
        for (i in 0 until itemsArray.length()) {
            val obj = itemsArray.optJSONObject(i) ?: continue
            val item = ScheduleItem(
                type = obj.optNonNullString("type") ?: "subject",
                period = obj.optNonNullString("period"),
                periodStart = obj.optPositiveIntOrNull("periodStart"),
                periodEnd = obj.optPositiveIntOrNull("periodEnd"),
                breakKey = obj.optNonNullString("breakKey"),
                category = obj.optNonNullString("category"),
                code = obj.optNonNullString("code"),
                name = obj.optNonNullString("name"),
                title = obj.optNonNullString("title")
            )
            itemsWithTime.add(item to getItemTimeRange(item, planPeriods))
        }

        if (itemsWithTime.isEmpty()) return null

        val firstItem = itemsWithTime.first().first
        val firstTime = itemsWithTime.first().second
        val lastTime = itemsWithTime.last().second

        val firstStartMillis = timeAtMinute(midnightCal, firstTime.start)
        val lastEndMillis = timeAtMinute(midnightCal, lastTime.end)

        // 1. Before school
        if (nowMillis < firstStartMillis) {
            val remMillis = (firstStartMillis - nowMillis).coerceAtLeast(0L)
            val remMins = ceil(remMillis / 60_000.0).toInt()
            val nextName = firstItem.name ?: firstItem.title ?: "คาบแรก"
            val nextCode = if (!firstItem.code.isNullOrEmpty() && firstItem.code != "-") {
                " (${firstItem.code})"
            } else {
                ""
            }
            val later = if (itemsWithTime.size > 1) {
                val secondItem = itemsWithTime[1].first
                "ต่อไปอีก: ${secondItem.name ?: secondItem.title ?: ""}"
            } else {
                ""
            }
            return WidgetStatus(
                subjectName = "ยังไม่เริ่มคาบเรียน",
                timeStr = "เริ่ม ${firstTime.timeStr.split(" - ")[0]} น.",
                statusBadge = "กำลังจะเริ่ม",
                nextSubject = "$nextName$nextCode",
                laterSubject = later,
                dayName = dayName,
                countdownText = "อีก $remMins น.",
                remainingMillis = remMillis,
                targetEndMillis = firstStartMillis,
                nextTransitionMillis = firstStartMillis,
                isBeforeSchool = true,
                isAfterSchool = false,
                isWeekend = false,
                isLiveCountdown = remMillis > 0L,
                category = null,
                isBreak = false
            )
        }

        // 2. After school
        if (nowMillis >= lastEndMillis) {
            return WidgetStatus(
                subjectName = "เลิกเรียนแล้ว",
                timeStr = "หมดคาบเรียนวันนี้",
                statusBadge = "เลิกเรียน",
                nextSubject = "พักผ่อนหรือเตรียมตัวสำหรับวันถัดไป",
                laterSubject = "ดูตารางเรียนล่วงหน้าได้ในแอป",
                dayName = dayName,
                countdownText = "จบวัน",
                remainingMillis = 0L,
                targetEndMillis = nextMidnightMillis,
                nextTransitionMillis = nextMidnightMillis,
                isBeforeSchool = false,
                isAfterSchool = true,
                isWeekend = false,
                isLiveCountdown = false,
                category = null,
                isBreak = false
            )
        }

        // 3. During school (period or break)
        for (i in itemsWithTime.indices) {
            val (item, timeInfo) = itemsWithTime[i]
            val startMillis = timeAtMinute(midnightCal, timeInfo.start)
            val endMillis = timeAtMinute(midnightCal, timeInfo.end)

            if (nowMillis in startMillis until endMillis) {
                val remMillis = (endMillis - nowMillis).coerceAtLeast(0L)
                val remMins = ceil(remMillis / 60_000.0).toInt()
                val isBreak = item.type == "break"
                val effectiveTitle = timeInfo.title ?: item.title
                val isLunch = isBreak && (
                    item.breakKey == "lunch" ||
                        effectiveTitle?.contains("กลางวัน") == true ||
                        effectiveTitle?.contains("อาหาร") == true
                    )

                val subjectName = if (isBreak) {
                    effectiveTitle ?: if (isLunch) "พักกลางวัน" else "พักเบรก"
                } else {
                    item.name ?: item.title ?: "กำลังเรียน"
                }
                val statusBadge = if (isBreak) {
                    if (isLunch) "พักกลางวัน" else "พักเบรก"
                } else {
                    "กำลังเรียน"
                }

                val nextSub = if (i + 1 < itemsWithTime.size) {
                    val (nextItem, nextTime) = itemsWithTime[i + 1]
                    val nextTimeStart = nextTime.timeStr.split(" - ")[0]
                    val nextTitle = nextItem.name ?: nextTime.title ?: nextItem.title ?: ""
                    "$nextTitle ($nextTimeStart น.)"
                } else {
                    "คาบสุดท้ายของวันนี้แล้ว"
                }

                val laterSub = if (i + 2 < itemsWithTime.size) {
                    val (laterItem, laterTime) = itemsWithTime[i + 2]
                    val laterStart = laterTime.timeStr.split(" - ")[0]
                    val laterTitle = laterItem.name ?: laterTime.title ?: laterItem.title ?: ""
                    "ต่อไปอีก: $laterTitle ($laterStart น.)"
                } else {
                    ""
                }

                return WidgetStatus(
                    subjectName = subjectName,
                    timeStr = timeInfo.timeStr,
                    statusBadge = statusBadge,
                    nextSubject = nextSub,
                    laterSubject = laterSub,
                    dayName = dayName,
                    countdownText = "เหลือ $remMins น.",
                    remainingMillis = remMillis,
                    targetEndMillis = endMillis,
                    nextTransitionMillis = endMillis,
                    isBeforeSchool = false,
                    isAfterSchool = false,
                    isWeekend = false,
                    isLiveCountdown = remMillis > 0L,
                    category = if (isBreak) null else item.category,
                    isBreak = isBreak
                )
            }
        }

        // 4. Fallback if between gaps
        val nextGapBoundary = itemsWithTime
            .map { timeAtMinute(midnightCal, it.second.start) }
            .firstOrNull { it > nowMillis } ?: nextMidnightMillis

        return WidgetStatus(
            subjectName = "พักระหว่างคาบ",
            timeStr = "รอคาบถัดไป",
            statusBadge = "พักเบรก",
            nextSubject = "-",
            laterSubject = "",
            dayName = dayName,
            countdownText = "พักผ่อน",
            remainingMillis = 0L,
            targetEndMillis = nextGapBoundary,
            nextTransitionMillis = nextGapBoundary,
            isBeforeSchool = false,
            isAfterSchool = false,
            isWeekend = false,
            isLiveCountdown = false,
            category = null,
            isBreak = false
        )
    }

    private fun getItemTimeRange(item: ScheduleItem, planPeriods: JSONObject): ItemTimeRange {
        if (item.type == "break") {
            val resolvedBreakKey = when {
                !item.breakKey.isNullOrBlank() -> item.breakKey
                else -> {
                    val title = item.title ?: ""
                    if (title.contains("20") || title.contains("สาย") || title.contains("เช้า")) {
                        "break1"
                    } else {
                        "lunch"
                    }
                }
            }
            val b = planPeriods.optJSONObject(resolvedBreakKey)
            if (b != null) {
                val defaultStart = if (resolvedBreakKey == "break1") 600 else 720
                val defaultEnd = if (resolvedBreakKey == "break1") 620 else 770
                val defaultStr = if (resolvedBreakKey == "break1") "10.00 - 10.20 น." else "12.00 - 12.50 น."
                return ItemTimeRange(
                    start = b.optInt("start", defaultStart),
                    end = b.optInt("end", defaultEnd),
                    timeStr = b.optNonNullString("timeStr") ?: defaultStr,
                    title = b.optNonNullString("title")
                )
            }
            return if (resolvedBreakKey == "break1") {
                ItemTimeRange(600, 620, "10.00 - 10.20 น.")
            } else {
                ItemTimeRange(720, 770, "12.00 - 12.50 น.")
            }
        }

        val range = if (item.periodStart != null) {
            Pair(item.periodStart, item.periodEnd ?: item.periodStart)
        } else {
            parsePeriodRange(item.period)
        }
        if (range != null) {
            val p1 = planPeriods.optJSONObject("${range.first}")
            val p2 = planPeriods.optJSONObject("${range.second}")
            if (p1 != null && p2 != null) {
                val p1Time = p1.optNonNullString("timeStr") ?: ""
                val p2Time = p2.optNonNullString("timeStr") ?: ""
                val startTime = p1Time.split(" - ")[0]
                val p2Parts = p2Time.split(" - ")
                val endTime = if (p2Parts.size > 1) p2Parts[1] else p2Time
                return ItemTimeRange(
                    start = p1.optInt("start", 500),
                    end = p2.optInt("end", 550),
                    timeStr = "$startTime - $endTime"
                )
            }
        }

        val p1 = planPeriods.optJSONObject("1")
        return ItemTimeRange(
            start = p1?.optInt("start", 500) ?: 500,
            end = p1?.optInt("end", 550) ?: 550,
            timeStr = p1?.optNonNullString("timeStr") ?: "08.20 - 09.10 น."
        )
    }

    private fun timeAtMinute(midnightCal: Calendar, minuteOfDay: Int): Long {
        return (midnightCal.clone() as Calendar).apply {
            add(Calendar.MINUTE, minuteOfDay)
        }.timeInMillis
    }

    private fun JSONObject.optNonNullString(key: String): String? {
        if (!has(key) || isNull(key)) return null
        return optString(key)
    }

    private fun JSONObject.optPositiveIntOrNull(key: String): Int? {
        if (!has(key) || isNull(key)) return null
        val value = optInt(key, -1)
        return if (value > 0) value else null
    }
}

import 'dart:math' as math;
import '../models/schedule_model.dart';

enum DayRelation { today, pastDay, futureDay, weekend }

enum PeriodEntryStatus { completed, inProgress, pending, neutral }

enum NowNextStatus {
  inProgress,
  beforeSchool,
  afterSchool,
  weekend,
  pastDay,
  futureDay,
}

class WeekDayInfo {
  final String key;
  final String shortTh;
  final String fullTh;
  final String en;
  final int dateNum;
  final String monthShortTh;
  final String buddhistYearShort;
  final String dateStr;
  final bool isToday;

  const WeekDayInfo({
    required this.key,
    required this.shortTh,
    required this.fullTh,
    required this.en,
    required this.dateNum,
    required this.monthShortTh,
    required this.buddhistYearShort,
    required this.dateStr,
    required this.isToday,
  });
}

class WeekDatesInfo {
  final bool isWeekend;
  final String? todayKey;
  final String weekRangeLabel;
  final List<WeekDayInfo> days;

  const WeekDatesInfo({
    required this.isWeekend,
    required this.todayKey,
    required this.weekRangeLabel,
    required this.days,
  });
}

class PeriodRangeDetail {
  final int start;
  final int end;
  final String startStr;
  final String endStr;
  final String timeStr;
  final String? title;
  final int count;
  final String label;
  final String periodText;

  const PeriodRangeDetail({
    required this.start,
    required this.end,
    required this.startStr,
    required this.endStr,
    required this.timeStr,
    this.title,
    required this.count,
    required this.label,
    required this.periodText,
  });
}

class DayBounds {
  final int startMin;
  final int endMin;
  final int totalMins;

  const DayBounds({
    required this.startMin,
    required this.endMin,
    required this.totalMins,
  });
}

class EnrichedPeriodEntry {
  final int index;
  final PeriodItem item;
  final PeriodRangeDetail timeInfo;
  final PeriodEntryStatus status;
  final int remainingSecs;

  const EnrichedPeriodEntry({
    required this.index,
    required this.item,
    required this.timeInfo,
    required this.status,
    required this.remainingSecs,
  });
}

class NowNextState {
  final NowNextStatus status;
  final PeriodItem? currentItem;
  final PeriodRangeDetail? currentTimeInfo;
  final PeriodItem? nextItem;
  final PeriodRangeDetail? nextTimeInfo;
  final int remainingSecs;
  final String statusLabel;

  const NowNextState({
    required this.status,
    this.currentItem,
    this.currentTimeInfo,
    this.nextItem,
    this.nextTimeInfo,
    this.remainingSecs = 0,
    this.statusLabel = '',
  });
}

class DayState {
  final DayRelation dayRelation;
  final int currentTotalMins;
  final int currentSeconds;
  final DayBounds dayBounds;
  final double? currentTimeOffsetPct;
  final int completedPeriods;
  final int totalPeriods;
  final int progressPct;
  final List<EnrichedPeriodEntry> items;
  final NowNextState nowNext;

  const DayState({
    required this.dayRelation,
    required this.currentTotalMins,
    required this.currentSeconds,
    required this.dayBounds,
    required this.currentTimeOffsetPct,
    required this.completedPeriods,
    required this.totalPeriods,
    required this.progressPct,
    required this.items,
    required this.nowNext,
  });
}

/// Pure schedule/time calculation helpers matching `tarang69/js/time-engine.js`.
class TimeEngine {
  static const List<String> defaultDayOrder = [
    'จันทร์',
    'อังคาร',
    'พุธ',
    'พฤหัสบดี',
    'ศุกร์',
  ];

  static const Map<int, String> thaiWeekdayByDateTime = {
    DateTime.monday: 'จันทร์',
    DateTime.tuesday: 'อังคาร',
    DateTime.wednesday: 'พุธ',
    DateTime.thursday: 'พฤหัสบดี',
    DateTime.friday: 'ศุกร์',
  };

  static const Map<String, String> dayShortTh = {
    'จันทร์': 'จ',
    'อังคาร': 'อ',
    'พุธ': 'พ',
    'พฤหัสบดี': 'พฤ',
    'ศุกร์': 'ศ',
  };

  static const Map<String, String> dayFullTh = {
    'จันทร์': 'วันจันทร์',
    'อังคาร': 'วันอังคาร',
    'พุธ': 'วันพุธ',
    'พฤหัสบดี': 'วันพฤหัสบดี',
    'ศุกร์': 'วันศุกร์',
  };

  static const Map<String, String> dayEn = {
    'จันทร์': 'Monday',
    'อังคาร': 'Tuesday',
    'พุธ': 'Wednesday',
    'พฤหัสบดี': 'Thursday',
    'ศุกร์': 'Friday',
  };

  static const List<String> thaiMonthsShort = [
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.',
  ];

  static String _pad2(int n) => n.toString().padLeft(2, '0');

  /// Always formats using local calendar fields (never UTC `.toIso8601String()`).
  static String formatLocalDate(DateTime d) {
    return '${d.year}-${_pad2(d.month)}-${_pad2(d.day)}';
  }

  static String? getThaiWeekdayKey(DateTime d) {
    return thaiWeekdayByDateTime[d.weekday];
  }

  static String formatMinutesHHMM(int totalMins) {
    final m = math.max(0, totalMins);
    return '${_pad2(m ~/ 60)}.${_pad2(m % 60)}';
  }

  static String formatMinutesColon(int totalMins) {
    final m = math.max(0, totalMins);
    return '${_pad2(m ~/ 60)}:${_pad2(m % 60)}';
  }

  static String formatCountdown(int remainingSecs) {
    final secs = math.max(0, remainingSecs);
    final h = secs ~/ 3600;
    final m = (secs % 3600) ~/ 60;
    final s = secs % 60;
    if (h > 0) {
      return '$h:${_pad2(m)}:${_pad2(s)}';
    }
    return '${_pad2(m)}:${_pad2(s)}';
  }

  static String formatDurationThai(int remainingSecs) {
    final totalMins = math.max(1, (math.max(0, remainingSecs) / 60).ceil());
    final h = totalMins ~/ 60;
    final m = totalMins % 60;
    if (h > 0 && m > 0) return '$h ชม. $m นาที';
    if (h > 0) return '$h ชม.';
    return '$m นาที';
  }

  static String getActiveStatusLabel(PeriodItem? item) {
    if (item == null) return 'กำลังเรียน';
    if (item.type == 'break') return 'กำลังพัก';
    if (item.type == 'free') return 'คาบอิสระ';
    if (item.type == 'activity') return 'กิจกรรม';
    return 'กำลังเรียน';
  }

  static (int, int)? parsePeriodRange(String? period) {
    final match = RegExp(r'(\d+)(?:\s*-\s*(\d+))?').firstMatch(period ?? '');
    if (match == null) return null;
    final start = int.parse(match.group(1)!);
    final end = int.parse(match.group(2) ?? match.group(1)!);
    return (start, end);
  }

  static WeekDatesInfo getWeekDates(
    DateTime nowDate, {
    int? simulatedHour,
    int? simulatedMinute,
    String? simulatedDayKey,
  }) {
    final d = DateTime(nowDate.year, nowDate.month, nowDate.day);
    final weekday = d.weekday;
    final isWeekend =
        weekday == DateTime.saturday || weekday == DateTime.sunday;
    final todayKey = getThaiWeekdayKey(d);

    final int mondayOffset;
    if (weekday == DateTime.saturday) {
      mondayOffset = 2;
    } else if (weekday == DateTime.sunday) {
      mondayOffset = 1;
    } else {
      mondayOffset = 1 - weekday;
    }

    final monday = DateTime(d.year, d.month, d.day + mondayOffset);
    final todayDateStr = formatLocalDate(d);
    final hasSim = simulatedHour != null;

    final days = <WeekDayInfo>[];
    for (int idx = 0; idx < defaultDayOrder.length; idx++) {
      final key = defaultDayOrder[idx];
      final target = DateTime(monday.year, monday.month, monday.day + idx);
      final iso = formatLocalDate(target);
      final isDayToday = hasSim
          ? (simulatedDayKey != null ? key == simulatedDayKey : (!isWeekend && iso == todayDateStr))
          : (!isWeekend && iso == todayDateStr);
      days.add(
        WeekDayInfo(
          key: key,
          shortTh: dayShortTh[key] ?? key,
          fullTh: dayFullTh[key] ?? 'วัน$key',
          en: dayEn[key] ?? '',
          dateNum: target.day,
          monthShortTh: thaiMonthsShort[target.month - 1],
          buddhistYearShort: ((target.year + 543) % 100).toString(),
          dateStr: iso,
          isToday: isDayToday,
        ),
      );
    }

    final first = days.first;
    final last = days.last;
    final buddhistYear = monday.year + 543;
    final weekRangeLabel = first.monthShortTh == last.monthShortTh
        ? '${first.dateNum}–${last.dateNum} ${first.monthShortTh} $buddhistYear'
        : '${first.dateNum} ${first.monthShortTh} – ${last.dateNum} ${last.monthShortTh} $buddhistYear';

    return WeekDatesInfo(
      isWeekend: hasSim && simulatedDayKey != null ? false : isWeekend,
      todayKey: hasSim && simulatedDayKey != null ? simulatedDayKey : todayKey,
      weekRangeLabel: weekRangeLabel,
      days: days,
    );
  }

  static PeriodRangeDetail getDetailedTimeRange(PeriodItem item, BellPlan plan) {
    final periods = plan.periods;

    if (item.type == 'break') {
      final title = item.title ?? '';
      final breakKey = item.breakKey ??
          ((title.contains('20') || title.contains('สาย') || title.contains('เช้า'))
              ? 'break1'
              : 'lunch');
      final br = periods[breakKey] ?? periods['lunch'] ?? periods['break1'];
      final start = br?.start ?? (breakKey == 'break1' ? 600 : 720);
      final end = br?.end ?? (breakKey == 'break1' ? 620 : 770);
      final rawTimeStr = br?.timeStr ??
          '${formatMinutesHHMM(start)} - ${formatMinutesHHMM(end)} น.';
      final parts = rawTimeStr.split(' - ');
      final startStr = parts[0].trim().isNotEmpty
          ? parts[0].trim()
          : formatMinutesHHMM(start);
      final endStr = parts.length > 1
          ? parts[1].replaceAll(RegExp(r'\s*น\.?$'), '').trim()
          : formatMinutesHHMM(end);
      final resolvedTitle = br?.title ?? item.title ?? 'พัก';

      return PeriodRangeDetail(
        start: start,
        end: end,
        startStr: startStr,
        endStr: endStr,
        timeStr: rawTimeStr,
        title: resolvedTitle,
        count: 0,
        label: breakKey == 'break1' ? 'พัก' : 'เที่ยง',
        periodText: resolvedTitle,
      );
    }

    int p1 = item.periodStart ?? 0;
    int p2 = item.periodEnd ?? 0;
    if (p1 <= 0) {
      final parsed = parsePeriodRange(item.period);
      if (parsed != null) {
        p1 = parsed.$1;
        p2 = parsed.$2;
      } else {
        p1 = 1;
        p2 = 1;
      }
    }
    if (p2 < p1) p2 = p1;

    final firstP = periods['$p1'] ?? periods['1'];
    final lastP = periods['$p2'] ?? firstP;
    final start = firstP?.start ?? 500;
    final end = lastP?.end ?? 550;

    final firstParts = (firstP?.timeStr ?? '').split(' - ');
    final startStr = firstParts.isNotEmpty && firstParts[0].trim().isNotEmpty
        ? firstParts[0].trim()
        : formatMinutesHHMM(start);

    final lastParts = (lastP?.timeStr ?? '').split(' - ');
    final endRaw = lastParts.length > 1 ? lastParts[1] : '';
    final endStr = endRaw.replaceAll(RegExp(r'\s*น\.?$'), '').trim().isNotEmpty
        ? endRaw.replaceAll(RegExp(r'\s*น\.?$'), '').trim()
        : formatMinutesHHMM(end);

    final timeStr = '$startStr - $endStr น.';
    final count = math.max(1, p2 - p1 + 1);
    final label = p1 == p2 ? '$p1' : '$p1-$p2';
    final periodText = 'คาบที่ $label ($timeStr)';

    return PeriodRangeDetail(
      start: start,
      end: end,
      startStr: startStr,
      endStr: endStr,
      timeStr: timeStr,
      count: count,
      label: label,
      periodText: periodText,
    );
  }

  static DayBounds getDayBounds(BellPlan? plan) {
    final periods = plan?.periods ?? const {};
    final p1 = periods['1'];
    final p8 = periods['8'];
    final startMin = p1?.start ?? 500;
    final endMin = p8?.end ?? 970;
    return DayBounds(
      startMin: startMin,
      endMin: endMin,
      totalMins: math.max(1, endMin - startMin),
    );
  }

  static DayRelation getDayRelation(
    String selectedDayKey,
    DateTime nowDate, {
    int? simulatedHour,
    String? simulatedDayKey,
  }) {
    if (simulatedHour != null) {
      if (simulatedDayKey != null) {
        if (selectedDayKey == simulatedDayKey) return DayRelation.today;
        final selIdx = defaultDayOrder.indexOf(selectedDayKey);
        final simIdx = defaultDayOrder.indexOf(simulatedDayKey);
        if (selIdx != -1 && simIdx != -1) {
          return selIdx < simIdx ? DayRelation.pastDay : DayRelation.futureDay;
        }
      }
      return DayRelation.today;
    }

    final todayKey = getThaiWeekdayKey(nowDate);
    if (todayKey == null) return DayRelation.weekend;
    if (selectedDayKey == todayKey) return DayRelation.today;

    final selIdx = defaultDayOrder.indexOf(selectedDayKey);
    final todayIdx = defaultDayOrder.indexOf(todayKey);
    if (selIdx != -1 && todayIdx != -1) {
      return selIdx < todayIdx ? DayRelation.pastDay : DayRelation.futureDay;
    }
    return DayRelation.futureDay;
  }

  static bool matchesFilter(PeriodItem item, String filterValue) {
    if (filterValue.isEmpty || filterValue == 'all') return true;
    if (filterValue == 'special_room') return item.isSpecialRoom;
    if (filterValue.startsWith('category:')) {
      final cat = filterValue.substring('category:'.length);
      return item.effectiveCategory == cat;
    }
    final haystack = [
      item.code,
      item.name,
      item.title,
      item.teacher,
      item.room,
    ].whereType<String>().join(' ');
    return haystack.contains(filterValue);
  }

  static DayState computeDayState(
    FullScheduleData data,
    BellPlan plan,
    String selectedDayKey,
    DateTime nowDate, {
    int? simulatedHour,
    int? simulatedMinute,
    String? simulatedDayKey,
  }) {
    final dayObj = data.schedule[selectedDayKey];
    final items = dayObj?.items ?? const <PeriodItem>[];
    final bounds = getDayBounds(plan);
    final relation = getDayRelation(
      selectedDayKey,
      nowDate,
      simulatedHour: simulatedHour,
      simulatedDayKey: simulatedDayKey,
    );

    final int currentTotalMins;
    final int currentSeconds;
    if (simulatedHour != null) {
      currentTotalMins = simulatedHour * 60 + (simulatedMinute ?? 0);
      currentSeconds = 0;
    } else {
      currentTotalMins = nowDate.hour * 60 + nowDate.minute;
      currentSeconds = nowDate.second;
    }

    final enrichedBase = <EnrichedPeriodEntry>[
      for (int idx = 0; idx < items.length; idx++)
        EnrichedPeriodEntry(
          index: idx,
          item: items[idx],
          timeInfo: getDetailedTimeRange(items[idx], plan),
          status: PeriodEntryStatus.neutral,
          remainingSecs: 0,
        ),
    ];

    const totalPeriods = 8;
    if (relation != DayRelation.today) {
      final first = enrichedBase.isNotEmpty ? enrichedBase.first : null;
      final nonTodayStatus = switch (relation) {
        DayRelation.weekend => NowNextStatus.weekend,
        DayRelation.pastDay => NowNextStatus.pastDay,
        DayRelation.futureDay => NowNextStatus.futureDay,
        DayRelation.today => NowNextStatus.weekend,
      };
      return DayState(
        dayRelation: relation,
        currentTotalMins: currentTotalMins,
        currentSeconds: currentSeconds,
        dayBounds: bounds,
        currentTimeOffsetPct: null,
        completedPeriods: 0,
        totalPeriods: totalPeriods,
        progressPct: 0,
        items: enrichedBase,
        nowNext: NowNextState(
          status: nonTodayStatus,
          nextItem: first?.item,
          nextTimeInfo: first?.timeInfo,
        ),
      );
    }

    final exactNowSecs = currentTotalMins * 60 + currentSeconds;
    final exactMins = currentTotalMins + currentSeconds / 60.0;
    final double? currentTimeOffsetPct =
        (exactMins >= bounds.startMin && exactMins < bounds.endMin)
            ? ((exactMins - bounds.startMin) / bounds.totalMins) * 100.0
            : null;

    int completedPeriods = 0;
    EnrichedPeriodEntry? activeEntry;
    EnrichedPeriodEntry? nextEntry;
    final enriched = <EnrichedPeriodEntry>[];

    for (int i = 0; i < enrichedBase.length; i++) {
      final base = enrichedBase[i];
      if (currentTotalMins >= base.timeInfo.end) {
        if (base.item.type != 'break') {
          completedPeriods += base.timeInfo.count;
        }
        enriched.add(
          EnrichedPeriodEntry(
            index: base.index,
            item: base.item,
            timeInfo: base.timeInfo,
            status: PeriodEntryStatus.completed,
            remainingSecs: 0,
          ),
        );
      } else if (currentTotalMins >= base.timeInfo.start &&
          currentTotalMins < base.timeInfo.end) {
        final remSecs = math.max(0, base.timeInfo.end * 60 - exactNowSecs);
        final updated = EnrichedPeriodEntry(
          index: base.index,
          item: base.item,
          timeInfo: base.timeInfo,
          status: PeriodEntryStatus.inProgress,
          remainingSecs: remSecs,
        );
        enriched.add(updated);
        activeEntry = updated;
        nextEntry = i + 1 < enrichedBase.length ? enrichedBase[i + 1] : null;
      } else {
        final updated = EnrichedPeriodEntry(
          index: base.index,
          item: base.item,
          timeInfo: base.timeInfo,
          status: PeriodEntryStatus.pending,
          remainingSecs: 0,
        );
        enriched.add(updated);
        if (activeEntry == null && nextEntry == null) {
          nextEntry = updated;
        }
      }
    }

    final firstEntry = enriched.isNotEmpty ? enriched.first : null;
    final lastEntry = enriched.isNotEmpty ? enriched.last : null;
    final NowNextState nowNext;

    if (firstEntry != null && currentTotalMins < firstEntry.timeInfo.start) {
      nowNext = NowNextState(
        status: NowNextStatus.beforeSchool,
        nextItem: firstEntry.item,
        nextTimeInfo: firstEntry.timeInfo,
        remainingSecs:
            math.max(0, firstEntry.timeInfo.start * 60 - exactNowSecs),
        statusLabel: 'เตรียมตัวเข้าเรียน',
      );
    } else if (lastEntry != null && currentTotalMins >= lastEntry.timeInfo.end) {
      nowNext = const NowNextState(
        status: NowNextStatus.afterSchool,
        statusLabel: 'เลิกเรียนแล้ว',
      );
    } else if (activeEntry != null) {
      nowNext = NowNextState(
        status: NowNextStatus.inProgress,
        currentItem: activeEntry.item,
        currentTimeInfo: activeEntry.timeInfo,
        nextItem: nextEntry?.item,
        nextTimeInfo: nextEntry?.timeInfo,
        remainingSecs: activeEntry.remainingSecs,
        statusLabel: getActiveStatusLabel(activeEntry.item),
      );
    } else if (nextEntry != null) {
      nowNext = NowNextState(
        status: NowNextStatus.beforeSchool,
        nextItem: nextEntry.item,
        nextTimeInfo: nextEntry.timeInfo,
        remainingSecs:
            math.max(0, nextEntry.timeInfo.start * 60 - exactNowSecs),
        statusLabel: 'คาบถัดไป',
      );
    } else {
      nowNext = const NowNextState(
        status: NowNextStatus.afterSchool,
        statusLabel: 'เลิกเรียนแล้ว',
      );
    }

    final progressPct = ((completedPeriods / totalPeriods) * 100).round();

    return DayState(
      dayRelation: relation,
      currentTotalMins: currentTotalMins,
      currentSeconds: currentSeconds,
      dayBounds: bounds,
      currentTimeOffsetPct: currentTimeOffsetPct,
      completedPeriods: completedPeriods,
      totalPeriods: totalPeriods,
      progressPct: progressPct,
      items: enriched,
      nowNext: nowNext,
    );
  }
}

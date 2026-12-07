import 'dart:convert';
import 'package:flutter/material.dart' show Brightness, ChangeNotifier, ThemeMode, debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/schedule_model.dart';
import 'time_engine.dart';
import 'widget_service.dart';

export 'time_engine.dart';

class CurrentPeriodStatus {
  final String subjectName;
  final String room;
  final String timeStr;
  final String teacher;
  final String badge;
  final String nextSubject;
  final String laterSubject;
  final int progressPercent;
  final int activePeriodIndex;
  final int remainingSeconds;
  final String countdownText;
  final bool isWeekend;
  final bool isBeforeSchool;
  final bool isAfterSchool;
  final String? code;

  CurrentPeriodStatus({
    required this.subjectName,
    required this.room,
    required this.timeStr,
    required this.teacher,
    required this.badge,
    required this.nextSubject,
    this.laterSubject = '',
    required this.progressPercent,
    required this.activePeriodIndex,
    this.remainingSeconds = 0,
    this.countdownText = '',
    this.isWeekend = false,
    this.isBeforeSchool = false,
    this.isAfterSchool = false,
    this.code,
  });
}

class ItemTimeRange {
  final int start;
  final int end;
  final String timeStr;

  ItemTimeRange({required this.start, required this.end, required this.timeStr});
}

class ScheduleService extends ChangeNotifier {
  static const String remoteJsonUrl =
      'https://raw.githubusercontent.com/WE-BORED-afk/tarang69/main/data/schedule.json';
  static const String cacheKey = 'tarang69_schedule_cache';
  static const String planKey = 'tarang69_selected_plan';
  static const String planDateKey = 'tarang69_plan_date';
  static const String themeKey = 'tarang69_theme';

  final DateTime Function() _clock;
  final http.Client? _httpClient;

  ScheduleService({DateTime Function()? clock, http.Client? httpClient})
      : _clock = clock ?? DateTime.now,
        _httpClient = httpClient;

  FullScheduleData? scheduleData;
  String? _rawScheduleJson;
  String selectedPlanId = 'plan1';
  String? _lastActiveDateStr;

  ThemeMode themeMode = ThemeMode.system;

  int? simulatedHour;
  int? simulatedMinute;
  String? simulatedLabel;
  String? simulatedDayKey;

  DateTime get now => _clock();

  static String formatLocalDate(DateTime d) => TimeEngine.formatLocalDate(d);

  static (int, int)? parsePeriodRange(String? period) =>
      TimeEngine.parsePeriodRange(period);

  void setSimulatedTime(
    int? hour,
    int? minute, [
    String? label,
    String? dayKey,
  ]) {
    simulatedHour = hour;
    simulatedMinute = minute;
    simulatedLabel = label;
    simulatedDayKey = hour != null ? dayKey : null;
    updateWidget();
    notifyListeners();
  }

  Future<void> loadThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(themeKey);
      final resolved = _parseThemeMode(saved);
      if (resolved != themeMode) {
        themeMode = resolved;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading theme preference: $e');
    }
  }

  Future<void> toggleTheme(Brightness effectiveBrightness) async {
    final nextMode = effectiveBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    themeMode = nextMode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        themeKey,
        nextMode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (e) {
      debugPrint('Error saving theme preference: $e');
    }
  }

  ThemeMode _parseThemeMode(String? saved) {
    if (saved == 'dark') return ThemeMode.dark;
    if (saved == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  bool isRealWeekend() {
    final weekday = _clock().weekday;
    return weekday == DateTime.saturday || weekday == DateTime.sunday;
  }

  String getRealDayThaiName() {
    final weekday = _clock().weekday;
    switch (weekday) {
      case 1:
        return 'วันจันทร์';
      case 2:
        return 'วันอังคาร';
      case 3:
        return 'วันพุธ';
      case 4:
        return 'วันพฤหัสบดี';
      case 5:
        return 'วันศุกร์';
      case 6:
        return 'วันเสาร์';
      case 7:
        return 'วันอาทิตย์';
      default:
        return 'วันจันทร์';
    }
  }

  String? getActualTodayThaiKey() {
    if (simulatedHour != null && simulatedDayKey != null) {
      return simulatedDayKey;
    }
    return TimeEngine.getThaiWeekdayKey(_clock());
  }

  String getDefaultViewDayKey() {
    return getActualTodayThaiKey() ?? 'จันทร์';
  }

  ItemTimeRange getItemTimeRange(PeriodItem item, BellPlan plan) {
    final detail = TimeEngine.getDetailedTimeRange(item, plan);
    return ItemTimeRange(
      start: detail.start,
      end: detail.end,
      timeStr: detail.timeStr,
    );
  }

  PeriodRangeDetail getDetailedTimeRange(PeriodItem item, BellPlan plan) {
    return TimeEngine.getDetailedTimeRange(item, plan);
  }

  DayBounds getDayBounds([BellPlan? plan]) {
    return TimeEngine.getDayBounds(plan ?? resolveActivePlan());
  }

  WeekDatesInfo getWeekDates([DateTime? date]) {
    return TimeEngine.getWeekDates(
      date ?? _clock(),
      simulatedHour: simulatedHour,
      simulatedMinute: simulatedMinute,
      simulatedDayKey: simulatedDayKey,
    );
  }

  DayState computeDayState(String selectedDayKey, [DateTime? date]) {
    final data = scheduleData;
    final plan = resolveActivePlan(data);
    if (data == null || plan == null) {
      return TimeEngine.computeDayState(
        FullScheduleData(
          updatedAt: formatLocalDate(_clock()),
          dayOrder: TimeEngine.defaultDayOrder,
          schedule: const {},
          bellPlans: const {},
        ),
        BellPlan(
          id: 'plan1',
          name: 'แผน 1 (ปกติ)',
          shortName: 'แผน 1 ปกติ',
          desc: '',
          periods: const {},
        ),
        selectedDayKey,
        date ?? _clock(),
        simulatedHour: simulatedHour,
        simulatedMinute: simulatedMinute,
        simulatedDayKey: simulatedDayKey,
      );
    }
    return TimeEngine.computeDayState(
      data,
      plan,
      selectedDayKey,
      date ?? _clock(),
      simulatedHour: simulatedHour,
      simulatedMinute: simulatedMinute,
      simulatedDayKey: simulatedDayKey,
    );
  }

  BellPlan? resolveActivePlan([FullScheduleData? source]) {
    final target = source ?? scheduleData;
    if (target == null || target.bellPlans.isEmpty) return null;
    return target.bellPlans[selectedPlanId] ??
        target.bellPlans['plan1'] ??
        target.bellPlans.values.first;
  }

  FullScheduleData? _tryParseValidSchedule(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      final parsed = FullScheduleData.fromJson(decoded);
      if (parsed.schedule.isEmpty || parsed.bellPlans.isEmpty) return null;
      return parsed;
    } catch (e) {
      debugPrint('Error parsing schedule JSON: $e');
      return null;
    }
  }

  Future<FullScheduleData> loadSchedule() async {
    final todayStr = formatLocalDate(_clock());
    _lastActiveDateStr = todayStr;

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(themeKey);
      themeMode = _parseThemeMode(savedTheme);

      final savedPlan = prefs.getString(planKey);
      final savedDate = prefs.getString(planDateKey);
      if (savedDate != null && savedDate != todayStr) {
        selectedPlanId = 'plan1';
        await prefs.setString(planKey, 'plan1');
        await prefs.setString(planDateKey, todayStr);
      } else {
        selectedPlanId = savedPlan ?? 'plan1';
        if (savedDate == null) {
          await prefs.setString(planDateKey, todayStr);
        }
      }
    } catch (e) {
      debugPrint('Error loading SharedPreferences: $e');
    }

    // 1. Parse cached schedule if valid
    FullScheduleData? cachedData;
    String? cachedRaw;
    if (prefs != null) {
      final cachedJson = prefs.getString(cacheKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        cachedData = _tryParseValidSchedule(cachedJson);
        if (cachedData != null) {
          cachedRaw = cachedJson;
        }
      }
    }

    // 2. Parse bundled local asset
    FullScheduleData? assetData;
    String? assetRaw;
    try {
      final assetContent =
          await rootBundle.loadString('assets/data/schedule.json');
      assetData = _tryParseValidSchedule(assetContent);
      if (assetData != null) {
        assetRaw = assetContent;
      }
    } catch (e) {
      debugPrint('Error loading asset schedule: $e');
    }

    // 3. Pick whichever valid schedule has the newer updatedAt
    if (cachedData != null && assetData != null) {
      final cachedTime = DateTime.tryParse(cachedData.updatedAt);
      final assetTime = DateTime.tryParse(assetData.updatedAt);
      if (assetTime != null &&
          (cachedTime == null || assetTime.isAfter(cachedTime))) {
        scheduleData = assetData;
        _rawScheduleJson = assetRaw;
      } else {
        scheduleData = cachedData;
        _rawScheduleJson = cachedRaw;
      }
    } else if (cachedData != null) {
      scheduleData = cachedData;
      _rawScheduleJson = cachedRaw;
    } else if (assetData != null) {
      scheduleData = assetData;
      _rawScheduleJson = assetRaw;
    }

    // 4. Fallback dummy
    scheduleData ??= FullScheduleData(
      updatedAt: _clock().toIso8601String(),
      dayOrder: TimeEngine.defaultDayOrder,
      schedule: {
        'จันทร์':
            DaySchedule(name: 'วันจันทร์', en: 'Monday', colorClass: '', items: []),
        'อังคาร':
            DaySchedule(name: 'วันอังคาร', en: 'Tuesday', colorClass: '', items: []),
        'พุธ': DaySchedule(
            name: 'วันพุธ', en: 'Wednesday', colorClass: '', items: []),
        'พฤหัสบดี': DaySchedule(
            name: 'วันพฤหัสบดี', en: 'Thursday', colorClass: '', items: []),
        'ศุกร์':
            DaySchedule(name: 'วันศุกร์', en: 'Friday', colorClass: '', items: []),
      },
      bellPlans: {
        'plan1': BellPlan(
            id: 'plan1',
            name: 'แผน 1 (ปกติ)',
            shortName: 'แผน 1 ปกติ',
            desc: '',
            periods: {}),
      },
    );

    // 5. Remote update (non-blocking)
    fetchRemoteUpdate();

    // 6. Widget update
    try {
      await updateWidget();
    } catch (_) {}

    notifyListeners();
    return scheduleData!;
  }

  Future<bool> checkDateRollover() async {
    final todayStr = formatLocalDate(_clock());
    if (_lastActiveDateStr == null) {
      _lastActiveDateStr = todayStr;
      return false;
    }
    if (_lastActiveDateStr == todayStr) return false;

    _lastActiveDateStr = todayStr;
    selectedPlanId = 'plan1';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(planKey, 'plan1');
      await prefs.setString(planDateKey, todayStr);
    } catch (_) {}
    try {
      await updateWidget();
    } catch (_) {}
    notifyListeners();
    return true;
  }

  Future<void> setPlan(String planId) async {
    final todayStr = formatLocalDate(_clock());
    _lastActiveDateStr = todayStr;
    selectedPlanId = planId;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(planKey, planId);
      await prefs.setString(planDateKey, todayStr);
    } catch (_) {}
    try {
      await updateWidget();
    } catch (_) {}
  }

  Future<bool> fetchRemoteUpdate() async {
    try {
      final uri = Uri.parse(remoteJsonUrl);
      final client = _httpClient;
      final response = await (client != null ? client.get(uri) : http.get(uri))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final bodyStr = utf8.decode(response.bodyBytes);
        final parsed = _tryParseValidSchedule(bodyStr);
        if (parsed == null) {
          return false;
        }
        scheduleData = parsed;
        _rawScheduleJson = bodyStr;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(cacheKey, bodyStr);
        } catch (_) {}
        await updateWidget();
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('fetchRemoteUpdate error: $e');
    }
    return false;
  }

  CurrentPeriodStatus getCurrentStatus(String dayKey) {
    if (scheduleData == null) {
      return CurrentPeriodStatus(
        subjectName: 'ไม่มีข้อมูล',
        room: '-',
        timeStr: '-',
        teacher: '-',
        badge: '✨ พักผ่อน',
        nextSubject: '-',
        progressPercent: 0,
        activePeriodIndex: -1,
      );
    }

    final now = _clock();
    final isWeekend = (simulatedHour == null) && isRealWeekend();

    if (isWeekend) {
      return CurrentPeriodStatus(
        subjectName: 'วันหยุดสุดสัปดาห์ (${getRealDayThaiName()})',
        room: 'พักผ่อนตามอัธยาศัย',
        timeStr: 'Weekend Holiday',
        teacher: '-',
        badge: '🎉 วันหยุด',
        nextSubject: 'วันจันทร์เจอกันใหม่นะ!',
        laterSubject: 'ดูตารางเรียนวันจันทร์ล่วงหน้าได้',
        progressPercent: 100,
        activePeriodIndex: -1,
        remainingSeconds: 0,
        countdownText: '🎉 วันหยุด',
        isWeekend: true,
      );
    }

    final hour = simulatedHour ?? now.hour;
    final minute = simulatedMinute ?? now.minute;
    final second = simulatedHour != null ? 0 : now.second;
    final totalMins = hour * 60 + minute;
    final totalSecs = totalMins * 60 + second;

    final daySchedule = scheduleData!.schedule[dayKey];
    final plan = resolveActivePlan();

    if (daySchedule == null || plan == null || daySchedule.items.isEmpty) {
      return CurrentPeriodStatus(
        subjectName: 'ไม่มีข้อมูล',
        room: '-',
        timeStr: '-',
        teacher: '-',
        badge: '✨ พักผ่อน',
        nextSubject: '-',
        progressPercent: 0,
        activePeriodIndex: -1,
      );
    }

    // Resolve time range for every item in today's schedule
    final itemsWithTime = daySchedule.items.map((item) {
      return {
        'item': item,
        'time': getItemTimeRange(item, plan),
      };
    }).toList();

    final firstItem = itemsWithTime.first['item'] as PeriodItem;
    final firstTime = itemsWithTime.first['time'] as ItemTimeRange;
    final lastTime = itemsWithTime.last['time'] as ItemTimeRange;

    // 1. Before School
    if (totalMins < firstTime.start) {
      final remSecs = (firstTime.start * 60) - totalSecs;
      final remMins = (remSecs / 60).ceil();
      final nextName = firstItem.name ?? firstItem.title ?? 'คาบแรก';
      final nextCode =
          firstItem.code != null && firstItem.code != '-' ? ' (${firstItem.code})' : '';

      String later = '';
      if (itemsWithTime.length > 1) {
        final secondItem = itemsWithTime[1]['item'] as PeriodItem;
        later = 'ต่อไป: ${secondItem.name ?? secondItem.title ?? ''}';
      }

      return CurrentPeriodStatus(
        subjectName: 'ยังไม่เริ่มคาบเรียน',
        room: firstItem.room ?? 'ห้องเรียนประจำ',
        timeStr: 'เริ่ม ${firstTime.timeStr.split(" - ")[0]} น.',
        teacher: '-',
        badge: '⏰ กำลังจะเริ่ม',
        nextSubject: '$nextName$nextCode',
        laterSubject: later,
        progressPercent: 0,
        activePeriodIndex: -1,
        remainingSeconds: remSecs > 0 ? remSecs : 0,
        countdownText: '⏱ เริ่มใน $remMins น.',
        isBeforeSchool: true,
        code: null,
      );
    }

    // 2. After School (all periods ended)
    if (totalMins >= lastTime.end) {
      return CurrentPeriodStatus(
        subjectName: 'เลิกเรียนแล้ว 🎉',
        room: 'พักผ่อนตามอัธยาศัย',
        timeStr: 'หมดคาบเรียนวันนี้',
        teacher: '-',
        badge: '✨ พักผ่อน',
        nextSubject: 'พรุ่งนี้เจอกันใหม่นะ!',
        laterSubject: 'ดูตารางเรียนวันต่อไปได้',
        progressPercent: 100,
        activePeriodIndex: -1,
        remainingSeconds: 0,
        countdownText: '✨ เลิกเรียนแล้ว',
        isAfterSchool: true,
      );
    }

    // 3. During School (Check each period OR break!)
    for (int i = 0; i < itemsWithTime.length; i++) {
      final item = itemsWithTime[i]['item'] as PeriodItem;
      final timeInfo = itemsWithTime[i]['time'] as ItemTimeRange;
      final startSecs = timeInfo.start * 60;
      final endSecs = timeInfo.end * 60;

      if (totalSecs >= startSecs && totalSecs < endSecs) {
        final remSecs = endSecs - totalSecs;
        final remMins = (remSecs / 60).ceil();
        final durationSecs = endSecs - startSecs;
        final elapsedSecs = totalSecs - startSecs;
        final progress =
            durationSecs > 0 ? ((elapsedSecs / durationSecs) * 100).round().clamp(0, 100) : 50;

        final isBreak = item.type == 'break';
        final isLunch = isBreak &&
            (item.breakKey == 'lunch' ||
                item.title?.contains('กลางวัน') == true ||
                item.title?.contains('อาหาร') == true);

        String subjectName;
        String room;
        String badge;

        if (isBreak) {
          subjectName = item.title ?? (isLunch ? 'พักกลางวัน' : 'พักเบรก');
          room = item.room ?? (isLunch ? 'โรงอาหาร' : 'พักผ่อนตามอัธยาศัย');
          badge = isLunch ? '🍱 พักกลางวัน' : '☕ พักเบรก';
        } else {
          subjectName = item.name ?? item.title ?? 'กำลังเรียน';
          room = item.room ?? 'ห้องเรียนปกติ';
          badge = '🟢 กำลังเรียน';
        }

        String nextSub = 'คาบสุดท้ายของวันแล้ว 🎉';
        if (i + 1 < itemsWithTime.length) {
          final nextItem = itemsWithTime[i + 1]['item'] as PeriodItem;
          final nextTime = itemsWithTime[i + 1]['time'] as ItemTimeRange;
          final nextTimeStart = nextTime.timeStr.split(' - ')[0];
          final nextTitle = nextItem.name ?? nextItem.title ?? '';
          nextSub = '$nextTitle ($nextTimeStart น.)';
        }

        String laterSub = '';
        if (i + 2 < itemsWithTime.length) {
          final laterItem = itemsWithTime[i + 2]['item'] as PeriodItem;
          final laterTime = itemsWithTime[i + 2]['time'] as ItemTimeRange;
          final laterStart = laterTime.timeStr.split(' - ')[0];
          laterSub = 'ต่อไปอีก: ${laterItem.name ?? laterItem.title ?? ''} ($laterStart น.)';
        }

        return CurrentPeriodStatus(
          subjectName: subjectName,
          room: room,
          timeStr: timeInfo.timeStr,
          teacher: item.teacher ?? '-',
          badge: badge,
          nextSubject: nextSub,
          laterSubject: laterSub,
          progressPercent: progress,
          activePeriodIndex: i,
          remainingSeconds: remSecs > 0 ? remSecs : 0,
          countdownText: '⏱ เหลือ $remMins น.',
          code: item.code,
        );
      }
    }

    // Fallback if between gaps
    return CurrentPeriodStatus(
      subjectName: 'พักผ่อน',
      room: '-',
      timeStr: 'ระหว่างคาบ',
      teacher: '-',
      badge: '☕ พักเบรก',
      nextSubject: '-',
      progressPercent: 50,
      activePeriodIndex: -1,
      countdownText: '⏱ พักผ่อน',
    );
  }

  Future<void> updateWidget() async {
    try {
      final actualTodayKey = getActualTodayThaiKey();
      final status = getCurrentStatus(actualTodayKey ?? 'จันทร์');

      await WidgetService.updateWidgetData(
        subjectName: status.subjectName,
        subjectRoom: status.room,
        subjectTime: status.timeStr,
        subjectTeacher: status.teacher,
        statusBadge: status.badge,
        nextSubject: status.nextSubject,
        dayName: actualTodayKey != null ? 'วัน$actualTodayKey' : getRealDayThaiName(),
        progressPercent: status.progressPercent,
        countdownText: status.countdownText,
        laterSubject: status.laterSubject,
        scheduleJson: _rawScheduleJson,
        selectedPlanId: selectedPlanId,
        selectedPlanDate: formatLocalDate(_clock()),
        isSimulatedTime: simulatedHour != null,
      );
    } catch (e) {
      debugPrint('Error updating widget: $e');
    }
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarang69/models/schedule_model.dart';
import 'package:tarang69/services/schedule_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> rawScheduleJson;
  late FullScheduleData parsedData;

  setUpAll(() {
    final file = File('assets/data/schedule.json');
    rawScheduleJson =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    parsedData = FullScheduleData.fromJson(rawScheduleJson);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('schedule.json v2 schema parses categories, meta, and item fields', () {
    expect(parsedData.dayOrder.length, 5);
    expect(parsedData.schedule.containsKey('จันทร์'), isTrue);
    expect(parsedData.bellPlans.containsKey('plan1'), isTrue);
    expect(parsedData.meta?.classroom, 'ม.6/9');
    expect(parsedData.meta?.term, '2/2569');
    expect(parsedData.categories.length, 11);
    expect(parsedData.bellPlans['plan1']?.tag, 'ปกติ');

    final monItems = parsedData.schedule['จันทร์']!.items;
    expect(monItems[0].category, 'bio');
    expect(monItems[2].breakKey, 'break1');
    expect(monItems[3].isSpecialRoom, isTrue);
    expect(monItems[3].roomShort, 'ห้องคอม 6');
  });

  group('ScheduleService.getCurrentStatus', () {
    ScheduleService createServiceAt(DateTime time, {String planId = 'plan1'}) {
      return ScheduleService(
        clock: () => time,
        httpClient: MockClient((_) async => http.Response('', 404)),
      )
        ..scheduleData = parsedData
        ..selectedPlanId = planId;
    }

    test('before school on Monday shows upcoming first period and countdown',
        () {
      // Monday 2026-11-09 08:00:00 (20 minutes before 08:20)
      final service = createServiceAt(DateTime(2026, 11, 9, 8, 0, 0));
      final status = service.getCurrentStatus('จันทร์');

      expect(status.isBeforeSchool, isTrue);
      expect(status.isWeekend, isFalse);
      expect(status.isAfterSchool, isFalse);
      expect(status.remainingSeconds, 1200);
      expect(status.nextSubject, 'ชีวะ (ว33103)');
      expect(status.code, isNull);
      expect(status.teacher, '-');
    });

    test('during morning break (10:05) shows break status and double period next',
        () {
      final service = createServiceAt(DateTime(2026, 11, 9, 10, 5, 0));
      final status = service.getCurrentStatus('จันทร์');

      expect(status.badge, '☕ พักเบรก');
      expect(status.activePeriodIndex, 2);
      expect(status.remainingSeconds, 900);
      expect(status.nextSubject, 'วิชาคอมพิวเตอร์ (10.20 น.)');
    });

    test('during double period 3-4 (11:00) combines time range 10.20 - 12.00 น.',
        () {
      final service = createServiceAt(DateTime(2026, 11, 9, 11, 0, 0));
      final status = service.getCurrentStatus('จันทร์');

      expect(status.subjectName, 'วิชาคอมพิวเตอร์');
      expect(status.timeStr, '10.20 - 12.00 น.');
      expect(status.remainingSeconds, 3600);
      expect(status.activePeriodIndex, 3);
    });

    test('during lunch break (12:15) shows lunch badge and period 5 next', () {
      final service = createServiceAt(DateTime(2026, 11, 9, 12, 15, 0));
      final status = service.getCurrentStatus('จันทร์');

      expect(status.badge, '🍱 พักกลางวัน');
      expect(status.isAfterSchool, isFalse);
      expect(status.nextSubject, 'คณิตศาสตร์พื้นฐาน (12.50 น.)');
      expect(status.remainingSeconds, 35 * 60);
    });

    test('after school (16:10) shows after-school state', () {
      final service = createServiceAt(DateTime(2026, 11, 9, 16, 10, 0));
      final status = service.getCurrentStatus('จันทร์');

      expect(status.isAfterSchool, isTrue);
      expect(status.remainingSeconds, 0);
      expect(status.subjectName, 'เลิกเรียนแล้ว 🎉');
    });

    test('Saturday and Sunday return weekend holiday regardless of dayKey',
        () {
      final sat = createServiceAt(DateTime(2026, 11, 14, 10, 30, 0));
      final sun = createServiceAt(DateTime(2026, 11, 15, 10, 30, 0));

      expect(sat.getActualTodayThaiKey(), isNull);
      expect(sat.getCurrentStatus('จันทร์').isWeekend, isTrue);
      expect(sat.getCurrentStatus('จันทร์').subjectName, contains('วันเสาร์'));
      expect(sun.getCurrentStatus('จันทร์').isWeekend, isTrue);
      expect(sun.getCurrentStatus('จันทร์').subjectName, contains('วันอาทิตย์'));
    });

    test('plan4 extended lunch keeps lunch status at 12:30', () {
      final service =
          createServiceAt(DateTime(2026, 11, 9, 12, 30, 0), planId: 'plan4');
      final status = service.getCurrentStatus('จันทร์');

      expect(status.badge, '🍱 พักกลางวัน');
      expect(status.timeStr, '11.20 - 13.10 น.');
      expect(status.remainingSeconds, 40 * 60);
    });

    test('plan2 assembly-after-school ends at 15:10', () {
      final service =
          createServiceAt(DateTime(2026, 11, 9, 15, 10, 0), planId: 'plan2');
      final status = service.getCurrentStatus('จันทร์');

      expect(status.isAfterSchool, isTrue);
    });
  });

  group('TimeEngine v2 logic', () {
    test('getWeekDates computes Mon-Fri dates for weekday, Saturday, and Sunday',
        () {
      // Wednesday 2026-11-11 -> week Mon 9..Fri 13 Nov
      final wedWeek = TimeEngine.getWeekDates(DateTime(2026, 11, 11, 9, 0));
      expect(wedWeek.isWeekend, isFalse);
      expect(wedWeek.todayKey, 'พุธ');
      expect(wedWeek.days[0].dateNum, 9);
      expect(wedWeek.days[2].isToday, isTrue);
      expect(wedWeek.days[4].dateNum, 13);

      // Saturday 2026-11-14 -> upcoming Mon 16..Fri 20 Nov
      final satWeek = TimeEngine.getWeekDates(DateTime(2026, 11, 14, 10, 0));
      expect(satWeek.isWeekend, isTrue);
      expect(satWeek.todayKey, isNull);
      expect(satWeek.days[0].dateNum, 16);
      expect(satWeek.days.any((d) => d.isToday), isFalse);

      // Sunday 2026-11-15 -> upcoming Mon 16..Fri 20 Nov
      final sunWeek = TimeEngine.getWeekDates(DateTime(2026, 11, 15, 10, 0));
      expect(sunWeek.isWeekend, isTrue);
      expect(sunWeek.days[0].dateNum, 16);
    });

    test('computeDayState distinguishes today, pastDay, futureDay, and weekend',
        () {
      // Wednesday 2026-11-11 10:30
      final now = DateTime(2026, 11, 11, 10, 30, 0);
      final plan1 = parsedData.bellPlans['plan1']!;

      final wedState =
          TimeEngine.computeDayState(parsedData, plan1, 'พุธ', now);
      expect(wedState.dayRelation, DayRelation.today);
      expect(wedState.currentTimeOffsetPct, isNotNull);
      expect(wedState.nowNext.status, NowNextStatus.inProgress);

      final monState =
          TimeEngine.computeDayState(parsedData, plan1, 'จันทร์', now);
      expect(monState.dayRelation, DayRelation.pastDay);
      expect(monState.currentTimeOffsetPct, isNull);
      expect(monState.nowNext.status, NowNextStatus.pastDay);

      final friState =
          TimeEngine.computeDayState(parsedData, plan1, 'ศุกร์', now);
      expect(friState.dayRelation, DayRelation.futureDay);
      expect(friState.currentTimeOffsetPct, isNull);
      expect(friState.nowNext.status, NowNextStatus.futureDay);

      final satState = TimeEngine.computeDayState(
        parsedData,
        plan1,
        'จันทร์',
        DateTime(2026, 11, 14, 10, 30),
      );
      expect(satState.dayRelation, DayRelation.weekend);
      expect(satState.currentTimeOffsetPct, isNull);
      expect(satState.nowNext.status, NowNextStatus.weekend);
    });

    test('computeDayState propagates Plan 4 extended lunch title', () {
      final plan4 = parsedData.bellPlans['plan4']!;
      final state = TimeEngine.computeDayState(
        parsedData,
        plan4,
        'จันทร์',
        DateTime(2026, 11, 9, 12, 30, 0),
      );
      expect(state.nowNext.status, NowNextStatus.inProgress);
      expect(state.nowNext.currentTimeInfo?.title,
          'พักเที่ยง / กิจกรรม (1 ชม. 50 น.)');
    });

    test('matchesFilter handles all, special_room, and category filters', () {
      final bioItem = parsedData.schedule['จันทร์']!.items[0];
      final compItem = parsedData.schedule['จันทร์']!.items[3];

      expect(TimeEngine.matchesFilter(bioItem, 'all'), isTrue);
      expect(TimeEngine.matchesFilter(bioItem, 'special_room'), isFalse);
      expect(TimeEngine.matchesFilter(compItem, 'special_room'), isTrue);
      expect(TimeEngine.matchesFilter(bioItem, 'category:bio'), isTrue);
      expect(TimeEngine.matchesFilter(compItem, 'category:bio'), isFalse);
    });

    test('bell plan auto-resets to plan1 when stored date is a previous day',
        () async {
      SharedPreferences.setMockInitialValues({
        ScheduleService.planKey: 'plan4',
        ScheduleService.planDateKey: '2026-11-08',
      });

      var now = DateTime(2026, 11, 9, 8, 30);
      final service = ScheduleService(
        clock: () => now,
        httpClient: MockClient((_) async => http.Response('', 404)),
      );
      await service.loadSchedule();

      expect(service.selectedPlanId, 'plan1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ScheduleService.planDateKey), '2026-11-09');

      await service.setPlan('plan3');
      expect(service.selectedPlanId, 'plan3');

      now = DateTime(2026, 11, 10, 0, 1);
      final rolled = await service.checkDateRollover();
      expect(rolled, isTrue);
      expect(service.selectedPlanId, 'plan1');
    });
  });

  test(
      'fetchRemoteUpdate parses Thai UTF-8 payload and updates scheduleData + cache',
      () async {
    final modified =
        jsonDecode(jsonEncode(rawScheduleJson)) as Map<String, dynamic>;
    modified['schedule']['จันทร์']['items'][0]['name'] = 'ดาราศาสตร์';

    final service = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
      httpClient: MockClient((_) async => http.Response.bytes(
            utf8.encode(jsonEncode(modified)),
            200,
          )),
    );

    final ok = await service.fetchRemoteUpdate();
    expect(ok, isTrue);
    expect(service.scheduleData!.schedule['จันทร์']!.items[0].name, 'ดาราศาสตร์');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ScheduleService.cacheKey), contains('ดาราศาสตร์'));
  });

  test('parsePeriodRange handles single, double, triple, and invalid periods',
      () {
    expect(ScheduleService.parsePeriodRange('คาบที่ 1 (08.20 - 09.10 น.)'),
        (1, 1));
    expect(ScheduleService.parsePeriodRange('คาบที่ 3 - 4 (10.20 - 12.00 น.)'),
        (3, 4));
    expect(ScheduleService.parsePeriodRange('คาบที่ 6 - 8 (13.40 - 16.10 น.)'),
        (6, 8));
    expect(ScheduleService.parsePeriodRange(null), isNull);
    expect(ScheduleService.parsePeriodRange('กิจกรรม'), isNull);
  });

  test(
      'ScheduleService syncs raw schedule JSON, plan ID, and simulation state to HomeWidget',
      () async {
    final savedWidgetData = <String, dynamic>{};
    const channel = MethodChannel('home_widget');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'saveWidgetData') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        savedWidgetData[args['id'] as String] = args['data'];
        return true;
      }
      if (call.method == 'updateWidget') {
        return true;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final service = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 10, 5, 0),
      httpClient: MockClient((_) async => http.Response('', 500)),
    );

    await service.loadSchedule();
    await Future<void>.delayed(Duration.zero);

    expect(savedWidgetData['selected_plan_id'], 'plan1');
    expect(savedWidgetData['simulated_active'], isFalse);
    final widgetJson =
        jsonDecode(savedWidgetData['schedule_json'] as String) as Map<String, dynamic>;
    expect(widgetJson['schedule']['จันทร์']['items'][0]['name'], 'ชีวะ');

    await service.setPlan('plan4');
    expect(savedWidgetData['selected_plan_id'], 'plan4');

    service.setSimulatedTime(12, 30, 'Test Lunch');
    await pumpEventQueue();
    expect(savedWidgetData['simulated_active'], isTrue);
  });

  test('invalid selectedPlanId falls back to plan1 instead of returning empty data',
      () {
    final service = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
      httpClient: MockClient((_) async => http.Response('', 404)),
    )
      ..scheduleData = parsedData
      ..selectedPlanId = 'plan99';

    final status = service.getCurrentStatus('จันทร์');
    expect(status.subjectName, 'ชีวะ');
    expect(service.resolveActivePlan()?.id, 'plan1');
  });

  test(
      'fetchRemoteUpdate rejects empty or incomplete schedule payload without overwriting cache',
      () async {
    final service = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
      httpClient: MockClient(
          (_) async => http.Response('{"schedule":{},"bellPlans":{}}', 200)),
    )..scheduleData = parsedData;

    final ok = await service.fetchRemoteUpdate();
    expect(ok, isFalse);
    expect(service.scheduleData!.schedule['จันทร์']!.items[0].name, 'ชีวะ');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ScheduleService.cacheKey), isNull);
  });

  test(
      'loadSchedule prefers bundled asset when cached updatedAt is older, and keeps newer cache',
      () async {
    final olderCache =
        jsonDecode(jsonEncode(rawScheduleJson)) as Map<String, dynamic>;
    olderCache['updatedAt'] = '2026-10-01T00:00:00.000Z';
    olderCache['schedule']['จันทร์']['items'][0]['name'] = 'วิชาแคชเก่า';
    SharedPreferences.setMockInitialValues({
      ScheduleService.cacheKey: jsonEncode(olderCache),
    });

    final olderCacheService = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
      httpClient: MockClient((_) async => http.Response('', 404)),
    );
    await olderCacheService.loadSchedule();
    expect(
        olderCacheService.scheduleData!.schedule['จันทร์']!.items[0].name, 'ชีวะ');

    final newerCache =
        jsonDecode(jsonEncode(rawScheduleJson)) as Map<String, dynamic>;
    newerCache['updatedAt'] = '2026-12-20T00:00:00.000Z';
    newerCache['schedule']['จันทร์']['items'][0]['name'] = 'วิชาแคชใหม่กว่า';
    SharedPreferences.setMockInitialValues({
      ScheduleService.cacheKey: jsonEncode(newerCache),
    });

    final newerCacheService = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
      httpClient: MockClient((_) async => http.Response('', 404)),
    );
    await newerCacheService.loadSchedule();
    expect(newerCacheService.scheduleData!.schedule['จันทร์']!.items[0].name,
        'วิชาแคชใหม่กว่า');
  });
}

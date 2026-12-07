import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tarang69/main.dart';
import 'package:tarang69/models/schedule_model.dart';
import 'package:tarang69/services/schedule_service.dart';
import 'package:tarang69/widgets/now_next_banner.dart';
import 'package:tarang69/widgets/plan_bottom_sheet.dart';
import 'package:tarang69/widgets/schedule_sheets.dart';

Future<void> _pumpUntilLoaded(WidgetTester tester) async {
  for (int i = 0; i < 80 && find.text('รายวัน').evaluate().isEmpty; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
  }
}

ScheduleService _createOfflineService({DateTime Function()? clock}) {
  return ScheduleService(
    clock: clock,
    httpClient: MockClient((_) async => http.Response('', 404)),
  );
}

void main() {
  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Tarang69App smoke test renders Apple HIG header and views',
      (WidgetTester tester) async {
    final scheduleService = _createOfflineService();
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    expect(find.byType(Tarang69App), findsOneWidget);
    expect(find.text('TARANG69'), findsOneWidget);
    expect(find.text('ม.6/9'), findsOneWidget);
    expect(find.text('รายวัน'), findsOneWidget);
    expect(find.text('สัปดาห์'), findsOneWidget);
  });

  testWidgets('Mobile weekly view shows 5-day agenda and opens daily on tap',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 9, 30),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    await tester.tap(find.text('สัปดาห์'));
    await tester.pump();

    expect(find.text('วันจันทร์'), findsOneWidget);
    expect(find.text('วันพุธ'), findsOneWidget);
    expect(find.text('คาบอิสระ (3 คาบ)'), findsOneWidget);

    await tester.ensureVisible(find.text('วันพุธ'));
    await tester.tap(find.text('วันพุธ'));
    await tester.pump();

    expect(find.textContaining('วันพุธ · 11 พ.ย.'), findsOneWidget);
  });

  testWidgets('Desktop weekly view shows 5-column time-grid without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 9, 30),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    await tester.tap(find.text('สัปดาห์'));
    await tester.pump();

    expect(find.text('เวลา'), findsOneWidget);
    expect(find.text('วันจันทร์'), findsOneWidget);
    expect(find.text('วันศุกร์'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Switching weekday updates Daily NowNextBanner while Weekly stays locked to today',
      (WidgetTester tester) async {
    // Monday 09:30 -> Period 2: ภาษาอังกฤษอ่าน-เขียน
    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 9, 30),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    final bannerBefore =
        tester.widget<NowNextBanner>(find.byType(NowNextBanner));
    expect(bannerBefore.dayState.nowNext.status, NowNextStatus.inProgress);
    expect(bannerBefore.dayState.nowNext.currentItem?.name, 'ภาษาอังกฤษอ่าน-เขียน');

    // Switch tab to Tuesday (10 Nov)
    await tester.tap(find.text('10'));
    await tester.pump();

    expect(find.text('ตารางล่วงหน้า'), findsOneWidget);
    expect(find.text('กลับไปวันนี้'), findsOneWidget);
    expect(find.text('วันอังคาร · 10 พ.ย.'), findsOneWidget);

    // Switch to Weekly -> banner stays locked to Monday's live period
    await tester.tap(find.text('สัปดาห์'));
    await tester.pump();

    final weeklyBanner =
        tester.widget<NowNextBanner>(find.byType(NowNextBanner));
    expect(weeklyBanner.dayState.nowNext.status, NowNextStatus.inProgress);
    expect(weeklyBanner.dayState.nowNext.currentItem?.name, 'ภาษาอังกฤษอ่าน-เขียน');
  });

  testWidgets(
      'HomeScreen refreshes automatically when background fetchRemoteUpdate finishes',
      (WidgetTester tester) async {
    final modified = jsonDecode(
        File('assets/data/schedule.json').readAsStringSync()) as Map<String, dynamic>;
    modified['schedule']['จันทร์']['items'][0]['name'] = 'ดาราศาสตร์ออนไลน์';

    final responseCompleter = Completer<http.Response>();
    final scheduleService = ScheduleService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
      httpClient: MockClient((_) => responseCompleter.future),
    );

    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    expect(
      tester.widget<NowNextBanner>(find.byType(NowNextBanner)).dayState.nowNext.currentItem?.name,
      'ชีวะ',
    );

    responseCompleter.complete(
      http.Response.bytes(utf8.encode(jsonEncode(modified)), 200),
    );
    for (int i = 0;
        i < 80 &&
            tester
                    .widget<NowNextBanner>(find.byType(NowNextBanner))
                    .dayState
                    .nowNext
                    .currentItem
                    ?.name !=
                'ดาราศาสตร์ออนไลน์';
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump();
    }

    expect(
      tester.widget<NowNextBanner>(find.byType(NowNextBanner)).dayState.nowNext.currentItem?.name,
      'ดาราศาสตร์ออนไลน์',
    );
  });

  testWidgets(
      'NowNextBanner renders long teacher name without RenderFlex overflow on 320px width',
      (WidgetTester tester) async {
    final raw = jsonDecode(
        File('assets/data/schedule.json').readAsStringSync()) as Map<String, dynamic>;
    raw['schedule']['จันทร์']['items'][3]['teacher'] =
        'ครูผู้สอนชื่อยาวมากพิเศษสำหรับทดสอบหน้าจอแคบ';
    final parsed = FullScheduleData.fromJson(raw);
    final dayState = TimeEngine.computeDayState(
      parsed,
      parsed.bellPlans['plan1']!,
      'จันทร์',
      DateTime(2026, 11, 9, 11, 0),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: NowNextBanner(
              dayState: dayState,
              daySchedule: parsed.schedule['จันทร์'],
              selectedDayKey: 'จันทร์',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen renders cleanly without overflow on 320x640 viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 11, 0),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Morning break displays break status and live countdown',
      (WidgetTester tester) async {
    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 10, 5),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    expect(find.textContaining('กำลังพัก'), findsOneWidget);
    expect(find.textContaining('เหลือ 15:00'), findsWidgets);
  });

  testWidgets('Before school shows prepare status and first subject',
      (WidgetTester tester) async {
    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 8, 0),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    expect(find.text('เตรียมตัวเข้าเรียน'), findsOneWidget);
    expect(find.text('คาบแรก: ชีวะ'), findsOneWidget);
  });

  testWidgets('Tapping a timeline subject opens SubjectDetailSheet',
      (WidgetTester tester) async {
    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 11, 0),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    await tester.tap(find.text('วิชาคอมพิวเตอร์').last);
    await tester.pumpAndSettle();

    expect(find.byType(SubjectDetailSheet), findsOneWidget);
    expect(find.text('ครูผู้สอน'), findsOneWidget);
    expect(find.text('ห้องเรียน'), findsOneWidget);
    expect(find.text('ห้องคอม 6'), findsWidgets);
  });

  testWidgets('FilterBottomSheet filters special room subjects and clears',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    await tester.tap(find.text('กรองวิชา'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('เฉพาะวิชาเดินเรียน (ห้องพิเศษ)'));
    await tester.pumpAndSettle();

    expect(find.text('กำลังกรอง: เฉพาะวิชาเดินเรียน (ห้องพิเศษ)'), findsOneWidget);

    await tester.tap(find.text('ล้างตัวกรอง'));
    await tester.pump();

    expect(find.text('กำลังกรอง: เฉพาะวิชาเดินเรียน (ห้องพิเศษ)'), findsNothing);
  });

  testWidgets('Theme toggle switches between Light and Dark mode',
      (WidgetTester tester) async {
    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    expect(
      Theme.of(tester.element(find.text('TARANG69'))).brightness,
      Brightness.light,
    );

    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('TARANG69'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('PlanBottomSheet renders without overflow on 320x360 viewport',
      (WidgetTester tester) async {
    final raw = jsonDecode(
        File('assets/data/schedule.json').readAsStringSync()) as Map<String, dynamic>;
    final parsed = FullScheduleData.fromJson(raw);

    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: PlanBottomSheet(
              plans: parsed.bellPlans,
              currentPlanId: 'plan1',
              onPlanSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('แผนที่ 4: กิจกรรมช่วงพักเที่ยง'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Exact alarm permission banner renders on Android when denied and can be dismissed',
      (WidgetTester tester) async {
    const channel = MethodChannel('com.example.tarang69/exact_alarm');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'canScheduleExactAlarms') return false;
      if (call.method == 'openExactAlarmSettings') return true;
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      final scheduleService = _createOfflineService(
        clock: () => DateTime(2026, 11, 9, 8, 30),
      );
      await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
      await _pumpUntilLoaded(tester);

      expect(find.text('ตั้งค่า'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();

      expect(find.text('ตั้งค่า'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets(
      'PlanBottomSheet highlights fallback plan1 when cached selectedPlanId is unknown',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      ScheduleService.planKey: 'plan99',
    });
    final scheduleService = _createOfflineService(
      clock: () => DateTime(2026, 11, 9, 8, 30),
    );
    await tester.pumpWidget(Tarang69App(scheduleService: scheduleService));
    await _pumpUntilLoaded(tester);

    await tester.tap(find.text('แผน 1 ปกติ'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });
}

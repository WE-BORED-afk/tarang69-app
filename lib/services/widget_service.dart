import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

class WidgetService {
  static const String appGroupId = 'group.com.example.tarang69';
  static const String androidWidgetName = 'Tarang69WidgetProvider';
  static const String iOSWidgetName = 'Tarang69Widget';
  static const MethodChannel _exactAlarmChannel =
      MethodChannel('com.example.tarang69/exact_alarm');

  static Future<bool> canScheduleExactAlarms() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      final result = await _exactAlarmChannel.invokeMethod<bool>('canScheduleExactAlarms');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openExactAlarmSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _exactAlarmChannel.invokeMethod<void>('openExactAlarmSettings');
    } catch (_) {}
  }

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (_) {}
  }

  static Future<void> updateWidgetData({
    required String subjectName,
    required String subjectRoom,
    required String subjectTime,
    required String subjectTeacher,
    required String statusBadge,
    required String nextSubject,
    required String dayName,
    required int progressPercent,
    String? countdownText,
    String? laterSubject,
    String? scheduleJson,
    String? selectedPlanId,
    String? selectedPlanDate,
    bool isSimulatedTime = false,
  }) async {
    if (kIsWeb) return;
    try {
      await HomeWidget.saveWidgetData<String>('subject_name', subjectName);
      await HomeWidget.saveWidgetData<String>('subject_room', subjectRoom);
      await HomeWidget.saveWidgetData<String>('subject_time', subjectTime);
      await HomeWidget.saveWidgetData<String>('subject_teacher', subjectTeacher);
      await HomeWidget.saveWidgetData<String>('status_badge', statusBadge);
      await HomeWidget.saveWidgetData<String>('next_subject', nextSubject);
      await HomeWidget.saveWidgetData<String>('day_name', dayName);
      await HomeWidget.saveWidgetData<int>('progress_percent', progressPercent);
      if (countdownText != null) {
        await HomeWidget.saveWidgetData<String>('countdown_text', countdownText);
      }
      if (laterSubject != null) {
        await HomeWidget.saveWidgetData<String>('later_subject', laterSubject);
      }
      if (scheduleJson != null) {
        await HomeWidget.saveWidgetData<String>('schedule_json', scheduleJson);
      }
      if (selectedPlanId != null) {
        await HomeWidget.saveWidgetData<String>('selected_plan_id', selectedPlanId);
      }
      if (selectedPlanDate != null) {
        await HomeWidget.saveWidgetData<String>('selected_plan_date', selectedPlanDate);
      }
      await HomeWidget.saveWidgetData<bool>('simulated_active', isSimulatedTime);

      await HomeWidget.updateWidget(
        name: androidWidgetName,
        androidName: androidWidgetName,
        iOSName: iOSWidgetName,
      );
    } catch (_) {}
  }
}

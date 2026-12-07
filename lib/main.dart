import 'dart:async';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/schedule_service.dart';
import 'services/widget_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Run app immediately so Android never stays on the white splash screen
  final scheduleService = ScheduleService();
  runApp(Tarang69App(scheduleService: scheduleService));

  // Initialize widget service in background safely
  scheduleMicrotask(() async {
    try {
      await WidgetService.init();
    } catch (e) {
      debugPrint('WidgetService init error: $e');
    }
  });
}

class Tarang69App extends StatelessWidget {
  final ScheduleService scheduleService;

  const Tarang69App({super.key, required this.scheduleService});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: scheduleService,
      builder: (context, _) {
        return MaterialApp(
          title: 'TARANG69 — ตารางเรียน ม.6/9',
          debugShowCheckedModeBanner: false,
          theme: TarangTheme.light(),
          darkTheme: TarangTheme.dark(),
          themeMode: scheduleService.themeMode,
          home: HomeScreen(scheduleService: scheduleService),
        );
      },
    );
  }
}

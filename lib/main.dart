import 'package:flutter/material.dart';

import 'database/app_database.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/reminder_service.dart';
import 'state/tracker_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = TrackerController(
    database: AppDatabase(),
    reminderScheduler: LocalNotificationReminderService(),
  );
  await controller.initialize();
  runApp(ProgressTrackerApp(controller: controller));
}

class ProgressTrackerApp extends StatelessWidget {
  const ProgressTrackerApp({
    super.key,
    required this.controller,
  });

  final TrackerController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Class 12 Boards Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: controller.isLoading
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : controller.isOnboarded
                  ? HomeScreen(controller: controller)
                  : LoginScreen(controller: controller),
        );
      },
    );
  }
}

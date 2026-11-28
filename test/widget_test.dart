import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:progress_tracker_boards/data/syllabus_data.dart';
import 'package:progress_tracker_boards/database/app_database.dart';
import 'package:progress_tracker_boards/main.dart';
import 'package:progress_tracker_boards/models/tracker_models.dart';
import 'package:progress_tracker_boards/services/reminder_service.dart';
import 'package:progress_tracker_boards/state/tracker_controller.dart';

class _FakeReminderScheduler implements ReminderScheduler {
  final List<ReminderItem> synced = [];
  final List<int> cancelled = [];
  final List<ReminderItem> snoozed = [];
  final List<ReminderItem> tested = [];

  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<void> cancelReminder(int id) async {
    cancelled.add(id);
  }

  @override
  void dispose() {}

  @override
  Future<void> initialize({
    void Function(ReminderPayload payload)? onForegroundSnooze,
  }) async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleSnooze(ReminderItem reminder) async {
    snoozed.add(reminder);
  }

  @override
  Future<void> sendInstantTestNotification(ReminderItem reminder) async {
    tested.add(reminder);
  }

  @override
  Future<void> syncReminder(ReminderItem reminder) async {
    synced.add(reminder);
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SQLite database & domain logic', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds exact chapter counts (14 Physics, 10 Chem, 13 Maths)', () async {
      final boards = await db.getSubjectBoards(SubjectKey.values);
      final map = {for (final b in boards) b.subjectKey: b};

      expect(map[SubjectKey.physics]!.totalChapters, 14);
      expect(map[SubjectKey.chemistry]!.totalChapters, 10);
      expect(map[SubjectKey.maths]!.totalChapters, 13);
    });

    test('sets One Shot (1 lecture), edits lecture count & preserves completions',
        () async {
      final boards = await db.getSubjectBoards([SubjectKey.physics]);
      final ch1 = boards.first.chapters.first;

      // Set to 1 (One Shot) and mark completed
      await db.setChapterLectureCount(ch1.id, 1);
      var updated = (await db.getSubjectBoards([SubjectKey.physics]))
          .first
          .chapters
          .first;
      expect(updated.isOneShot, isTrue);
      expect(updated.lectures.length, 1);

      await db.setLectureCompleted(updated.lectures.first.id, true);
      updated = (await db.getSubjectBoards([SubjectKey.physics]))
          .first
          .chapters
          .first;
      expect(updated.progress, 1.0);
      expect(updated.isCompleted, isTrue);

      // Edit lecture count up to 4 -> Lecture 1 stays completed, 2..4 pending
      await db.setChapterLectureCount(ch1.id, 4);
      updated = (await db.getSubjectBoards([SubjectKey.physics]))
          .first
          .chapters
          .first;
      expect(updated.totalLectures, 4);
      expect(updated.lectures.length, 4);
      expect(updated.completedLectures, 1);
      expect(updated.progress, closeTo(0.25, 0.001));

      // Edit lecture count down to 2 -> Lecture 1 stays completed
      await db.setChapterLectureCount(ch1.id, 2);
      updated = (await db.getSubjectBoards([SubjectKey.physics]))
          .first
          .chapters
          .first;
      expect(updated.totalLectures, 2);
      expect(updated.completedLectures, 1);
      expect(updated.progress, closeTo(0.5, 0.001));
    });

    test('persists user profile, dark mode, and reminders', () async {
      await db.setDarkMode(true);
      expect(await db.getDarkMode(), isTrue);

      await db.saveUserProfile(
        const UserProfile(
          name: 'Riya',
          examSchedule: ExamSchedule.preBoard1,
          selectedSubjects: SubjectKey.values,
        ),
      );
      final profile = await db.getUserProfile();
      expect(profile?.name, 'Riya');
      expect(profile?.examSchedule, ExamSchedule.preBoard1);
      expect(profile?.selectedSubjects.length, 3);

      final savedReminder = await db.upsertReminder(
        const ReminderItem(
          title: 'Physics Revision',
          subjectScope: 'physics',
          frequency: ReminderFrequency.weekly,
          hour: 20,
          minute: 30,
          weekday: DateTime.sunday,
          snoozeSeconds: 10,
        ),
      );
      expect(savedReminder.id, isNotNull);

      final loaded = await db.getReminders();
      expect(loaded.length, 1);
      expect(loaded.first.snoozeSeconds, 10);
      expect(loaded.first.frequency, ReminderFrequency.weekly);
    });
  });

  group('UI & user workflow tests', () {
    late AppDatabase db;
    late _FakeReminderScheduler scheduler;
    late TrackerController controller;

    setUp(() async {
      db = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      scheduler = _FakeReminderScheduler();
      controller = TrackerController(
        database: db,
        reminderScheduler: scheduler,
      );
      await controller.initialize();
    });

    tearDown(() async {
      controller.dispose();
      await db.close();
    });

    Future<void> flushAsyncAndPump(
      WidgetTester tester, {
      bool Function()? until,
      Duration duration = const Duration(milliseconds: 350),
    }) async {
      for (var i = 0; i < 150; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 16));
        if (until != null && until()) break;
        if (until == null && i >= 6) break;
      }
      await tester.pump(duration);
    }

    Future<void> tapVisible(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
    }

    testWidgets('Login screen -> Home dashboard -> Chapter One Shot -> Theme toggle',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(ProgressTrackerApp(controller: controller));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Login screen matches diagram elements
      expect(find.text('12th Science Stream Only'), findsOneWidget);
      expect(find.text('Only three subjects supported'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('Chemistry'), findsOneWidget);

      // Verify exam schedule dropdown only has the two requested options
      await tapVisible(
        tester,
        find.byType(DropdownButtonFormField<ExamSchedule>),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pre-Board 1'), findsOneWidget);
      expect(find.text('CBSE Boards 2026–27'), findsWidgets);
      await tester.tap(find.text('Pre-Board 1').last);
      await tester.pump(const Duration(milliseconds: 300));

      // Enter name & Continue
      await tester.enterText(find.byType(TextFormField), 'Aarav');
      await tapVisible(tester, find.text('Continue'));
      await flushAsyncAndPump(
        tester,
        until: () =>
            controller.isOnboarded && controller.subjectBoards.length == 3,
      );

      // Verify Home Screen with Top Pie Chart & Subject Bars
      expect(find.text('Hi, Aarav'), findsOneWidget);
      expect(find.text('Overall Syllabus Overview'), findsOneWidget);
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('Chemistry'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);

      // Toggle Dark Mode & back
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await flushAsyncAndPump(tester, until: () => controller.isDarkMode);
      expect(controller.isDarkMode, isTrue);
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);

      // Expand Physics subject dropdown -> expand Chapter 1 -> choose 1 (One Shot)
      await tapVisible(tester, find.text('Physics'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Electric Charges and Fields'), findsOneWidget);

      await tapVisible(tester, find.text('Electric Charges and Fields'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tapVisible(tester, find.byType(DropdownButtonFormField<int>).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('1 (One Shot)').last);
      await flushAsyncAndPump(
        tester,
        until: () => controller.totalLecturesCount == 1,
      );

      expect(find.text('One Shot (Lecture 1)'), findsOneWidget);
      expect(find.text('ONE SHOT'), findsOneWidget);

      // Tap lecture sub-bar to mark completed (turns green & updates progress)
      await tapVisible(tester, find.text('One Shot (Lecture 1)'));
      await flushAsyncAndPump(
        tester,
        until: () => controller.completedLecturesCount == 1,
        duration: const Duration(milliseconds: 650),
      );

      expect(find.text('Completed'), findsOneWidget);
      expect(controller.completedChaptersCount, 1);

      // Edit lecture count from 1 (One Shot) to 3 via Edit button
      await tapVisible(tester, find.text('Edit').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('3').last);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Save'));
      await flushAsyncAndPump(
        tester,
        until: () => controller.totalLecturesCount == 3,
      );

      expect(find.text('Lecture 2'), findsOneWidget);
      expect(find.text('Lecture 3'), findsOneWidget);

      // Scroll back to top and confirm pie chart summary reflects 1/3 completed lectures
      await tester.drag(find.byType(ListView).first, const Offset(0, 600));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1 / 3'), findsOneWidget);

      // Navigate to Reminders screen & create a reminder with 10s snooze
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Study Reminders & Snooze'), findsOneWidget);

      await tester.tap(find.text('New Reminder'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tapVisible(tester, find.text('Weekly'));
      await tester.pump(const Duration(milliseconds: 200));
      await tapVisible(tester, find.text('10s'));
      await tester.pump(const Duration(milliseconds: 200));
      await tapVisible(tester, find.text('Save Reminder'));
      await flushAsyncAndPump(
        tester,
        until: () => controller.reminders.isNotEmpty,
      );

      expect(find.text('Board Exam Study Session'), findsOneWidget);
      expect(find.text('Snooze: 10 sec'), findsOneWidget);
      expect(scheduler.synced.length, 1);
    });
  });
}

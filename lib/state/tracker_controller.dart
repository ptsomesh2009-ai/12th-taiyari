import 'package:flutter/material.dart';

import '../data/syllabus_data.dart';
import '../database/app_database.dart';
import '../models/tracker_models.dart';
import '../services/reminder_service.dart';

class TrackerController extends ChangeNotifier {
  TrackerController({
    required AppDatabase database,
    required ReminderScheduler reminderScheduler,
  })  : _db = database,
        _remindersService = reminderScheduler;

  final AppDatabase _db;
  final ReminderScheduler _remindersService;

  bool _isLoading = true;
  bool _isDarkMode = false;
  UserProfile? _userProfile;
  List<SubjectBoard> _subjectBoards = const [];
  List<ReminderItem> _reminders = const [];
  bool _notificationsEnabled = true;

  bool get isLoading => _isLoading;
  bool get isDarkMode => _isDarkMode;
  UserProfile? get userProfile => _userProfile;
  bool get isOnboarded => _userProfile != null;
  List<SubjectBoard> get subjectBoards => _subjectBoards;
  List<ReminderItem> get reminders => _reminders;
  bool get notificationsEnabled => _notificationsEnabled;

  int get activeRemindersCount =>
      _reminders.where((r) => r.isEnabled).length;

  int get totalChaptersCount =>
      _subjectBoards.fold(0, (sum, s) => sum + s.totalChapters);

  int get completedChaptersCount =>
      _subjectBoards.fold(0, (sum, s) => sum + s.completedChapters);

  int get totalLecturesCount =>
      _subjectBoards.fold(0, (sum, s) => sum + s.totalLectures);

  int get completedLecturesCount =>
      _subjectBoards.fold(0, (sum, s) => sum + s.completedLectures);

  double get overallProgress {
    if (_subjectBoards.isEmpty) return 0.0;
    final totalChapters = totalChaptersCount;
    if (totalChapters == 0) return 0.0;
    final weightedSum = _subjectBoards.fold<double>(
      0.0,
      (sum, board) => sum + board.chapters.fold<double>(0.0, (s, c) => s + c.progress),
    );
    return (weightedSum / totalChapters).clamp(0.0, 1.0);
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _remindersService.initialize();
      _notificationsEnabled = await _remindersService.areNotificationsEnabled();
    } catch (_) {
      _notificationsEnabled = false;
    }

    _isDarkMode = await _db.getDarkMode();
    _userProfile = await _db.getUserProfile();
    if (_userProfile != null) {
      _subjectBoards = await _db.getSubjectBoards(
        _userProfile!.selectedSubjects,
      );
    }
    _reminders = await _db.getReminders();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    await _db.setDarkMode(_isDarkMode);
  }

  Future<void> completeOnboarding({
    required String name,
    required ExamSchedule examSchedule,
    required List<SubjectKey> selectedSubjects,
  }) async {
    final subjects =
        selectedSubjects.isEmpty ? SubjectKey.values.toList() : selectedSubjects;
    final profile = UserProfile(
      name: name.trim(),
      examSchedule: examSchedule,
      selectedSubjects: subjects,
    );
    await _db.saveUserProfile(profile);
    final boards = await _db.getSubjectBoards(subjects);
    _userProfile = profile;
    _subjectBoards = boards;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required ExamSchedule examSchedule,
    required List<SubjectKey> selectedSubjects,
  }) async {
    await completeOnboarding(
      name: name,
      examSchedule: examSchedule,
      selectedSubjects: selectedSubjects,
    );
  }

  Future<void> setChapterLectureCount(int chapterId, int count) async {
    await _db.setChapterLectureCount(chapterId, count);
    await _reloadBoards();
  }

  Future<void> toggleLectureCompleted(int lectureId, bool completed) async {
    await _db.setLectureCompleted(lectureId, completed);
    await _reloadBoards();
  }

  Future<void> _reloadBoards() async {
    final profile = _userProfile;
    if (profile == null) return;
    _subjectBoards = await _db.getSubjectBoards(profile.selectedSubjects);
    notifyListeners();
  }

  Future<bool> requestNotificationPermissions() async {
    final granted = await _remindersService.requestPermissions();
    _notificationsEnabled = await _remindersService.areNotificationsEnabled();
    notifyListeners();
    return granted;
  }

  Future<ReminderItem> saveReminder(ReminderItem reminder) async {
    if (reminder.isEnabled) {
      await _remindersService.requestPermissions();
      _notificationsEnabled = await _remindersService.areNotificationsEnabled();
    }
    final saved = await _db.upsertReminder(reminder);
    await _remindersService.syncReminder(saved);
    _reminders = await _db.getReminders();
    notifyListeners();
    return saved;
  }

  Future<void> toggleReminder(ReminderItem reminder) async {
    final next = reminder.copyWith(isEnabled: !reminder.isEnabled);
    await saveReminder(next);
  }

  Future<void> deleteReminder(int id) async {
    await _remindersService.cancelReminder(id);
    await _db.deleteReminder(id);
    _reminders = await _db.getReminders();
    notifyListeners();
  }

  Future<void> snoozeReminder(ReminderItem reminder) async {
    await _remindersService.requestPermissions();
    await _remindersService.scheduleSnooze(reminder);
  }

  Future<void> sendTestNotification(ReminderItem reminder) async {
    await _remindersService.requestPermissions();
    _notificationsEnabled = await _remindersService.areNotificationsEnabled();
    await _remindersService.sendInstantTestNotification(reminder);
    notifyListeners();
  }

  @override
  void dispose() {
    _remindersService.dispose();
    super.dispose();
  }
}

import '../data/syllabus_data.dart';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.examSchedule,
    required this.selectedSubjects,
  });

  final String name;
  final ExamSchedule examSchedule;
  final List<SubjectKey> selectedSubjects;

  UserProfile copyWith({
    String? name,
    ExamSchedule? examSchedule,
    List<SubjectKey>? selectedSubjects,
  }) {
    return UserProfile(
      name: name ?? this.name,
      examSchedule: examSchedule ?? this.examSchedule,
      selectedSubjects: selectedSubjects ?? this.selectedSubjects,
    );
  }
}

class LectureItem {
  const LectureItem({
    required this.id,
    required this.chapterId,
    required this.lectureNumber,
    required this.isCompleted,
    this.completedAt,
  });

  final int id;
  final int chapterId;
  final int lectureNumber;
  final bool isCompleted;
  final DateTime? completedAt;

  factory LectureItem.fromMap(Map<String, Object?> map) {
    final completedRaw = map['completed_at'] as String?;
    return LectureItem(
      id: map['id'] as int,
      chapterId: map['chapter_id'] as int,
      lectureNumber: map['lecture_number'] as int,
      isCompleted: (map['is_completed'] as int) == 1,
      completedAt: completedRaw != null && completedRaw.isNotEmpty
          ? DateTime.tryParse(completedRaw)
          : null,
    );
  }

  LectureItem copyWith({bool? isCompleted, DateTime? completedAt}) {
    return LectureItem(
      id: id,
      chapterId: chapterId,
      lectureNumber: lectureNumber,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

class ChapterItem {
  const ChapterItem({
    required this.id,
    required this.subjectKey,
    required this.chapterNumber,
    required this.title,
    required this.totalLectures,
    required this.lectures,
  });

  final int id;
  final SubjectKey subjectKey;
  final int chapterNumber;
  final String title;
  final int totalLectures;
  final List<LectureItem> lectures;

  bool get isOneShot => totalLectures == 1;

  int get completedLectures => lectures.where((l) => l.isCompleted).length;

  double get progress {
    if (totalLectures <= 0) return 0.0;
    return (completedLectures / totalLectures).clamp(0.0, 1.0);
  }

  bool get isCompleted => totalLectures > 0 && completedLectures == totalLectures;

  ChapterItem copyWith({
    int? totalLectures,
    List<LectureItem>? lectures,
  }) {
    return ChapterItem(
      id: id,
      subjectKey: subjectKey,
      chapterNumber: chapterNumber,
      title: title,
      totalLectures: totalLectures ?? this.totalLectures,
      lectures: lectures ?? this.lectures,
    );
  }
}

class SubjectBoard {
  const SubjectBoard({
    required this.subjectKey,
    required this.chapters,
  });

  final SubjectKey subjectKey;
  final List<ChapterItem> chapters;

  int get totalChapters => chapters.length;

  int get completedChapters => chapters.where((c) => c.isCompleted).length;

  int get configuredChapters =>
      chapters.where((c) => c.totalLectures > 0).length;

  int get totalLectures =>
      chapters.fold(0, (sum, c) => sum + c.totalLectures);

  int get completedLectures =>
      chapters.fold(0, (sum, c) => sum + c.completedLectures);

  /// Weighted equally across all chapters in the subject so completing 1
  /// chapter out of 14 accurately shows ~7.1% rather than 100%.
  double get progress {
    if (chapters.isEmpty) return 0.0;
    final total = chapters.fold<double>(0.0, (sum, c) => sum + c.progress);
    return (total / chapters.length).clamp(0.0, 1.0);
  }
}

enum ReminderFrequency {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly');

  const ReminderFrequency(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static ReminderFrequency fromKey(String key) {
    return ReminderFrequency.values.firstWhere(
      (f) => f.storageKey == key,
      orElse: () => ReminderFrequency.daily,
    );
  }
}

class ReminderItem {
  const ReminderItem({
    this.id,
    required this.title,
    required this.subjectScope,
    required this.frequency,
    required this.hour,
    required this.minute,
    this.weekday = 1,
    this.dayOfMonth = 1,
    this.snoozeSeconds = 300,
    this.isEnabled = true,
  });

  static const int minSnoozeSeconds = 10;
  static const int maxSnoozeSeconds = 36000; // 10 hours

  final int? id;
  final String title;
  final String subjectScope; // 'all' or SubjectKey.key
  final ReminderFrequency frequency;
  final int hour; // 0..23
  final int minute; // 0..59
  final int weekday; // DateTime.monday (1) .. DateTime.sunday (7)
  final int dayOfMonth; // 1..31
  final int snoozeSeconds; // 10..36000
  final bool isEnabled;

  String get formattedTime {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h12:$m $period';
  }

  String get scheduleSummary {
    switch (frequency) {
      case ReminderFrequency.daily:
        return 'Daily at $formattedTime';
      case ReminderFrequency.weekly:
        return 'Every ${_weekdayName(weekday)} at $formattedTime';
      case ReminderFrequency.monthly:
        return 'Monthly on Day $dayOfMonth at $formattedTime';
    }
  }

  static String _weekdayName(int weekday) {
    const names = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];
    return names[(weekday - 1).clamp(0, 6)];
  }

  factory ReminderItem.fromMap(Map<String, Object?> map) {
    return ReminderItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      subjectScope: map['subject_key'] as String,
      frequency: ReminderFrequency.fromKey(map['frequency'] as String),
      hour: map['hour'] as int,
      minute: map['minute'] as int,
      weekday: map['weekday'] as int,
      dayOfMonth: map['day_of_month'] as int,
      snoozeSeconds: (map['snooze_seconds'] as int)
          .clamp(minSnoozeSeconds, maxSnoozeSeconds),
      isEnabled: (map['is_enabled'] as int) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'subject_key': subjectScope,
      'frequency': frequency.storageKey,
      'hour': hour,
      'minute': minute,
      'weekday': weekday,
      'day_of_month': dayOfMonth,
      'snooze_seconds': snoozeSeconds.clamp(minSnoozeSeconds, maxSnoozeSeconds),
      'is_enabled': isEnabled ? 1 : 0,
    };
  }

  ReminderItem copyWith({
    int? id,
    String? title,
    String? subjectScope,
    ReminderFrequency? frequency,
    int? hour,
    int? minute,
    int? weekday,
    int? dayOfMonth,
    int? snoozeSeconds,
    bool? isEnabled,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subjectScope: subjectScope ?? this.subjectScope,
      frequency: frequency ?? this.frequency,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      weekday: weekday ?? this.weekday,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      snoozeSeconds: (snoozeSeconds ?? this.snoozeSeconds)
          .clamp(minSnoozeSeconds, maxSnoozeSeconds),
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}

class SnoozeFormatter {
  SnoozeFormatter._();

  static String readable(int seconds) {
    final clamped =
        seconds.clamp(ReminderItem.minSnoozeSeconds, ReminderItem.maxSnoozeSeconds);
    if (clamped < 60) {
      return '$clamped sec';
    }
    if (clamped < 3600) {
      final mins = clamped ~/ 60;
      final remSec = clamped % 60;
      return remSec == 0 ? '$mins min' : '$mins min $remSec sec';
    }
    final hrs = clamped ~/ 3600;
    final remMin = (clamped % 3600) ~/ 60;
    return remMin == 0 ? '$hrs hr' : '$hrs hr $remMin min';
  }

  static String compact(int seconds) {
    final clamped =
        seconds.clamp(ReminderItem.minSnoozeSeconds, ReminderItem.maxSnoozeSeconds);
    if (clamped < 60) return '${clamped}s';
    if (clamped < 3600) {
      final m = clamped ~/ 60;
      final s = clamped % 60;
      return s == 0 ? '${m}m' : '${m}m ${s}s';
    }
    final h = clamped ~/ 3600;
    final m = (clamped % 3600) ~/ 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }
}

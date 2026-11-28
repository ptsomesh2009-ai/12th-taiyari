import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../data/syllabus_data.dart';
import '../models/tracker_models.dart';

class AppDatabase {
  AppDatabase({
    DatabaseFactory? databaseFactoryOverride,
    this.customPath,
  }) : _factory = databaseFactoryOverride;

  static const int _dbVersion = 1;
  static const String _dbName = 'class12_boards_tracker.db';
  static const String _darkModeSettingKey = 'is_dark_mode';

  final DatabaseFactory? _factory;
  final String? customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;

    final options = OpenDatabaseOptions(
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _onCreate,
    );

    if (_factory != null) {
      final path = customPath ?? inMemoryDatabasePath;
      _db = await _factory.openDatabase(path, options: options);
    } else {
      final dbDir = await getDatabasesPath();
      final path = customPath ?? p.join(dbDir, _dbName);
      _db = await openDatabase(
        path,
        version: options.version,
        onConfigure: options.onConfigure,
        onCreate: options.onCreate,
      );
    }
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        name TEXT NOT NULL,
        exam_schedule TEXT NOT NULL,
        selected_subjects TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE chapters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_key TEXT NOT NULL,
        chapter_number INTEGER NOT NULL,
        title TEXT NOT NULL,
        total_lectures INTEGER NOT NULL DEFAULT 0
      );
    ''');

    await db.execute('''
      CREATE INDEX idx_chapters_subject ON chapters (subject_key, chapter_number);
    ''');

    await db.execute('''
      CREATE TABLE lectures (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chapter_id INTEGER NOT NULL,
        lecture_number INTEGER NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        FOREIGN KEY (chapter_id) REFERENCES chapters (id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE INDEX idx_lectures_chapter ON lectures (chapter_id, lecture_number);
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        subject_key TEXT NOT NULL,
        frequency TEXT NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        weekday INTEGER NOT NULL DEFAULT 1,
        day_of_month INTEGER NOT NULL DEFAULT 1,
        snooze_seconds INTEGER NOT NULL DEFAULT 300,
        is_enabled INTEGER NOT NULL DEFAULT 1
      );
    ''');

    // Seed official CBSE Class 12 chapters (14 Physics, 10 Chemistry, 13 Maths)
    final batch = db.batch();
    for (final entry in SyllabusData.chaptersBySubject.entries) {
      final subjectKey = entry.key.key;
      final titles = entry.value;
      for (var i = 0; i < titles.length; i++) {
        batch.insert('chapters', {
          'subject_key': subjectKey,
          'chapter_number': i + 1,
          'title': titles[i],
          'total_lectures': 0,
        });
      }
    }
    await batch.commit(noResult: true);
  }

  Future<bool> getDarkMode() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [_darkModeSettingKey],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    return rows.first['value'] == '1';
  }

  Future<void> setDarkMode(bool isDarkMode) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {
        'key': _darkModeSettingKey,
        'value': isDarkMode ? '1' : '0',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserProfile?> getUserProfile() async {
    final db = await database;
    final rows = await db.query('user_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;

    final row = rows.first;
    final rawSubjects = (row['selected_subjects'] as String)
        .split(',')
        .where((s) => s.trim().isNotEmpty)
        .map(SubjectKey.fromKey)
        .toList();

    return UserProfile(
      name: row['name'] as String,
      examSchedule: ExamSchedule.fromLabel(row['exam_schedule'] as String),
      selectedSubjects: rawSubjects.isEmpty ? SubjectKey.values : rawSubjects,
    );
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final db = await database;
    await db.insert(
      'user_profile',
      {
        'id': 1,
        'name': profile.name.trim(),
        'exam_schedule': profile.examSchedule.label,
        'selected_subjects':
            profile.selectedSubjects.map((s) => s.key).join(','),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SubjectBoard>> getSubjectBoards(
    List<SubjectKey> selectedSubjects,
  ) async {
    final db = await database;
    final chapterRows = await db.query(
      'chapters',
      orderBy: 'subject_key ASC, chapter_number ASC',
    );
    final lectureRows = await db.query(
      'lectures',
      orderBy: 'chapter_id ASC, lecture_number ASC',
    );

    final lecturesByChapter = <int, List<LectureItem>>{};
    for (final row in lectureRows) {
      final lecture = LectureItem.fromMap(row);
      lecturesByChapter.putIfAbsent(lecture.chapterId, () => []).add(lecture);
    }

    final chaptersBySubject = <SubjectKey, List<ChapterItem>>{};
    for (final row in chapterRows) {
      final subjectKey = SubjectKey.fromKey(row['subject_key'] as String);
      final id = row['id'] as int;
      final chapter = ChapterItem(
        id: id,
        subjectKey: subjectKey,
        chapterNumber: row['chapter_number'] as int,
        title: row['title'] as String,
        totalLectures: row['total_lectures'] as int,
        lectures: lecturesByChapter[id] ?? const [],
      );
      chaptersBySubject.putIfAbsent(subjectKey, () => []).add(chapter);
    }

    return selectedSubjects
        .map(
          (key) => SubjectBoard(
            subjectKey: key,
            chapters: chaptersBySubject[key] ?? const [],
          ),
        )
        .toList();
  }

  /// Sets or edits the number of lectures for a chapter while preserving the
  /// completion status of existing lectures within the new range.
  Future<void> setChapterLectureCount(int chapterId, int count) async {
    final safeCount = count.clamp(0, 200);
    final db = await database;

    await db.transaction((txn) async {
      await txn.update(
        'chapters',
        {'total_lectures': safeCount},
        where: 'id = ?',
        whereArgs: [chapterId],
      );

      final existingRows = await txn.query(
        'lectures',
        where: 'chapter_id = ?',
        whereArgs: [chapterId],
        orderBy: 'lecture_number ASC',
      );
      final currentCount = existingRows.length;

      if (safeCount == 0) {
        await txn.delete(
          'lectures',
          where: 'chapter_id = ?',
          whereArgs: [chapterId],
        );
      } else if (safeCount > currentCount) {
        final batch = txn.batch();
        for (var num = currentCount + 1; num <= safeCount; num++) {
          batch.insert('lectures', {
            'chapter_id': chapterId,
            'lecture_number': num,
            'is_completed': 0,
            'completed_at': null,
          });
        }
        await batch.commit(noResult: true);
      } else if (safeCount < currentCount) {
        await txn.delete(
          'lectures',
          where: 'chapter_id = ? AND lecture_number > ?',
          whereArgs: [chapterId, safeCount],
        );
      }
    });
  }

  Future<void> setLectureCompleted(int lectureId, bool isCompleted) async {
    final db = await database;
    await db.update(
      'lectures',
      {
        'is_completed': isCompleted ? 1 : 0,
        'completed_at': isCompleted ? DateTime.now().toIso8601String() : null,
      },
      where: 'id = ?',
      whereArgs: [lectureId],
    );
  }

  Future<List<ReminderItem>> getReminders() async {
    final db = await database;
    final rows = await db.query('reminders', orderBy: 'id DESC');
    return rows.map(ReminderItem.fromMap).toList();
  }

  Future<ReminderItem> upsertReminder(ReminderItem reminder) async {
    final db = await database;
    if (reminder.id == null) {
      final id = await db.insert('reminders', reminder.toMap());
      return reminder.copyWith(id: id);
    }
    await db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
    return reminder;
  }

  Future<void> deleteReminder(int id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

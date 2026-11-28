import 'package:flutter/material.dart';

import '../state/tracker_controller.dart';
import '../widgets/subject_board_card.dart';
import '../widgets/syllabus_pie_chart.dart';
import 'login_screen.dart';
import 'reminders_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
  });

  final TrackerController controller;

  void _openReminders(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RemindersScreen(controller: controller),
      ),
    );
  }

  void _openProfileEditor(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(
          controller: controller,
          isEditing: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = controller.userProfile!;
    final isDark = controller.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _openProfileEditor(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, ${profile.name}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${profile.examSchedule.label} • 12th Science',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Study Reminders',
                onPressed: () => _openReminders(context),
                icon: const Icon(Icons.notifications_outlined),
              ),
              if (controller.activeRemindersCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${controller.activeRemindersCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            onPressed: controller.toggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SyllabusPieChartCard(
            overallProgress: controller.overallProgress,
            subjects: controller.subjectBoards,
            completedChapters: controller.completedChaptersCount,
            totalChapters: controller.totalChaptersCount,
            completedLectures: controller.completedLecturesCount,
            totalLectures: controller.totalLecturesCount,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'Subjects',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tap a subject to open chapters',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final board in controller.subjectBoards)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SubjectBoardCard(
                key: ValueKey('subject-${board.subjectKey.key}'),
                board: board,
                onSetLectureCount: controller.setChapterLectureCount,
                onToggleLecture: controller.toggleLectureCompleted,
              ),
            ),
        ],
      ),
    );
  }
}

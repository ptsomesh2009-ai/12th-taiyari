import 'package:flutter/material.dart';

import '../models/tracker_models.dart';
import '../theme/app_theme.dart';
import 'chapter_dropdown_tile.dart';
import 'liquid_progress_bar.dart';

class SubjectBoardCard extends StatefulWidget {
  const SubjectBoardCard({
    super.key,
    required this.board,
    required this.onSetLectureCount,
    required this.onToggleLecture,
  });

  final SubjectBoard board;
  final Future<void> Function(int chapterId, int count) onSetLectureCount;
  final Future<void> Function(int lectureId, bool completed) onToggleLecture;

  @override
  State<SubjectBoardCard> createState() => _SubjectBoardCardState();
}

class _SubjectBoardCardState extends State<SubjectBoardCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final board = widget.board;
    final subject = board.subjectKey;
    final pct = (board.progress * 100).round();
    final statusColor = LiquidProgressPalette.colorForProgress(board.progress);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: subject.accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            subject.icon,
                            color: subject.accentColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subject.label,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${board.completedChapters}/${board.totalChapters} Chapters • '
                                '${board.completedLectures}/${board.totalLectures} Lectures',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.68),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$pct%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: statusColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LiquidProgressBar(
                      progress: board.progress,
                      height: 18,
                      showPercentageLabel: true,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _isExpanded
                  ? Column(
                      children: [
                        const SizedBox(height: 4),
                        for (final chapter in board.chapters)
                          ChapterDropdownTile(
                            key: ValueKey('chapter-${chapter.id}'),
                            chapter: chapter,
                            onSetLectureCount: (count) =>
                                widget.onSetLectureCount(chapter.id, count),
                            onToggleLecture: widget.onToggleLecture,
                          ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

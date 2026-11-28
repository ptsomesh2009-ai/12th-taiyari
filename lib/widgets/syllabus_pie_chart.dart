import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/tracker_models.dart';
import '../theme/app_theme.dart';

class SyllabusPieChartCard extends StatelessWidget {
  const SyllabusPieChartCard({
    super.key,
    required this.overallProgress,
    required this.subjects,
    required this.completedChapters,
    required this.totalChapters,
    required this.completedLectures,
    required this.totalLectures,
  });

  final double overallProgress;
  final List<SubjectBoard> subjects;
  final int completedChapters;
  final int totalChapters;
  final int completedLectures;
  final int totalLectures;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pct = (overallProgress * 100).round();
    final remainingColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Overall Syllabus Overview',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: LiquidProgressPalette.colorForProgress(overallProgress)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$pct% Done',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: LiquidProgressPalette.colorForProgress(
                        overallProgress,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: overallProgress.clamp(0.0, 1.0)),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, animatedOverall, _) {
                    return SizedBox(
                      width: 132,
                      height: 132,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(132),
                            painter: _SyllabusPiePainter(
                              subjects: subjects,
                              totalChapters: totalChapters,
                              remainingColor: remainingColor,
                              scaleFactor: overallProgress <= 0
                                  ? 0.0
                                  : (animatedOverall / overallProgress)
                                      .clamp(0.0, 1.0),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${(animatedOverall * 100).round()}%',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Syllabus',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StatLine(
                        icon: Icons.menu_book_rounded,
                        label: 'Chapters Done',
                        value: '$completedChapters / $totalChapters',
                      ),
                      const SizedBox(height: 8),
                      _StatLine(
                        icon: Icons.play_circle_outline_rounded,
                        label: 'Lectures Done',
                        value: totalLectures == 0
                            ? '0 set'
                            : '$completedLectures / $totalLectures',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final board in subjects)
                            _SubjectLegendPill(
                              color: board.subjectKey.accentColor,
                              label:
                                  '${board.subjectKey.shortLabel} ${(board.progress * 100).round()}%',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant,
            ),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _ColorStageDot(
                  color: LiquidProgressPalette.red,
                  label: '0–25% Start',
                ),
                _ColorStageDot(
                  color: LiquidProgressPalette.yellow,
                  label: '25–55% Building',
                ),
                _ColorStageDot(
                  color: LiquidProgressPalette.lightGreenVibrant,
                  label: '55–85% Strong',
                ),
                _ColorStageDot(
                  color: LiquidProgressPalette.green,
                  label: '85–100% Ready',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 17, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SubjectLegendPill extends StatelessWidget {
  const _SubjectLegendPill({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorStageDot extends StatelessWidget {
  const _ColorStageDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
  }
}

class _SyllabusPiePainter extends CustomPainter {
  _SyllabusPiePainter({
    required this.subjects,
    required this.totalChapters,
    required this.remainingColor,
    required this.scaleFactor,
  });

  final List<SubjectBoard> subjects;
  final int totalChapters;
  final Color remainingColor;
  final double scaleFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = 22.0;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final trackPaint = Paint()
      ..color = remainingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    if (totalChapters <= 0) return;

    var startAngle = -math.pi / 2;
    for (final board in subjects) {
      final boardWeight = board.chapters.fold<double>(
        0.0,
        (sum, c) => sum + c.progress,
      );
      final fraction = (boardWeight / totalChapters) * scaleFactor;
      if (fraction <= 0.0005) continue;

      final sweepAngle = fraction * math.pi * 2;
      final paint = Paint()
        ..color = board.subjectKey.accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _SyllabusPiePainter oldDelegate) {
    return oldDelegate.scaleFactor != scaleFactor ||
        oldDelegate.remainingColor != remainingColor ||
        oldDelegate.subjects != subjects ||
        oldDelegate.totalChapters != totalChapters;
  }
}

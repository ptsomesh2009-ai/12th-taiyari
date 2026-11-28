import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/tracker_models.dart';
import 'liquid_progress_bar.dart';

class ChapterDropdownTile extends StatefulWidget {
  const ChapterDropdownTile({
    super.key,
    required this.chapter,
    required this.onSetLectureCount,
    required this.onToggleLecture,
  });

  final ChapterItem chapter;
  final Future<void> Function(int count) onSetLectureCount;
  final Future<void> Function(int lectureId, bool completed) onToggleLecture;

  @override
  State<ChapterDropdownTile> createState() => _ChapterDropdownTileState();
}

class _ChapterDropdownTileState extends State<ChapterDropdownTile> {
  bool _isExpanded = false;

  Future<void> _handleDropdownChoice(int? selected) async {
    if (selected == null) return;
    if (selected == -1) {
      await _openEditLectureCountDialog();
      return;
    }
    await widget.onSetLectureCount(selected);
    if (mounted && !_isExpanded) {
      setState(() => _isExpanded = true);
    }
  }

  Future<void> _openEditLectureCountDialog() async {
    final controller = TextEditingController(
      text: widget.chapter.totalLectures > 0
          ? '${widget.chapter.totalLectures}'
          : '1',
    );
    String? errorText;

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Lectures for Ch ${widget.chapter.chapterNumber}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.chapter.title,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      labelText: 'Number of lectures',
                      hintText: 'Enter 1 for One Shot, or e.g. 8',
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final preset in const [1, 3, 5, 8, 12])
                        ActionChip(
                          label: Text(preset == 1 ? '1 (One Shot)' : '$preset'),
                          onPressed: () {
                            controller.text = '$preset';
                            setDialogState(() => errorText = null);
                          },
                        ),
                    ],
                  ),
                ],
              ),
              actions: [
                if (widget.chapter.totalLectures > 0)
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(0),
                    child: const Text('Clear'),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final parsed = int.tryParse(controller.text.trim());
                    if (parsed == null || parsed < 1 || parsed > 100) {
                      setDialogState(() {
                        errorText = 'Enter a number from 1 to 100';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(parsed);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      await widget.onSetLectureCount(result);
      if (mounted && result > 0 && !_isExpanded) {
        setState(() => _isExpanded = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final chapter = widget.chapter;
    final pct = (chapter.progress * 100).round();

    final nestedBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final borderColor =
        isDark ? const Color(0xFF263348) : const Color(0xFFE2E8F0);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: nestedBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: chapter.isCompleted
                              ? const Color(0xFF16A34A).withValues(alpha: 0.18)
                              : theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          chapter.chapterNumber.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: chapter.isCompleted
                                ? const Color(0xFF16A34A)
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chapter.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (chapter.isOneShot)
                                  Container(
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2563EB)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'ONE SHOT',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF2563EB),
                                      ),
                                    ),
                                  ),
                                Flexible(
                                  child: Text(
                                    chapter.totalLectures == 0
                                        ? 'No lectures set'
                                        : '${chapter.completedLectures}/${chapter.totalLectures} Lectures • $pct%',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.68),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (chapter.totalLectures > 0)
                        IconButton(
                          tooltip: 'Edit lectures',
                          visualDensity: VisualDensity.compact,
                          onPressed: _openEditLectureCountDialog,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                        ),
                      Icon(
                        _isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LiquidProgressBar(
                    progress: chapter.progress,
                    height: 11,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          height: 14,
                          color: borderColor,
                        ),
                        _LectureCountSelectorRow(
                          currentCount: chapter.totalLectures,
                          onSelected: _handleDropdownChoice,
                          onEditPressed: _openEditLectureCountDialog,
                        ),
                        if (chapter.lectures.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          for (final lecture in chapter.lectures)
                            _LectureSubBar(
                              lecture: lecture,
                              isOneShot: chapter.isOneShot,
                              onTap: () => widget.onToggleLecture(
                                lecture.id,
                                !lecture.isCompleted,
                              ),
                            ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _LectureCountSelectorRow extends StatelessWidget {
  const _LectureCountSelectorRow({
    required this.currentCount,
    required this.onSelected,
    required this.onEditPressed,
  });

  final int currentCount;
  final ValueChanged<int?> onSelected;
  final VoidCallback onEditPressed;

  static const List<int> _presets = [
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    12,
    15,
    20,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dropdownValue = _presets.contains(currentCount) ? currentCount : null;

    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: dropdownValue,
            isExpanded: true,
            isDense: true,
            decoration: InputDecoration(
              labelText: 'No. of Lectures',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              hintText: currentCount > 0
                  ? '$currentCount lectures'
                  : 'Select lectures',
            ),
            items: [
              for (final count in _presets)
                DropdownMenuItem<int>(
                  value: count,
                  child: Text(
                    count == 1 ? '1 (One Shot)' : '$count Lectures',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              const DropdownMenuItem<int>(
                value: -1,
                child: Text(
                  'Custom number...',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            onChanged: onSelected,
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: onEditPressed,
          icon: const Icon(Icons.edit_rounded, size: 16),
          label: const Text('Edit'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

class _LectureSubBar extends StatelessWidget {
  const _LectureSubBar({
    required this.lecture,
    required this.isOneShot,
    required this.onTap,
  });

  final LectureItem lecture;
  final bool isOneShot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final completed = lecture.isCompleted;
    final label = isOneShot
        ? 'One Shot (Lecture 1)'
        : 'Lecture ${lecture.lectureNumber}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFE2E8F0).withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: completed
                      ? const Color(0xFF16A34A)
                      : (isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFCBD5E1)),
                ),
              ),
              child: Stack(
                children: [
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    widthFactor: completed ? 1.0 : 0.0,
                    heightFactor: 1.0,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF4ADE80),
                            Color(0xFF16A34A),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(
                          completed
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: completed
                              ? Colors.white
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: completed
                                  ? Colors.white
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: completed
                                ? Colors.white.withValues(alpha: 0.22)
                                : theme.colorScheme.primary
                                    .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            completed ? 'Completed' : 'Mark Done',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: completed
                                  ? Colors.white
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

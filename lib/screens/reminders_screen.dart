import 'package:flutter/material.dart';

import '../data/syllabus_data.dart';
import '../models/tracker_models.dart';
import '../state/tracker_controller.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({
    super.key,
    required this.controller,
  });

  final TrackerController controller;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  Future<void> _openEditor([ReminderItem? existing]) async {
    final saved = await showModalBottomSheet<ReminderItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ReminderEditorSheet(existing: existing),
    );

    if (saved != null) {
      await widget.controller.saveReminder(saved);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Reminder saved (${saved.scheduleSummary}, Snooze ${SnoozeFormatter.readable(saved.snoozeSeconds)})',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final reminders = widget.controller.reminders;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Study Reminders & Snooze',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                tooltip: widget.controller.isDarkMode
                    ? 'Switch to Light Theme'
                    : 'Switch to Dark Theme',
                onPressed: widget.controller.toggleTheme,
                icon: Icon(
                  widget.controller.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_alarm_rounded),
            label: const Text('New Reminder'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (!widget.controller.notificationsEnabled)
                Card(
                  color: const Color(0xFFFEF3C7),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_off_outlined,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Enable Android notifications so study reminders and snoozes can alert you.',
                            style: TextStyle(
                              color: Color(0xFF78350F),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed:
                              widget.controller.requestNotificationPermissions,
                          child: const Text('Allow'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!widget.controller.notificationsEnabled)
                const SizedBox(height: 12),
              if (reminders.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.alarm_add_rounded,
                          size: 46,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No Reminders Yet',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Set Daily, Weekly, or Monthly study reminders with custom snooze durations from 10 seconds to 10 hours.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add First Reminder'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final reminder in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReminderCard(
                      reminder: reminder,
                      onToggle: () => widget.controller.toggleReminder(reminder),
                      onEdit: () => _openEditor(reminder),
                      onDelete: () {
                        if (reminder.id != null) {
                          widget.controller.deleteReminder(reminder.id!);
                        }
                      },
                      onSnoozeNow: () async {
                        await widget.controller.snoozeReminder(reminder);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Snoozed "${reminder.title}" for ${SnoozeFormatter.readable(reminder.snoozeSeconds)}',
                              ),
                            ),
                          );
                      },
                      onTestNow: () async {
                        await widget.controller.sendTestNotification(reminder);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Test notification sent! Tap Snooze on it to test re-alert.',
                              ),
                            ),
                          );
                      },
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.reminder,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onSnoozeNow,
    required this.onTestNow,
  });

  final ReminderItem reminder;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSnoozeNow;
  final VoidCallback onTestNow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subjectText = reminder.subjectScope == 'all'
        ? 'All Subjects'
        : SubjectKey.fromKey(reminder.subjectScope).label;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        reminder.scheduleSummary,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: reminder.isEnabled,
                  onChanged: (_) => onToggle(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _TagChip(
                  icon: Icons.repeat_rounded,
                  label: reminder.frequency.label,
                  color: theme.colorScheme.primary,
                ),
                _TagChip(
                  icon: Icons.snooze_rounded,
                  label:
                      'Snooze: ${SnoozeFormatter.readable(reminder.snoozeSeconds)}',
                  color: const Color(0xFF7C3AED),
                ),
                _TagChip(
                  icon: Icons.book_outlined,
                  label: subjectText,
                  color: const Color(0xFF0EA5E9),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: onSnoozeNow,
                        icon: const Icon(Icons.snooze_rounded, size: 17),
                        label: Text(
                          'Snooze ${SnoozeFormatter.compact(reminder.snoozeSeconds)}',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: onTestNow,
                        icon: const Icon(
                          Icons.notifications_active_outlined,
                          size: 17,
                        ),
                        label: const Text('Test'),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

enum _SnoozeUnit { seconds, minutes, hours }

class _ReminderEditorSheet extends StatefulWidget {
  const _ReminderEditorSheet({this.existing});

  final ReminderItem? existing;

  @override
  State<_ReminderEditorSheet> createState() => _ReminderEditorSheetState();
}

class _ReminderEditorSheetState extends State<_ReminderEditorSheet> {
  late final TextEditingController _titleController;
  late String _subjectScope;
  late ReminderFrequency _frequency;
  late TimeOfDay _time;
  late int _weekday;
  late int _dayOfMonth;
  late int _snoozeSeconds;
  late _SnoozeUnit _snoozeUnit;

  static const List<int> _quickSnoozePresets = [
    10,
    30,
    60,
    300,
    900,
    1800,
    3600,
    7200,
    18000,
    36000,
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(
      text: e?.title ?? 'Board Exam Study Session',
    );
    _subjectScope = e?.subjectScope ?? 'all';
    _frequency = e?.frequency ?? ReminderFrequency.daily;
    _time = e != null
        ? TimeOfDay(hour: e.hour, minute: e.minute)
        : const TimeOfDay(hour: 19, minute: 0);
    _weekday = e?.weekday ?? DateTime.monday;
    _dayOfMonth = e?.dayOfMonth ?? 1;
    _snoozeSeconds = (e?.snoozeSeconds ?? 300)
        .clamp(ReminderItem.minSnoozeSeconds, ReminderItem.maxSnoozeSeconds);
    _snoozeUnit = _unitForSeconds(_snoozeSeconds);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  _SnoozeUnit _unitForSeconds(int sec) {
    if (sec < 60) return _SnoozeUnit.seconds;
    if (sec < 3600) return _SnoozeUnit.minutes;
    return _SnoozeUnit.hours;
  }

  double get _unitMin {
    switch (_snoozeUnit) {
      case _SnoozeUnit.seconds:
        return 10;
      case _SnoozeUnit.minutes:
        return 1;
      case _SnoozeUnit.hours:
        return 1;
    }
  }

  double get _unitMax {
    switch (_snoozeUnit) {
      case _SnoozeUnit.seconds:
        return 59;
      case _SnoozeUnit.minutes:
        return 59;
      case _SnoozeUnit.hours:
        return 10;
    }
  }

  double get _unitValue {
    switch (_snoozeUnit) {
      case _SnoozeUnit.seconds:
        return _snoozeSeconds.clamp(10, 59).toDouble();
      case _SnoozeUnit.minutes:
        return (_snoozeSeconds / 60).round().clamp(1, 59).toDouble();
      case _SnoozeUnit.hours:
        return (_snoozeSeconds / 3600).round().clamp(1, 10).toDouble();
    }
  }

  void _setSnoozeUnit(_SnoozeUnit unit) {
    setState(() {
      _snoozeUnit = unit;
      switch (unit) {
        case _SnoozeUnit.seconds:
          _snoozeSeconds = _snoozeSeconds.clamp(10, 59);
          break;
        case _SnoozeUnit.minutes:
          _snoozeSeconds =
              ((_snoozeSeconds / 60).round().clamp(1, 59)) * 60;
          break;
        case _SnoozeUnit.hours:
          _snoozeSeconds =
              ((_snoozeSeconds / 3600).round().clamp(1, 10)) * 3600;
          break;
      }
    });
  }

  void _onSliderChanged(double value) {
    final rounded = value.round();
    setState(() {
      switch (_snoozeUnit) {
        case _SnoozeUnit.seconds:
          _snoozeSeconds = rounded.clamp(10, 59);
          break;
        case _SnoozeUnit.minutes:
          _snoozeSeconds = (rounded.clamp(1, 59)) * 60;
          break;
        case _SnoozeUnit.hours:
          _snoozeSeconds = (rounded.clamp(1, 10)) * 3600;
          break;
      }
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  void _save() {
    final title = _titleController.text.trim().isEmpty
        ? 'Study Reminder'
        : _titleController.text.trim();
    final item = ReminderItem(
      id: widget.existing?.id,
      title: title,
      subjectScope: _subjectScope,
      frequency: _frequency,
      hour: _time.hour,
      minute: _time.minute,
      weekday: _weekday,
      dayOfMonth: _dayOfMonth,
      snoozeSeconds: _snoozeSeconds
          .clamp(ReminderItem.minSnoozeSeconds, ReminderItem.maxSnoozeSeconds),
      isEnabled: widget.existing?.isEnabled ?? true,
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Create Study Reminder' : 'Edit Reminder',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Reminder Title',
                prefixIcon: Icon(Icons.edit_notifications_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Subject',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('All Subjects'),
                  selected: _subjectScope == 'all',
                  onSelected: (_) => setState(() => _subjectScope = 'all'),
                ),
                for (final subject in SubjectKey.values)
                  ChoiceChip(
                    label: Text(subject.label),
                    selected: _subjectScope == subject.key,
                    onSelected: (_) =>
                        setState(() => _subjectScope = subject.key),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Repeat Schedule',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            SegmentedButton<ReminderFrequency>(
              segments: ReminderFrequency.values
                  .map(
                    (freq) => ButtonSegment<ReminderFrequency>(
                      value: freq,
                      label: Text(freq.label),
                    ),
                  )
                  .toList(),
              selected: {_frequency},
              onSelectionChanged: (set) {
                setState(() => _frequency = set.first);
              },
            ),
            const SizedBox(height: 12),
            if (_frequency == ReminderFrequency.weekly) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var d = 1; d <= 7; d++)
                    ChoiceChip(
                      label: Text(
                        const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                            [d - 1],
                      ),
                      selected: _weekday == d,
                      onSelected: (_) => setState(() => _weekday = d),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_frequency == ReminderFrequency.monthly) ...[
              DropdownButtonFormField<int>(
                initialValue: _dayOfMonth,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Day of Month',
                ),
                items: [
                  for (var day = 1; day <= 31; day++)
                    DropdownMenuItem(
                      value: day,
                      child: Text('Day $day'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _dayOfMonth = value);
                },
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.access_time_rounded),
              label: Text('Reminder Time: ${_time.format(context)}'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Snooze Duration (10 sec – 10 hr)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  SnoozeFormatter.readable(_snoozeSeconds),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final sec in _quickSnoozePresets)
                  ChoiceChip(
                    label: Text(SnoozeFormatter.compact(sec)),
                    selected: _snoozeSeconds == sec,
                    onSelected: (_) {
                      setState(() {
                        _snoozeSeconds = sec;
                        _snoozeUnit = _unitForSeconds(sec);
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<_SnoozeUnit>(
              segments: const [
                ButtonSegment(
                  value: _SnoozeUnit.seconds,
                  label: Text('Seconds'),
                ),
                ButtonSegment(
                  value: _SnoozeUnit.minutes,
                  label: Text('Minutes'),
                ),
                ButtonSegment(
                  value: _SnoozeUnit.hours,
                  label: Text('Hours'),
                ),
              ],
              selected: {_snoozeUnit},
              onSelectionChanged: (set) => _setSnoozeUnit(set.first),
            ),
            Slider(
              value: _unitValue,
              min: _unitMin,
              max: _unitMax,
              divisions: (_unitMax - _unitMin).round(),
              label: SnoozeFormatter.readable(_snoozeSeconds),
              onChanged: _onSliderChanged,
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                widget.existing == null ? 'Save Reminder' : 'Update Reminder',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

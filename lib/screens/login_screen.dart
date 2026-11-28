import 'package:flutter/material.dart';

import '../data/syllabus_data.dart';
import '../state/tracker_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.controller,
    this.isEditing = false,
  });

  final TrackerController controller;
  final bool isEditing;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late ExamSchedule _selectedSchedule;
  late Set<SubjectKey> _selectedSubjects;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.controller.userProfile;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _selectedSchedule =
        existing?.examSchedule ?? ExamSchedule.cbseBoards2026_27;
    _selectedSubjects =
        existing?.selectedSubjects.toSet() ?? SubjectKey.values.toSet();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleSubject(SubjectKey subject) {
    if (_selectedSubjects.contains(subject) && _selectedSubjects.length == 1) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Keep at least one subject selected.'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }
    setState(() {
      if (_selectedSubjects.contains(subject)) {
        _selectedSubjects.remove(subject);
      } else {
        _selectedSubjects.add(subject);
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final orderedSubjects = SubjectKey.values
        .where(_selectedSubjects.contains)
        .toList(growable: false);

    await widget.controller.completeOnboarding(
      name: _nameController.text.trim(),
      examSchedule: _selectedSchedule,
      selectedSubjects: orderedSubjects,
    );

    if (!mounted) return;
    setState(() => _saving = false);
    if (widget.isEditing && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.controller.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.isEditing,
        title: Text(
          widget.isEditing ? 'Update Study Profile' : 'Class 12 Boards Tracker',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            onPressed: widget.controller.toggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Exam schedule dropdown (Pre-Board 1 and CBSE Boards 2026-27)
                        DropdownButtonFormField<ExamSchedule>(
                          initialValue: _selectedSchedule,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Exam Schedule',
                            prefixIcon: Icon(Icons.event_note_rounded),
                          ),
                          items: ExamSchedule.values
                              .map(
                                (schedule) => DropdownMenuItem<ExamSchedule>(
                                  value: schedule,
                                  child: Text(
                                    schedule.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedSchedule = value);
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // 2. Enter your name
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Enter your name',
                            hintText: 'e.g. Aarav Sharma',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // 3. 12th science stream only indicator
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.28),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.school_rounded,
                                size: 19,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  SyllabusData.streamLabel,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 4. Mathematics, Physics, Chemistry (selected by default, blue dot)
                        for (final subject in SubjectKey.values)
                          _SubjectCheckRow(
                            subject: subject,
                            selected: _selectedSubjects.contains(subject),
                            onTap: () => _toggleSubject(subject),
                          ),

                        const SizedBox(height: 8),

                        // 5. Only three subjects supported
                        Text(
                          SyllabusData.subjectsHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.65),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 6. Continue button
                        FilledButton(
                          onPressed: _saving ? null : _submit,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  widget.isEditing ? 'Save Changes' : 'Continue',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectCheckRow extends StatelessWidget {
  const _SubjectCheckRow({
    required this.subject,
    required this.selected,
    required this.onTap,
  });

  final SubjectKey subject;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chapterCount =
        SyllabusData.chaptersBySubject[subject]?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF2563EB).withValues(alpha: 0.08)
                  : theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFF2563EB)
                    : theme.colorScheme.outlineVariant,
                width: selected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  subject.icon,
                  size: 20,
                  color: selected
                      ? const Color(0xFF2563EB)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject.label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$chapterCount chapters',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.62),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? const Color(0xFF2563EB)
                        : Colors.transparent,
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF2563EB)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

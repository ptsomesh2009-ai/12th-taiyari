import 'package:flutter/material.dart';

enum ExamSchedule {
  preBoard1('Pre-Board 1', 'Target: Pre-Board 1 Exam'),
  cbseBoards2026_27('CBSE Boards 2026–27', 'Target: CBSE Class 12 Boards');

  const ExamSchedule(this.label, this.subtitle);

  final String label;
  final String subtitle;

  static ExamSchedule fromLabel(String value) {
    return ExamSchedule.values.firstWhere(
      (e) => e.label == value || e.name == value,
      orElse: () => ExamSchedule.cbseBoards2026_27,
    );
  }
}

enum SubjectKey {
  maths(
    key: 'maths',
    label: 'Mathematics',
    shortLabel: 'Maths',
    accentColor: Color(0xFF2563EB),
    icon: Icons.functions_rounded,
  ),
  physics(
    key: 'physics',
    label: 'Physics',
    shortLabel: 'Physics',
    accentColor: Color(0xFF7C3AED),
    icon: Icons.bolt_rounded,
  ),
  chemistry(
    key: 'chemistry',
    label: 'Chemistry',
    shortLabel: 'Chem',
    accentColor: Color(0xFF0EA5E9),
    icon: Icons.science_rounded,
  );

  const SubjectKey({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.accentColor,
    required this.icon,
  });

  final String key;
  final String label;
  final String shortLabel;
  final Color accentColor;
  final IconData icon;

  static SubjectKey fromKey(String key) {
    return SubjectKey.values.firstWhere(
      (s) => s.key == key,
      orElse: () => SubjectKey.physics,
    );
  }
}

class SyllabusData {
  SyllabusData._();

  static const String streamLabel = '12th Science Stream Only';
  static const String subjectsHint = 'Only three subjects supported';

  /// Official CBSE Class 12 NCERT Physics Chapters (14 chapters).
  static const List<String> physicsChapters = [
    'Electric Charges and Fields',
    'Electrostatic Potential and Capacitance',
    'Current Electricity',
    'Moving Charges and Magnetism',
    'Magnetism and Matter',
    'Electromagnetic Induction',
    'Alternating Current',
    'Electromagnetic Waves',
    'Ray Optics and Optical Instruments',
    'Wave Optics',
    'Dual Nature of Radiation and Matter',
    'Atoms',
    'Nuclei',
    'Semiconductor Electronics: Materials, Devices and Simple Circuits',
  ];

  /// Official CBSE Class 12 NCERT Chemistry Chapters (10 chapters).
  static const List<String> chemistryChapters = [
    'Solutions',
    'Electrochemistry',
    'Chemical Kinetics',
    'The d- and f-Block Elements',
    'Coordination Compounds',
    'Haloalkanes and Haloarenes',
    'Alcohols, Phenols and Ethers',
    'Aldehydes, Ketones and Carboxylic Acids',
    'Amines',
    'Biomolecules',
  ];

  /// Official CBSE Class 12 NCERT Mathematics Chapters (13 chapters).
  static const List<String> mathsChapters = [
    'Relations and Functions',
    'Inverse Trigonometric Functions',
    'Matrices',
    'Determinants',
    'Continuity and Differentiability',
    'Application of Derivatives',
    'Integrals',
    'Application of Integrals',
    'Differential Equations',
    'Vector Algebra',
    'Three Dimensional Geometry',
    'Linear Programming',
    'Probability',
  ];

  static Map<SubjectKey, List<String>> get chaptersBySubject => const {
    SubjectKey.physics: physicsChapters,
    SubjectKey.chemistry: chemistryChapters,
    SubjectKey.maths: mathsChapters,
  };
}

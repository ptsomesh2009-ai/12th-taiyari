# 12th Taiyari — Class 12 Boards Progress Tracker

A simple, lightweight, and optimized Flutter Android application for tracking **CBSE Class 12 Science** syllabus progress (**Physics – 14 chapters**, **Chemistry – 10 chapters**, **Mathematics – 13 chapters**).

## Features

- **Onboarding / Profile Setup**: Choose exam schedule (**Pre-Board 1** or **CBSE Boards 2026–27**), enter your name, and track Mathematics, Physics, and Chemistry (all selected by default).
- **Top Syllabus Pie Chart**: Displays overall completion percentage, completed chapters/lectures, and subject-wise progress breakdown.
- **Expandable Subject -> Chapter -> Lecture Boards**:
  - Set the number of lectures per chapter from the dropdown (`1` = **One Shot**, `2–20`, or custom count) and edit anytime without losing completed lectures.
  - Tap any lecture sub-bar to mark it completed (turns green) and update chapter, subject, and overall progress.
- **Horizontal Liquid Progress Animation**: Smooth animated horizontal liquid fill transitioning through Red -> Yellow -> Light Green -> Green across Subject and Chapter bars.
- **Study Reminders & Custom Snooze**: Schedule **Daily**, **Weekly**, or **Monthly** local notifications with customizable snooze from **10 seconds to 10 hours**.
- **Light & Dark Theme**: Toggle anytime; persisted locally in SQLite (`sqflite`).

## Building APK via GitHub Actions

Pushing to `main` (or triggering **Build Android Release APK** manually in the **Actions** tab) runs `flutter analyze`, `flutter test`, and builds:
- Split per-ABI release APKs (`app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk`, `app-x86_64-release.apk`)
- Universal release APK (`app-release.apk`)

Download the built APKs directly from the workflow run's **Artifacts** section.

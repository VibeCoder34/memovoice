import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'MemoVoice';

  // ── Categories ──────────────────────────────────────────────────────────────
  static const List<String> categories = ['WORK', 'PERSONAL', 'IDEAS'];

  static const Map<String, Color> categoryColors = {
    'WORK': Color(0xFF2563EB), // blue-600
    'PERSONAL': Color(0xFF059669), // emerald-600
    'IDEAS': Color(0xFFD97706), // amber-600
  };

  static const Map<String, IconData> categoryIcons = {
    'WORK': Icons.work_outline_rounded,
    'PERSONAL': Icons.person_outline_rounded,
    'IDEAS': Icons.lightbulb_outline_rounded,
  };

  // ── Priority ─────────────────────────────────────────────────────────────────
  static const Map<String, Color> priorityColors = {
    'high': Color(0xFFDC2626), // red-600
    'normal': Color(0xFFF59E0B), // amber-500
    'low': Color(0xFF16A34A), // green-600
  };

  // ── Smart Action Icons ────────────────────────────────────────────────────────
  static const Map<String, IconData> actionIcons = {
    'calendar_event': Icons.calendar_today_rounded,
    'todo': Icons.check_circle_outline_rounded,
    'priority': Icons.flag_rounded,
    'share': Icons.share_rounded,
    'reminder': Icons.alarm_rounded,
    'folder': Icons.folder_rounded,
  };

  // ── Folders ───────────────────────────────────────────────────────────────────
  static const List<String> defaultFolders = [
    'Work/Meetings',
    'Work/Projects',
    'Personal/Ideas',
    'Personal/Health',
    'Uncategorized',
  ];

  // ── AI Models ─────────────────────────────────────────────────────────────────
  static const String quickModeModel = 'gpt-4o-mini';
  static const String smartModeModel = 'gpt-4o';

  // ── Whisper ───────────────────────────────────────────────────────────────────
  // Default: empty => auto-detect.
  // Use BCP-47 / ISO-ish codes supported by Whisper, e.g. "tr", "en".
  static const String whisperLanguage = '';

  // Local setting keys
  static const String settingWhisperLanguage = 'whisper_language';

  // ── Recording ─────────────────────────────────────────────────────────────────
  static const int maxRecordingSeconds = 600;

  // ── Hive boxes ───────────────────────────────────────────────────────────────
  static const String notesBoxName = 'voice_notes';
  static const String foldersBoxName = 'folders';
  static const String settingsBoxName = 'settings';
}

// ── Design tokens ──────────────────────────────────────────────────────────────
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF4F46E5); // indigo-600
  static const Color primaryLight = Color(0xFFEEF2FF); // indigo-50
  static const Color primaryDark = Color(0xFF3730A3); // indigo-800

  static const Color background = Color(0xFFF1F5F9); // slate-100
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF8FAFC); // slate-50

  static const Color textPrimary = Color(0xFF0F172A); // slate-900
  static const Color textSecondary = Color(0xFF64748B); // slate-500
  static const Color textHint = Color(0xFFCBD5E1); // slate-300

  static const Color border = Color(0xFFE2E8F0); // slate-200
  static const Color borderDark = Color(0xFFCBD5E1); // slate-300

  // Recording screen
  static const Color recordGradientStart = Color(0xFF4F46E5); // indigo
  static const Color recordGradientEnd = Color(0xFF7C3AED); // violet

  // Processing screen
  static const Color processGradientStart = Color(0xFF0EA5E9); // sky-500
  static const Color processGradientEnd = Color(0xFF6366F1); // indigo-500
}

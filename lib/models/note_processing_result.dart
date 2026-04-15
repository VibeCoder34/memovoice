import 'smart_action.dart';

class NoteProcessingResult {
  final String summary;
  final String category;
  final List<String> tags;
  final List<SmartAction> actions;
  final String? language;

  NoteProcessingResult({
    required this.summary,
    required this.category,
    required this.tags,
    this.actions = const [],
    this.language,
  });

  factory NoteProcessingResult.fromJson(Map<String, dynamic> json) =>
      NoteProcessingResult(
        summary: json['summary'] as String? ?? 'Voice note',
        category: _normalizeCategory(json['category'] as String?),
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        actions: (json['actions'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(SmartAction.fromJson)
                .toList() ??
            [],
        language: json['language'] as String?,
      );

  static String _normalizeCategory(String? raw) {
    const valid = {'WORK', 'PERSONAL', 'IDEAS'};
    final upper = (raw ?? '').toUpperCase();
    return valid.contains(upper) ? upper : 'PERSONAL';
  }
}

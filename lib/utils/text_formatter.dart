class TextFormatter {
  /// Truncate text to [maxLength] chars, appending ellipsis if needed.
  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}…';
  }

  /// Clean up OpenAI response that might have markdown code fences.
  static String stripMarkdownJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final lines = trimmed.split('\n');
      // Remove first and last line (``` markers)
      final inner = lines.sublist(1, lines.length - 1).join('\n');
      return inner.trim();
    }
    return trimmed;
  }

  /// Ensure tags start with #.
  static List<String> normalizeTags(List<String> tags) {
    return tags.map((t) {
      final clean = t.trim().replaceAll(' ', '_');
      return clean.startsWith('#') ? clean : '#$clean';
    }).toList();
  }
}

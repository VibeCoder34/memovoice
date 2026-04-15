import 'package:url_launcher/url_launcher.dart';

class CalendarService {
  /// Opens Google Calendar "new event" pre-filled with title and time.
  Future<void> addToCalendar(
    String title,
    DateTime startTime, {
    Duration duration = const Duration(hours: 1),
  }) async {
    final end = startTime.add(duration);

    String fmt(DateTime dt) =>
        '${dt.toIso8601String().replaceAll('-', '').replaceAll(':', '').split('.').first}Z';

    final uri = Uri.parse(
      'https://calendar.google.com/calendar/r/eventedit'
      '?text=${Uri.encodeComponent(title)}'
      '&dates=${fmt(startTime)}/${fmt(end)}',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not open Google Calendar');
    }
  }

  /// Builds a DateTime from a nullable date+time pair, falling back to now.
  static DateTime buildEventDateTime(DateTime? date, String? timeStr) {
    final base = date ?? DateTime.now().add(const Duration(days: 1));
    if (timeStr == null) return base;

    final parts = timeStr.split(':');
    if (parts.length < 2) return base;

    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;

    return DateTime(base.year, base.month, base.day, hour, minute);
  }
}

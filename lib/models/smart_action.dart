class SmartAction {
  final String type; // calendar_event, todo, priority, share, reminder, folder
  final DateTime? date;
  final String? time;
  final String? title;
  final String? level; // high, normal, low (for priority)
  final String? recipient;
  final String? platform; // whatsapp, email, telegram
  final int? daysBefore;
  bool isDone; // for todo type

  SmartAction({
    required this.type,
    this.date,
    this.time,
    this.title,
    this.level,
    this.recipient,
    this.platform,
    this.daysBefore,
    this.isDone = false,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'date': date?.toIso8601String(),
        'time': time,
        'title': title,
        'level': level,
        'recipient': recipient,
        'platform': platform,
        'days_before': daysBefore,
        'is_done': isDone,
      };

  factory SmartAction.fromJson(Map<String, dynamic> json) => SmartAction(
        type: json['type'] as String? ?? 'todo',
        date: json['date'] != null && json['date'] != ''
            ? _parseDate(json['date'] as String)
            : null,
        time: json['time'] as String?,
        title: json['title'] as String?,
        level: json['level'] as String?,
        recipient: json['recipient'] as String?,
        platform: json['platform'] as String?,
        daysBefore: json['days_before'] as int?,
        isDone: json['is_done'] as bool? ?? false,
      );

  SmartAction copyWith({bool? isDone}) => SmartAction(
        type: type,
        date: date,
        time: time,
        title: title,
        level: level,
        recipient: recipient,
        platform: platform,
        daysBefore: daysBefore,
        isDone: isDone ?? this.isDone,
      );

  static DateTime? _parseDate(String dateStr) {
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      return null;
    }
  }

  String get displayLabel {
    switch (type) {
      case 'calendar_event':
        final dateStr = date != null
            ? '${date!.day}/${date!.month}/${date!.year}'
            : 'Unknown date';
        final timeStr = time ?? '';
        return '${title ?? 'Event'} — $dateStr $timeStr'.trim();
      case 'todo':
        return title ?? 'Todo item';
      case 'priority':
        return 'Priority: ${level?.toUpperCase() ?? 'NORMAL'}';
      case 'share':
        return 'Share with ${recipient ?? 'someone'} via ${platform ?? 'message'}';
      case 'reminder':
        return 'Reminder: ${daysBefore ?? 1} day(s) before';
      case 'folder':
        return 'Move to folder: ${title ?? 'Unknown'}';
      default:
        return title ?? type;
    }
  }
}

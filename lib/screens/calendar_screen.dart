import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/constants.dart';
import '../models/smart_action.dart';
import '../models/voice_note.dart';
import '../providers/note_provider.dart';
import '../utils/app_router.dart';
import '../widgets/note_card.dart';
import 'note_detail_screen.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  void _prevMonth() => setState(() {
        _focusedMonth =
            DateTime(_focusedMonth.year, _focusedMonth.month - 1);
      });

  void _nextMonth() => setState(() {
        _focusedMonth =
            DateTime(_focusedMonth.year, _focusedMonth.month + 1);
      });

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(noteListProvider);

    final notesForSelectedDay = _notesForDay(notes, _selectedDay);
    final eventsForSelectedDay = _eventsForDay(notes, _selectedDay);
    final dotsMap = _buildDotsMap(notes, _focusedMonth);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Calendar'),
        actions: [
          // Jump to today
          TextButton(
            onPressed: () {
              final now = DateTime.now();
              setState(() {
                _focusedMonth = DateTime(now.year, now.month);
                _selectedDay = DateTime(now.year, now.month, now.day);
              });
            },
            child: const Text(
              'Today',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Calendar card
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                // Month nav
                _MonthHeader(
                  month: _focusedMonth,
                  onPrev: _prevMonth,
                  onNext: _nextMonth,
                ),
                // Day-of-week labels
                _WeekdayRow(),
                // Day grid
                _DayGrid(
                  focusedMonth: _focusedMonth,
                  selectedDay: _selectedDay,
                  today: DateTime.now(),
                  dotsMap: dotsMap,
                  onDayTap: (day) => setState(() => _selectedDay = day),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Selected day header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  _formatSelectedDay(_selectedDay),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                if (notesForSelectedDay.isNotEmpty ||
                    eventsForSelectedDay.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${notesForSelectedDay.length + eventsForSelectedDay.length} item${(notesForSelectedDay.length + eventsForSelectedDay.length) != 1 ? 's' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Content for selected day
          Expanded(
            child: (notesForSelectedDay.isEmpty &&
                    eventsForSelectedDay.isEmpty)
                ? _EmptyDay(day: _selectedDay)
                : ListView(
                    padding: const EdgeInsets.only(bottom: 100),
                    children: [
                      // Scheduled events from smart actions
                      ...eventsForSelectedDay.map(
                        (e) => _EventTile(event: e),
                      ),
                      // Notes recorded on this day
                      ...notesForSelectedDay.map(
                        (note) => NoteCard(
                          note: note,
                          onTap: () => Navigator.push(
                            context,
                            AppRouter.slideUp(NoteDetailScreen(note: note)),
                          ),
                          onFavorite: () => ref
                              .read(noteListProvider.notifier)
                              .toggleFavorite(note.id),
                          onDelete: () => ref
                              .read(noteListProvider.notifier)
                              .deleteNote(note.id),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  String _formatSelectedDay(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    if (d == today) return 'Today, ${DateFormat('MMMM d').format(d)}';
    if (d == tomorrow) return 'Tomorrow, ${DateFormat('MMMM d').format(d)}';
    if (d == yesterday) return 'Yesterday, ${DateFormat('MMMM d').format(d)}';
    return DateFormat('EEEE, MMMM d').format(d);
  }

  List<VoiceNote> _notesForDay(List<VoiceNote> notes, DateTime day) {
    return notes.where((n) {
      final d = n.createdAt;
      return d.year == day.year &&
          d.month == day.month &&
          d.day == day.day;
    }).toList();
  }

  List<_CalendarEvent> _eventsForDay(
      List<VoiceNote> notes, DateTime day) {
    final events = <_CalendarEvent>[];
    for (final note in notes) {
      for (final action in note.actions) {
        if (action.type == 'calendar_event' && action.date != null) {
          final d = action.date!;
          if (d.year == day.year &&
              d.month == day.month &&
              d.day == day.day) {
            events.add(_CalendarEvent(action: action, note: note));
          }
        }
      }
    }
    return events;
  }

  Map<int, List<Color>> _buildDotsMap(
      List<VoiceNote> notes, DateTime month) {
    final Map<int, Set<Color>> sets = {};

    void add(int day, Color color) {
      sets.putIfAbsent(day, () => {}).add(color);
    }

    for (final note in notes) {
      final d = note.createdAt;
      if (d.year == month.year && d.month == month.month) {
        final color =
            AppConstants.categoryColors[note.category] ?? AppColors.primary;
        add(d.day, color);
      }
      for (final action in note.actions) {
        if (action.type == 'calendar_event' && action.date != null) {
          final d2 = action.date!;
          if (d2.year == month.year && d2.month == month.month) {
            add(d2.day, AppColors.primary);
          }
        }
      }
    }

    return sets.map((k, v) => MapEntry(k, v.toList()));
  }
}

// ── Data models ───────────────────────────────────────────────────────────────

class _CalendarEvent {
  final SmartAction action;
  final VoiceNote note;
  const _CalendarEvent({required this.action, required this.note});
}

// ── Month Header ──────────────────────────────────────────────────────────────

class _MonthHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthHeader(
      {required this.month, required this.onPrev, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Row(
        children: [
          Text(
            DateFormat('MMMM yyyy').format(month),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          _IconBtn(icon: Icons.chevron_left_rounded, onTap: onPrev),
          const SizedBox(width: 4),
          _IconBtn(icon: Icons.chevron_right_rounded, onTap: onNext),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 20, color: AppColors.textSecondary),
      ),
    );
  }
}

// ── Weekday Row ───────────────────────────────────────────────────────────────

class _WeekdayRow extends StatelessWidget {
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _days.asMap().entries.map((e) {
          final isWeekend = e.key >= 5;
          return Expanded(
            child: Center(
              child: Text(
                e.value,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isWeekend
                      ? AppColors.textHint
                      : AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Day Grid ──────────────────────────────────────────────────────────────────

class _DayGrid extends StatelessWidget {
  final DateTime focusedMonth;
  final DateTime selectedDay;
  final DateTime today;
  final Map<int, List<Color>> dotsMap;
  final void Function(DateTime) onDayTap;

  const _DayGrid({
    required this.focusedMonth,
    required this.selectedDay,
    required this.today,
    required this.dotsMap,
    required this.onDayTap,
  });

  @override
  Widget build(BuildContext context) {
    final year = focusedMonth.year;
    final month = focusedMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    // weekday: 1=Mon … 7=Sun → offset = weekday - 1
    final startOffset = DateTime(year, month, 1).weekday - 1;
    final totalCells = startOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: List.generate(rows, (row) {
          return Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final dayNum = cellIndex - startOffset + 1;

              if (dayNum < 1 || dayNum > daysInMonth) {
                return const Expanded(child: SizedBox(height: 44));
              }

              final day =
                  DateTime(year, month, dayNum);
              final isSelected = day.year == selectedDay.year &&
                  day.month == selectedDay.month &&
                  day.day == selectedDay.day;
              final isToday = day.year == today.year &&
                  day.month == today.month &&
                  day.day == today.day;
              final dots = dotsMap[dayNum] ?? [];
              final isWeekend = col >= 5;

              return Expanded(
                child: GestureDetector(
                  onTap: () => onDayTap(day),
                  child: SizedBox(
                    height: 44,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : isToday
                                    ? AppColors.primaryLight
                                    : Colors.transparent,
                            shape: BoxShape.circle,
                            border: isToday && !isSelected
                                ? Border.all(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : isToday
                                        ? AppColors.primary
                                        : isWeekend
                                            ? AppColors.textHint
                                            : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        if (dots.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: dots.take(3).map((c) {
                              return Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 1),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white70 : c,
                                  shape: BoxShape.circle,
                                ),
                              );
                            }).toList(),
                          ),
                        ] else
                          const SizedBox(height: 7),
                      ],
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ),
    );
  }
}

// ── Event Tile ────────────────────────────────────────────────────────────────

class _EventTile extends StatelessWidget {
  final _CalendarEvent event;

  const _EventTile({required this.event});

  @override
  Widget build(BuildContext context) {
    final timeStr = event.action.time != null
        ? ' · ${event.action.time}'
        : '';
    final categoryColor =
        AppConstants.categoryColors[event.note.category] ?? AppColors.primary;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withAlpha(40)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.event_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${event.action.title ?? 'Event'}$timeStr',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: categoryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'From: ${event.note.summary}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 16, color: AppColors.textHint),
        ],
      ),
    );
  }
}

// ── Empty Day ─────────────────────────────────────────────────────────────────

class _EmptyDay extends StatelessWidget {
  final DateTime day;

  const _EmptyDay({required this.day});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isFuture = day.isAfter(today);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.event_available_rounded,
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              isFuture ? 'Nothing scheduled' : 'No notes recorded',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isFuture
                  ? 'No events or reminders for this day'
                  : 'You didn\'t record any notes on this day',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

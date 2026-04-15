import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../models/smart_action.dart';
import '../models/voice_note.dart';
import '../providers/note_provider.dart';
import '../utils/app_router.dart';
import 'note_detail_screen.dart';

enum _Filter { all, pending, done }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(noteListProvider);

    // Aggregate all todos from all notes
    final allItems = notes.expand((note) {
      return note.actions
          .asMap()
          .entries
          .where((e) => e.value.type == 'todo')
          .map((e) => _TaskItem(
                action: e.value,
                actionIndex: e.key,
                note: note,
              ));
    }).toList();

    final pendingItems = allItems.where((t) => !t.action.isDone).toList();
    final doneItems = allItems.where((t) => t.action.isDone).toList();

    final filteredItems = switch (_filter) {
      _Filter.all => allItems,
      _Filter.pending => pendingItems,
      _Filter.done => doneItems,
    };

    final progress = allItems.isEmpty
        ? 0.0
        : doneItems.length / allItems.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Tasks'),
      ),
      body: Column(
        children: [
          // Stats header
          if (allItems.isNotEmpty)
            _StatsHeader(
              total: allItems.length,
              done: doneItems.length,
              pending: pendingItems.length,
              progress: progress,
            ),

          // Filter pills
          _FilterRow(
            current: _filter,
            allCount: allItems.length,
            pendingCount: pendingItems.length,
            doneCount: doneItems.length,
            onSelect: (f) => setState(() => _filter = f),
          ),

          // Task list
          Expanded(
            child: filteredItems.isEmpty
                ? _EmptyTasks(filter: _filter)
                : ListView.builder(
                    padding: const EdgeInsets.only(
                        top: 4, bottom: 120, left: 16, right: 16),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      return _TaskTile(
                        item: filteredItems[index],
                        onToggle: () =>
                            _toggleTodo(filteredItems[index]),
                        onNoteTap: () => Navigator.push(
                          context,
                          AppRouter.slideUp(NoteDetailScreen(
                            note: filteredItems[index].note,
                          )),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleTodo(_TaskItem item) async {
    final note = item.note;
    final updatedActions = List<SmartAction>.from(note.actions);
    updatedActions[item.actionIndex] =
        updatedActions[item.actionIndex].copyWith(
      isDone: !updatedActions[item.actionIndex].isDone,
    );
    final updatedNote = note.copyWith(
      actions: updatedActions,
      updatedAt: DateTime.now(),
    );
    await ref.read(noteListProvider.notifier).updateNote(updatedNote);
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _TaskItem {
  final SmartAction action;
  final int actionIndex;
  final VoiceNote note;

  const _TaskItem({
    required this.action,
    required this.actionIndex,
    required this.note,
  });
}

// ── Stats Header ──────────────────────────────────────────────────────────────

class _StatsHeader extends StatelessWidget {
  final int total;
  final int done;
  final int pending;
  final double progress;

  const _StatsHeader({
    required this.total,
    required this.done,
    required this.pending,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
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
                      '$done of $total completed',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$pending task${pending != 1 ? 's' : ''} remaining',
                      style: TextStyle(
                        color: Colors.white.withAlpha(180),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withAlpha(40),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filter Row ────────────────────────────────────────────────────────────────

class _FilterRow extends StatelessWidget {
  final _Filter current;
  final int allCount;
  final int pendingCount;
  final int doneCount;
  final void Function(_Filter) onSelect;

  const _FilterRow({
    required this.current,
    required this.allCount,
    required this.pendingCount,
    required this.doneCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _FilterChip(
            label: 'All',
            count: allCount,
            selected: current == _Filter.all,
            color: AppColors.primary,
            onTap: () => onSelect(_Filter.all),
          ),
          _FilterChip(
            label: 'Pending',
            count: pendingCount,
            selected: current == _Filter.pending,
            color: const Color(0xFFD97706),
            onTap: () => onSelect(_Filter.pending),
          ),
          _FilterChip(
            label: 'Done',
            count: doneCount,
            selected: current == _Filter.done,
            color: const Color(0xFF16A34A),
            onTap: () => onSelect(_Filter.done),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withAlpha(50)
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color:
                      selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Task Tile ─────────────────────────────────────────────────────────────────

class _TaskTile extends StatelessWidget {
  final _TaskItem item;
  final VoidCallback onToggle;
  final VoidCallback onNoteTap;

  const _TaskTile({
    required this.item,
    required this.onToggle,
    required this.onNoteTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = item.action.isDone;
    final categoryColor =
        AppConstants.categoryColors[item.note.category] ?? AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDone ? AppColors.border : categoryColor.withAlpha(40),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category color bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: isDone
                    ? AppColors.border
                    : categoryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),
              ),
            ),

            // Checkbox
            GestureDetector(
              onTap: onToggle,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
                child: Align(
                  alignment: Alignment.center,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isDone
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(isDone),
                      color: isDone
                          ? const Color(0xFF16A34A)
                          : AppColors.textSecondary,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.action.title ?? 'Todo',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDone
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration:
                            isDone ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Source note badge
                    GestureDetector(
                      onTap: onNoteTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppConstants.categoryIcons[item.note.category] ??
                                Icons.notes_rounded,
                            size: 10,
                            color: categoryColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.note.summary,
                              style: TextStyle(
                                fontSize: 11,
                                color: categoryColor,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(Icons.open_in_new_rounded,
                              size: 10, color: categoryColor),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyTasks extends StatelessWidget {
  final _Filter filter;

  const _EmptyTasks({required this.filter});

  @override
  Widget build(BuildContext context) {
    final (icon, title, subtitle) = switch (filter) {
      _Filter.all => (
          Icons.check_circle_outline_rounded,
          'No tasks yet',
          'Record voice notes with action items\nand they\'ll appear here',
        ),
      _Filter.pending => (
          Icons.task_alt_rounded,
          'All caught up!',
          'No pending tasks — great work',
        ),
      _Filter.done => (
          Icons.check_circle_rounded,
          'Nothing completed yet',
          'Start checking off your tasks',
        ),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 36, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

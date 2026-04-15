import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../models/smart_action.dart';

class ActionReviewResult {
  final List<SmartAction> selectedActions;
  final Set<int> executeIndexes;

  const ActionReviewResult({
    required this.selectedActions,
    required this.executeIndexes,
  });
}

class ActionReviewSheet extends StatefulWidget {
  final List<SmartAction> actions;

  const ActionReviewSheet({super.key, required this.actions});

  static Future<ActionReviewResult?> show(
    BuildContext context, {
    required List<SmartAction> actions,
  }) {
    return showModalBottomSheet<ActionReviewResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ActionReviewSheet(actions: actions),
    );
  }

  @override
  State<ActionReviewSheet> createState() => _ActionReviewSheetState();
}

class _ActionReviewSheetState extends State<ActionReviewSheet> {
  late final List<_EditableAction> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.actions.map(_EditableAction.from).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Proposed actions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Select what to save. For actions like calendar/share, you can also choose to execute now.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: _items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) => _ActionTile(
                  item: _items[i],
                  onChanged: () => setState(() {}),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Skip'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _items.isEmpty
                          ? null
                          : () {
                              final selected = <SmartAction>[];
                              final exec = <int>{};
                              for (var idx = 0; idx < _items.length; idx++) {
                                final it = _items[idx];
                                if (!it.include) continue;
                                selected.add(it.toAction());
                                if (it.executeNow) exec.add(selected.length - 1);
                              }
                              Navigator.pop(
                                context,
                                ActionReviewResult(
                                  selectedActions: selected,
                                  executeIndexes: exec,
                                ),
                              );
                            },
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableAction {
  bool include;
  bool executeNow;

  String type;
  DateTime? date;
  String? time;
  String? title;
  String? level;
  String? recipient;
  String? platform;
  int? daysBefore;
  bool isDone;

  _EditableAction({
    required this.include,
    required this.executeNow,
    required this.type,
    required this.date,
    required this.time,
    required this.title,
    required this.level,
    required this.recipient,
    required this.platform,
    required this.daysBefore,
    required this.isDone,
  });

  factory _EditableAction.from(SmartAction a) => _EditableAction(
        include: true,
        executeNow: a.type == 'calendar_event' || a.type == 'share',
        type: a.type,
        date: a.date,
        time: a.time,
        title: a.title,
        level: a.level,
        recipient: a.recipient,
        platform: a.platform,
        daysBefore: a.daysBefore,
        isDone: a.isDone,
      );

  SmartAction toAction() => SmartAction(
        type: type,
        date: date,
        time: time,
        title: title,
        level: level,
        recipient: recipient,
        platform: platform,
        daysBefore: daysBefore,
        isDone: isDone,
      );
}

class _ActionTile extends StatelessWidget {
  final _EditableAction item;
  final VoidCallback onChanged;

  const _ActionTile({required this.item, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final icon = AppConstants.actionIcons[item.type] ?? Icons.auto_awesome_rounded;
    final canExecute = item.type == 'calendar_event' || item.type == 'share';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Checkbox(
                value: item.include,
                onChanged: (v) {
                  item.include = v ?? false;
                  onChanged();
                },
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _titleFor(item),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (item.include) ...[
            const SizedBox(height: 8),
            _Editor(item: item, onChanged: onChanged),
            if (canExecute) ...[
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                value: item.executeNow,
                onChanged: (v) {
                  item.executeNow = v;
                  onChanged();
                },
                title: const Text(
                  'Execute now',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ],
        ],
      ),
    );
  }

  static String _titleFor(_EditableAction a) {
    switch (a.type) {
      case 'calendar_event':
        return 'Calendar event';
      case 'todo':
        return 'To-do';
      case 'priority':
        return 'Priority';
      case 'share':
        return 'Share';
      case 'reminder':
        return 'Reminder';
      case 'folder':
        return 'Folder';
      default:
        return a.type;
    }
  }
}

class _Editor extends StatelessWidget {
  final _EditableAction item;
  final VoidCallback onChanged;

  const _Editor({required this.item, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    switch (item.type) {
      case 'todo':
        return TextFormField(
          initialValue: item.title ?? '',
          decoration: const InputDecoration(
            labelText: 'Task',
            isDense: true,
          ),
          onChanged: (v) {
            item.title = v.trim();
            onChanged();
          },
        );
      case 'calendar_event':
        return Column(
          children: [
            TextFormField(
              initialValue: item.title ?? '',
              decoration: const InputDecoration(
                labelText: 'Title',
                isDense: true,
              ),
              onChanged: (v) {
                item.title = v.trim();
                onChanged();
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final now = DateTime.now();
                      final initial = item.date ?? now;
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(now.year - 1),
                        lastDate: DateTime(now.year + 5),
                        initialDate: initial,
                      );
                      if (picked != null) {
                        item.date = DateTime(picked.year, picked.month, picked.day);
                        onChanged();
                      }
                    },
                    child: Text(item.date == null
                        ? 'Pick date'
                        : '${item.date!.year}-${item.date!.month.toString().padLeft(2, '0')}-${item.date!.day.toString().padLeft(2, '0')}'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _initialTime(item.time),
                      );
                      if (picked != null) {
                        item.time =
                            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        onChanged();
                      }
                    },
                    child: Text(item.time ?? 'Pick time'),
                  ),
                ),
              ],
            ),
          ],
        );
      case 'priority':
        return DropdownButtonFormField<String>(
          value: (item.level == null || item.level!.isEmpty) ? 'normal' : item.level,
          items: const [
            DropdownMenuItem(value: 'high', child: Text('High')),
            DropdownMenuItem(value: 'normal', child: Text('Normal')),
            DropdownMenuItem(value: 'low', child: Text('Low')),
          ],
          onChanged: (v) {
            item.level = v;
            onChanged();
          },
          decoration: const InputDecoration(labelText: 'Level', isDense: true),
        );
      case 'share':
        return Column(
          children: [
            DropdownButtonFormField<String>(
              value: (item.platform == null || item.platform!.isEmpty)
                  ? 'whatsapp'
                  : item.platform,
              items: const [
                DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp')),
                DropdownMenuItem(value: 'email', child: Text('Email')),
              ],
              onChanged: (v) {
                item.platform = v;
                onChanged();
              },
              decoration: const InputDecoration(labelText: 'Platform', isDense: true),
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: item.recipient ?? '',
              decoration: const InputDecoration(
                labelText: 'Recipient (phone/email)',
                isDense: true,
              ),
              onChanged: (v) {
                item.recipient = v.trim();
                onChanged();
              },
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  static TimeOfDay _initialTime(String? hhmm) {
    if (hhmm == null) return const TimeOfDay(hour: 9, minute: 0);
    final parts = hhmm.split(':');
    if (parts.length < 2) return const TimeOfDay(hour: 9, minute: 0);
    final h = int.tryParse(parts[0]) ?? 9;
    final m = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(hour: h, minute: m);
  }
}


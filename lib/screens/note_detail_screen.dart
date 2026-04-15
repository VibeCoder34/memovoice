import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../models/smart_action.dart';
import '../models/voice_note.dart';
import '../providers/folder_provider.dart';
import '../providers/note_provider.dart';
import '../services/calendar_service.dart';
import '../services/share_service.dart';
import '../utils/date_formatter.dart';

class NoteDetailScreen extends ConsumerStatefulWidget {
  final VoiceNote note;

  const NoteDetailScreen({super.key, required this.note});

  @override
  ConsumerState<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends ConsumerState<NoteDetailScreen> {
  late VoiceNote _note;
  bool _showFullTranscript = false;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
  }

  Future<void> _deleteNote() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await ref.read(noteListProvider.notifier).deleteNote(_note.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _editNote() async {
    final summaryCtrl = TextEditingController(text: _note.summary);
    String selectedCategory = _note.category;

    final updated = await showDialog<VoiceNote>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Edit Note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: summaryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Summary',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: AppConstants.categories.map((c) {
                  return DropdownMenuItem(value: c, child: Text(c));
                }).toList(),
                onChanged: (val) {
                  if (val != null) setDlgState(() => selectedCategory = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                ctx,
                _note.copyWith(
                  summary: summaryCtrl.text.trim(),
                  category: selectedCategory,
                  updatedAt: DateTime.now(),
                ),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (updated != null) {
      setState(() => _note = updated);
      await ref.read(noteListProvider.notifier).updateNote(updated);
    }
  }

  Future<void> _editTags() async {
    final tags = List<String>.from(_note.tags);
    final ctrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Edit Tags'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current tags
                if (tags.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: tags.map((tag) {
                      return Chip(
                        label: Text(tag,
                            style: const TextStyle(fontSize: 12)),
                        deleteIcon:
                            const Icon(Icons.close_rounded, size: 14),
                        onDeleted: () =>
                            setDlgState(() => tags.remove(tag)),
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  )
                else
                  Text('No tags yet',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 12),
                // Add tag
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: const InputDecoration(
                          hintText: 'Add a tag…',
                          prefixText: '# ',
                        ),
                        onSubmitted: (val) {
                          final cleaned = val.trim().replaceAll(' ', '-');
                          if (cleaned.isNotEmpty) {
                            final tag = cleaned.startsWith('#')
                                ? cleaned
                                : '#$cleaned';
                            setDlgState(() => tags.add(tag));
                            ctrl.clear();
                          }
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_rounded),
                      onPressed: () {
                        final cleaned =
                            ctrl.text.trim().replaceAll(' ', '-');
                        if (cleaned.isNotEmpty) {
                          final tag = cleaned.startsWith('#')
                              ? cleaned
                              : '#$cleaned';
                          setDlgState(() => tags.add(tag));
                          ctrl.clear();
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );

    // Save if changed
    if (tags != _note.tags) {
      final updated = _note.copyWith(tags: tags, updatedAt: DateTime.now());
      setState(() => _note = updated);
      await ref.read(noteListProvider.notifier).updateNote(updated);
    }
  }

  Future<void> _toggleTodoAction(int index) async {
    final updatedActions = List<SmartAction>.from(_note.actions);
    updatedActions[index] =
        updatedActions[index].copyWith(isDone: !updatedActions[index].isDone);
    final updated =
        _note.copyWith(actions: updatedActions, updatedAt: DateTime.now());
    setState(() => _note = updated);
    await ref.read(noteListProvider.notifier).updateNote(updated);
  }

  void _showShareMenu() {
    final svc = ShareService();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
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
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Copy to Clipboard'),
              onTap: () {
                Navigator.pop(ctx);
                svc.copyToClipboard(
                    '${_note.summary}\n\n${_note.transcript}');
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Copied!')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: const Text('Share'),
              onTap: () {
                Navigator.pop(ctx);
                svc.shareText('${_note.summary}\n\n${_note.transcript}');
              },
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Share via Email'),
              onTap: () {
                Navigator.pop(ctx);
                svc.shareToEmail(_note.transcript, subject: _note.summary);
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: const Text('Share via WhatsApp'),
              onTap: () {
                Navigator.pop(ctx);
                svc.shareToWhatsApp('${_note.summary}\n\n${_note.transcript}');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _moveTo(String folder) async {
    final updated =
        _note.copyWith(folderPath: folder, updatedAt: DateTime.now());
    setState(() => _note = updated);
    await ref.read(noteListProvider.notifier).updateNote(updated);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Moved to $folder')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryColor =
        AppConstants.categoryColors[_note.category] ?? AppColors.primary;
    final folderPaths = ref.watch(folderProvider.notifier).folderPaths;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Note'),
        actions: [
          IconButton(
            icon: Icon(
              _note.isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _note.isFavorite ? const Color(0xFFEF4444) : null,
            ),
            onPressed: () async {
              await ref
                  .read(noteListProvider.notifier)
                  .toggleFavorite(_note.id);
              setState(
                  () => _note = _note.copyWith(isFavorite: !_note.isFavorite));
            },
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editNote,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outlined),
            onPressed: _deleteNote,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category + date
            Row(
              children: [
                _CategoryChip(label: _note.category, color: categoryColor),
                const Spacer(),
                Text(
                  DateFormatter.formatDateTime(_note.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Summary
            Text(
              _note.summary,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),

            // Audio player
            if (_note.audioFilePath != null || _note.audioLengthSeconds > 0)
              _AudioPlayer(
                filePath: _note.audioFilePath,
                durationSeconds: _note.audioLengthSeconds,
              ),

            const SizedBox(height: 16),

            // Transcript card
            _TranscriptCard(
              transcript: _note.transcript,
              showFull: _showFullTranscript,
              onToggle: () =>
                  setState(() => _showFullTranscript = !_showFullTranscript),
            ),
            const SizedBox(height: 16),

            // Tags row (with edit button)
            _TagsRow(
              tags: _note.tags,
              categoryColor: categoryColor,
              onEdit: _editTags,
            ),

            // Folder
            const SizedBox(height: 12),
            _FolderRow(
              folderPath: _note.folderPath,
              onMove: () => _showMoveFolderDialog(folderPaths),
            ),

            // Smart actions
            if (_note.actions.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  const Text(
                    'Smart Actions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_note.actions.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...List.generate(_note.actions.length, (i) {
                return _SmartActionCard(
                  action: _note.actions[i],
                  onToggleDone: _note.actions[i].type == 'todo'
                      ? () => _toggleTodoAction(i)
                      : null,
                );
              }),
            ],

            const SizedBox(height: 28),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                    onPressed: _editNote,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Share'),
                    onPressed: _showShareMenu,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  void _showMoveFolderDialog(List<String> folders) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Move to Folder'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: folders.map((f) {
              return ListTile(
                leading: Icon(
                  Icons.folder_rounded,
                  color: f == _note.folderPath
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  size: 20,
                ),
                title: Text(f, style: const TextStyle(fontSize: 14)),
                selected: f == _note.folderPath,
                selectedColor: AppColors.primary,
                onTap: () {
                  Navigator.pop(ctx);
                  _moveTo(f);
                },
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

// ── Audio Player ──────────────────────────────────────────────────────────────

class _AudioPlayer extends StatefulWidget {
  final String? filePath;
  final int durationSeconds;

  const _AudioPlayer({this.filePath, required this.durationSeconds});

  @override
  State<_AudioPlayer> createState() => _AudioPlayerState();
}

class _AudioPlayerState extends State<_AudioPlayer> {
  final _player = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    if (widget.durationSeconds > 0) {
      _duration = Duration(seconds: widget.durationSeconds);
    }

    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _playerState = s);
    });
    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (widget.filePath == null) return;

    try {
      if (_playerState == PlayerState.playing) {
        await _player.pause();
      } else {
        await _player.play(DeviceFileSource(widget.filePath!));
      }
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  String _fmt(Duration d) => DateFormatter.formatDuration(d);

  @override
  Widget build(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;
    final hasFile = widget.filePath != null;
    final progress = _duration.inSeconds > 0
        ? (_position.inSeconds / _duration.inSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Play/pause button
          GestureDetector(
            onTap: hasFile && !_hasError ? _togglePlay : null,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: hasFile && !_hasError
                    ? AppColors.primary
                    : AppColors.border,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Progress + times
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _fmt(_position),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _fmt(_duration),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress.toDouble(),
                    minHeight: 4,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary),
                  ),
                ),
                if (_hasError)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Audio file unavailable',
                      style: TextStyle(
                          fontSize: 10, color: Color(0xFFEF4444)),
                    ),
                  ),
                if (!hasFile && !_hasError)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Audio not saved on this device',
                      style: TextStyle(
                          fontSize: 10, color: AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Transcript Card ───────────────────────────────────────────────────────────

class _TranscriptCard extends StatelessWidget {
  final String transcript;
  final bool showFull;
  final VoidCallback onToggle;

  const _TranscriptCard({
    required this.transcript,
    required this.showFull,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isTruncated = transcript.length > 300;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TRANSCRIPT',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          AnimatedCrossFade(
            firstChild: Text(
              isTruncated
                  ? '${transcript.substring(0, 300)}…'
                  : transcript,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                height: 1.6,
              ),
            ),
            secondChild: Text(
              transcript,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                height: 1.6,
              ),
            ),
            crossFadeState: showFull
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
          if (isTruncated) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onToggle,
              child: Text(
                showFull ? 'Show less' : 'Show more',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Tags Row ──────────────────────────────────────────────────────────────────

class _TagsRow extends StatelessWidget {
  final List<String> tags;
  final Color categoryColor;
  final VoidCallback onEdit;

  const _TagsRow({
    required this.tags,
    required this.categoryColor,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              ...tags.map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: categoryColor.withAlpha(15),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: categoryColor.withAlpha(50)),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: categoryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }),
              // Edit tags button
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_rounded,
                          size: 11, color: AppColors.textSecondary),
                      SizedBox(width: 4),
                      Text(
                        'Edit tags',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Folder Row ────────────────────────────────────────────────────────────────

class _FolderRow extends StatelessWidget {
  final String folderPath;
  final VoidCallback onMove;

  const _FolderRow({required this.folderPath, required this.onMove});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.folder_outlined,
            size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          folderPath,
          style: const TextStyle(
              fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onMove,
          child: const Text(
            'Move',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Category Chip ─────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String label;
  final Color color;

  const _CategoryChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppConstants.categoryIcons[label] ?? Icons.label_outline,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Smart Action Card ─────────────────────────────────────────────────────────

class _SmartActionCard extends StatelessWidget {
  final SmartAction action;
  final VoidCallback? onToggleDone;

  const _SmartActionCard({required this.action, this.onToggleDone});

  @override
  Widget build(BuildContext context) {
    final isTodo = action.type == 'todo';
    final isDone = action.isDone;
    final icon = AppConstants.actionIcons[action.type] ?? Icons.star_outline;
    final Color accentColor;

    if (action.type == 'priority') {
      accentColor = AppConstants.priorityColors[action.level ?? 'normal'] ??
          AppColors.primary;
    } else if (isTodo && isDone) {
      accentColor = const Color(0xFF16A34A);
    } else {
      accentColor = AppColors.primary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDone
            ? AppColors.surfaceVariant
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDone ? AppColors.border : accentColor.withAlpha(50),
        ),
      ),
      child: Row(
        children: [
          // Icon or checkbox
          if (isTodo)
            GestureDetector(
              onTap: onToggleDone,
              child: Icon(
                isDone
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isDone
                    ? const Color(0xFF16A34A)
                    : AppColors.textSecondary,
                size: 22,
              ),
            )
          else
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accentColor.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: accentColor, size: 17),
            ),
          const SizedBox(width: 12),

          // Label
          Expanded(
            child: Text(
              action.displayLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isDone
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
                decoration:
                    isDone ? TextDecoration.lineThrough : null,
              ),
            ),
          ),

          // Action button
          if (!isTodo) _buildActionButton(context),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    switch (action.type) {
      case 'calendar_event':
        return TextButton(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              final dt = CalendarService.buildEventDateTime(
                  action.date, action.time);
              await CalendarService()
                  .addToCalendar(action.title ?? 'Event', dt);
            } catch (e) {
              messenger.showSnackBar(
                  SnackBar(content: Text(e.toString())));
            }
          },
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Add',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600)),
        );
      case 'share':
        return TextButton(
          onPressed: () {
            final svc = ShareService();
            if (action.platform == 'email') {
              svc.shareToEmail('', recipient: action.recipient);
            } else {
              svc.shareToWhatsApp('', phone: action.recipient);
            }
          },
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Send',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600)),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

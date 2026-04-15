import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../config/constants.dart';
import '../models/processing_step.dart';
import '../models/voice_note.dart';
import '../providers/note_provider.dart';
import '../providers/ui_provider.dart';
import '../services/local_storage_service.dart';
import '../services/calendar_service.dart';
import '../services/share_service.dart';
import '../services/openai_service.dart';
import '../services/whisper_service.dart';
import '../widgets/action_review_sheet.dart';
import '../widgets/loading_indicator.dart';
import 'note_detail_screen.dart';

class ProcessingScreen extends ConsumerStatefulWidget {
  final File audioFile;
  final int durationSeconds;

  const ProcessingScreen({
    super.key,
    required this.audioFile,
    this.durationSeconds = 0,
  });

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _processAudio());
  }

  Future<void> _processAudio() async {
    ref.read(isProcessingProvider.notifier).state = true;
    ref.read(processingStepsProvider.notifier).state = [
      ProcessingStep(name: 'Transcription', status: ProcessingStatus.inProgress),
      ProcessingStep(name: 'Analysis & Summary', status: ProcessingStatus.pending),
      ProcessingStep(name: 'Saving', status: ProcessingStatus.pending),
    ];

    try {
      // Step 1: Transcription
      final whisper = WhisperService();
      final transcript = await whisper.transcribeAudio(widget.audioFile);
      if (_cancelled) return;
      _advanceStep(0, 1);

      // Step 2: AI processing
      final openai = OpenAIService();
      final smartMode = ref.read(appModeProvider) == AppMode.smart;
      final result = await openai.processTranscript(transcript, smartMode);
      if (_cancelled) return;
      _advanceStep(1, 2);

      await Future.delayed(const Duration(milliseconds: 300));
      if (_cancelled) return;
      _advanceStep(2, null);

      final note = VoiceNote(
        id: const Uuid().v4(),
        transcript: transcript,
        summary: result.summary,
        category: result.category,
        tags: result.tags,
        actions: result.actions,
        folderPath: 'Uncategorized',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        audioLengthSeconds: widget.durationSeconds,
        audioFilePath: widget.audioFile.path,
      );

      if (!mounted || _cancelled) return;

      // Let the user review and optionally execute proposed actions.
      final review = result.actions.isEmpty
          ? null
          : await ActionReviewSheet.show(
              context,
              actions: result.actions,
            );

      final selectedActions = review?.selectedActions ?? result.actions;
      final executeIndexes = review?.executeIndexes ?? <int>{};

      final finalNote = note.copyWith(
        actions: selectedActions,
        updatedAt: DateTime.now(),
      );

      await LocalStorageService().saveNote(finalNote);
      await ref.read(noteListProvider.notifier).addNote(finalNote);

      // Execute selected actions (best-effort) after saving.
      if (executeIndexes.isNotEmpty) {
        for (final i in executeIndexes) {
          if (i < 0 || i >= selectedActions.length) continue;
          final action = selectedActions[i];
          try {
            switch (action.type) {
              case 'calendar_event':
                final dt = CalendarService.buildEventDateTime(
                    action.date, action.time);
                await CalendarService().addToCalendar(
                  action.title ?? 'Event',
                  dt,
                );
              case 'share':
                final svc = ShareService();
                final text = '${finalNote.summary}\n\n${finalNote.transcript}';
                if (action.platform == 'email') {
                  await svc.shareToEmail(
                    text,
                    recipient: action.recipient,
                    subject: finalNote.summary,
                  );
                } else {
                  await svc.shareToWhatsApp(text, phone: action.recipient);
                }
            }
          } catch (_) {
            // Ignore execution errors; user can run actions later from the note.
          }
        }
      }

      if (mounted && !_cancelled) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => NoteDetailScreen(note: finalNote)),
        );
      }
    } catch (e) {
      if (mounted && !_cancelled) {
        final steps =
            List<ProcessingStep>.from(ref.read(processingStepsProvider));
        for (final s in steps) {
          if (s.status == ProcessingStatus.inProgress) {
            s.status = ProcessingStatus.failed;
          }
        }
        ref.read(processingStepsProvider.notifier).state = steps;

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Processing Failed'),
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Go Back'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _processAudio();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        ref.read(isProcessingProvider.notifier).state = false;
      }
    }
  }

  void _advanceStep(int completedIndex, int? nextIndex) {
    if (!mounted) return;
    final steps =
        List<ProcessingStep>.from(ref.read(processingStepsProvider));
    steps[completedIndex].status = ProcessingStatus.done;
    if (nextIndex != null && nextIndex < steps.length) {
      steps[nextIndex].status = ProcessingStatus.inProgress;
    }
    ref.read(processingStepsProvider.notifier).state = List.from(steps);
  }

  void _cancel() {
    _cancelled = true;
    ref.read(isProcessingProvider.notifier).state = false;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final steps = ref.watch(processingStepsProvider);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.processGradientStart,
                AppColors.processGradientEnd,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Cancel button top-right
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8, top: 8),
                    child: TextButton.icon(
                      onPressed: _cancel,
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white70, size: 18),
                      label: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ),
                ),

                const Spacer(),

                // Icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 36),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Processing your note…',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Transcribing and analyzing with AI',
                  style: TextStyle(
                      color: Colors.white.withAlpha(180), fontSize: 14),
                ),
                const SizedBox(height: 40),

                // Steps card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(25),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: steps
                          .map((step) => _StepRow(step: step))
                          .toList(),
                    ),
                  ),
                ),

                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final ProcessingStep step;

  const _StepRow({required this.step});

  @override
  Widget build(BuildContext context) {
    Widget icon;
    switch (step.status) {
      case ProcessingStatus.done:
        icon = const Icon(Icons.check_circle_rounded,
            color: Colors.white, size: 22);
      case ProcessingStatus.inProgress:
        icon = PulseAnimation(
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                color: Colors.white, strokeWidth: 2.5),
          ),
        );
      case ProcessingStatus.failed:
        icon = const Icon(Icons.error_outline_rounded,
            color: Color(0xFFFF6B6B), size: 22);
      case ProcessingStatus.pending:
        icon = Icon(Icons.radio_button_unchecked_rounded,
            color: Colors.white.withAlpha(80), size: 22);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 14),
          Text(
            step.name,
            style: TextStyle(
              color: step.status == ProcessingStatus.pending
                  ? Colors.white54
                  : Colors.white,
              fontSize: 15,
              fontWeight: step.status == ProcessingStatus.inProgress
                  ? FontWeight.w600
                  : FontWeight.normal,
            ),
          ),
          const Spacer(),
          if (step.status == ProcessingStatus.done)
            Text('Done',
                style: TextStyle(
                    color: Colors.white.withAlpha(160), fontSize: 12)),
          if (step.status == ProcessingStatus.inProgress)
            Text('In progress…',
                style: TextStyle(
                    color: Colors.white.withAlpha(160), fontSize: 12)),
        ],
      ),
    );
  }
}

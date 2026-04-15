import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../providers/recording_provider.dart';
import '../services/audio_service.dart';
import '../utils/date_formatter.dart';
import '../widgets/waveform_widget.dart';
import 'processing_screen.dart';

enum _ScreenState { ready, starting, recording, stopping }

class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({super.key});

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen>
    with SingleTickerProviderStateMixin {
  final _audio = AudioService();
  Timer? _timer;
  _ScreenState _screenState = _ScreenState.ready;
  String? _permissionError;
  int _elapsedSeconds = 0;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    setState(() => _screenState = _ScreenState.starting);

    final ok = await _audio.startRecording();
    if (!mounted) return;

    if (!ok) {
      setState(() {
        _screenState = _ScreenState.ready;
        _permissionError =
            'Microphone permission denied.\nPlease enable it in Settings.';
      });
      return;
    }

    setState(() {
      _screenState = _ScreenState.recording;
      _elapsedSeconds = 0;
      _permissionError = null;
    });

    ref.read(recordingStateProvider.notifier).state = RecordingState.recording;
    ref.read(recordingDurationProvider.notifier).state = Duration.zero;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSeconds++);
      ref.read(recordingDurationProvider.notifier).state =
          Duration(seconds: _elapsedSeconds);

      if (_elapsedSeconds >= AppConstants.maxRecordingSeconds) {
        _stopRecording();
      }
    });
  }

  Future<void> _stopRecording() async {
    if (_screenState == _ScreenState.stopping) return;
    setState(() => _screenState = _ScreenState.stopping);

    _timer?.cancel();
    final File? audioFile = await _audio.stopRecording();

    if (!mounted) return;

    ref.read(recordingStateProvider.notifier).state = RecordingState.stopped;
    ref.read(recordingDurationProvider.notifier).state = Duration.zero;

    if (audioFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recording failed. Please try again.')),
      );
      Navigator.pop(context);
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ProcessingScreen(
          audioFile: audioFile,
          durationSeconds: _elapsedSeconds,
        ),
      ),
    );
  }

  void _cancelRecording() {
    _timer?.cancel();
    _audio.stopRecording();
    ref.read(recordingStateProvider.notifier).state = RecordingState.idle;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.recordGradientStart, AppColors.recordGradientEnd],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: _screenState == _ScreenState.recording
                          ? _cancelRecording
                          : () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    const Text(
                      'New Voice Note',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              const Spacer(),

              // Main content
              if (_permissionError != null)
                _PermissionError(
                  message: _permissionError!,
                  onBack: () => Navigator.pop(context),
                )
              else if (_screenState == _ScreenState.ready)
                _ReadyState(onTap: _startRecording)
              else if (_screenState == _ScreenState.starting)
                const _StartingState()
              else if (_screenState == _ScreenState.recording)
                _RecordingState(
                  elapsedSeconds: _elapsedSeconds,
                  pulseAnim: _pulseAnim,
                  amplitudeStream: _audio.amplitudeStream,
                  onStop: _stopRecording,
                )
              else
                const _StoppingState(),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Ready State ───────────────────────────────────────────────────────────────

class _ReadyState extends StatelessWidget {
  final VoidCallback onTap;

  const _ReadyState({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(25),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withAlpha(80), width: 2),
            ),
            child: const Icon(
              Icons.mic_rounded,
              color: Colors.white,
              size: 56,
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Tap to start recording',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Up to ${AppConstants.maxRecordingSeconds ~/ 60} minutes',
          style: TextStyle(
            color: Colors.white.withAlpha(180),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 48),
        // Idle waveform hint
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 60),
          child: IdleWaveformWidget(
            color: Colors.white.withAlpha(80),
            height: 40,
          ),
        ),
      ],
    );
  }
}

// ── Starting State ────────────────────────────────────────────────────────────

class _StartingState extends StatelessWidget {
  const _StartingState();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 3,
          ),
        ),
        SizedBox(height: 28),
        Text(
          'Preparing microphone…',
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ],
    );
  }
}

// ── Recording State ───────────────────────────────────────────────────────────

class _RecordingState extends StatelessWidget {
  final int elapsedSeconds;
  final Animation<double> pulseAnim;
  final Stream<double> amplitudeStream;
  final VoidCallback onStop;

  const _RecordingState({
    required this.elapsedSeconds,
    required this.pulseAnim,
    required this.amplitudeStream,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Pulsing mic
        ScaleTransition(
          scale: pulseAnim,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child:
                const Icon(Icons.mic_rounded, color: Colors.white, size: 56),
          ),
        ),
        const SizedBox(height: 20),

        // REC indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFFFF4D4D),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'REC',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Timer
        Text(
          DateFormatter.formatDuration(
              Duration(seconds: elapsedSeconds)),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 56,
            fontWeight: FontWeight.w700,
            letterSpacing: -2,
          ),
        ),
        const SizedBox(height: 32),

        // Waveform
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: WaveformWidget(
            amplitudeStream: amplitudeStream,
            barCount: 13,
            color: Colors.white,
            height: 60,
          ),
        ),
        const SizedBox(height: 48),

        // Stop button
        GestureDetector(
          onTap: onStop,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.stop_rounded,
              color: AppColors.recordGradientEnd,
              size: 38,
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Tap to stop',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}

// ── Stopping State ────────────────────────────────────────────────────────────

class _StoppingState extends StatelessWidget {
  const _StoppingState();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SizedBox(
          width: 64,
          height: 64,
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
        ),
        SizedBox(height: 24),
        Text(
          'Saving recording…',
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ],
    );
  }
}

// ── Permission Error ──────────────────────────────────────────────────────────

class _PermissionError extends StatelessWidget {
  final String message;
  final VoidCallback onBack;

  const _PermissionError({required this.message, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          const Icon(Icons.mic_off_rounded, color: Colors.white, size: 64),
          const SizedBox(height: 20),
          Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }
}

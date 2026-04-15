import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioRecorder _recorder = AudioRecorder();
  String? _currentPath;

  /// Request microphone permission. Returns true if granted.
  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// Check if we already have permission.
  Future<bool> hasPermission() async {
    return _recorder.hasPermission();
  }

  /// Start recording. Returns false if permission denied.
  Future<bool> startRecording() async {
    final granted = await requestPermission();
    if (!granted) return false;

    final dir = await getTemporaryDirectory();
    _currentPath = '${dir.path}/${const Uuid().v4()}.m4a';

    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 44100),
      path: _currentPath!,
    );
    return true;
  }

  /// Stop recording and return the audio file. Null if nothing was recorded.
  Future<File?> stopRecording() async {
    final path = await _recorder.stop();
    if (path == null) return null;
    return File(path);
  }

  /// Stream of amplitude values normalized to [0.0, 1.0].
  /// -60 dBFS → 0.0 (silence), 0 dBFS → 1.0 (max)
  Stream<double> get amplitudeStream {
    return _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .map((amp) => ((amp.current + 60) / 60).clamp(0.0, 1.0));
  }

  Future<bool> get isRecording => _recorder.isRecording();

  Future<void> dispose() async {
    await _recorder.dispose();
  }
}

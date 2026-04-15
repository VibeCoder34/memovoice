import 'package:flutter_riverpod/flutter_riverpod.dart';

enum RecordingState { idle, recording, stopped }

final recordingStateProvider =
    StateProvider<RecordingState>((ref) => RecordingState.idle);

final recordingDurationProvider =
    StateProvider<Duration>((ref) => Duration.zero);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/processing_step.dart';

enum AppMode { quick, smart }

enum SortOrder { newest, oldest, favorites }

// Toggle between Quick / Smart mode
final appModeProvider = StateProvider<AppMode>((ref) => AppMode.smart);

// Global loading flag
final isProcessingProvider = StateProvider<bool>((ref) => false);

// Processing steps shown on ProcessingScreen
final processingStepsProvider =
    StateProvider<List<ProcessingStep>>((ref) => []);

// Selected category filter on HomeScreen
final selectedCategoryProvider = StateProvider<String?>((ref) => null);

// Search query
final searchQueryProvider = StateProvider<String>((ref) => '');

// Sort order
final sortOrderProvider = StateProvider<SortOrder>((ref) => SortOrder.newest);

// Simple rebuild trigger for settings changes stored in Hive.
final settingsVersionProvider = StateProvider<int>((ref) => 0);

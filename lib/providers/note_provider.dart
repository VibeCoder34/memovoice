import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/voice_note.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

class NoteListNotifier extends StateNotifier<List<VoiceNote>> {
  NoteListNotifier() : super([]);

  final _local = LocalStorageService();
  final _supabase = SupabaseService();

  Future<void> loadNotes() async {
    // Cleanup any legacy mock notes that may have been cached from earlier dev builds.
    final cached = _local.getAllNotes();
    final mockIds = cached
        .where((n) => n.id.startsWith('mock_'))
        .map((n) => n.id)
        .toList();
    for (final id in mockIds) {
      await _local.deleteNote(id);
    }

    // Show cached notes immediately (offline-first).
    state = _local.getAllNotes();

    // Then try to refresh from Supabase (if configured + signed in).
    try {
      if (!_supabase.isConfigured) return;
      final remote = await _supabase.fetchNotes();
      for (final note in remote) {
        await _local.saveNote(note);
      }
      state = _local.getAllNotes();
    } catch (_) {
      // Offline / not signed in — keep local cache
    }
  }

  Future<void> addNote(VoiceNote note) async {
    await _local.saveNote(note);
    state = [note, ...state];

    try {
      await _supabase.saveNote(note);
    } catch (_) {}
  }

  Future<void> updateNote(VoiceNote note) async {
    await _local.saveNote(note);
    state = state.map((n) => n.id == note.id ? note : n).toList();

    try {
      await _supabase.updateNote(note);
    } catch (_) {}
  }

  Future<void> deleteNote(String id) async {
    await _local.deleteNote(id);
    state = state.where((n) => n.id != id).toList();

    try {
      await _supabase.deleteNote(id);
    } catch (_) {}
  }

  Future<void> toggleFavorite(String id) async {
    final note = state.firstWhere((n) => n.id == id);
    final updated = note.copyWith(
      isFavorite: !note.isFavorite,
      updatedAt: DateTime.now(),
    );
    await updateNote(updated);
  }
}

final noteListProvider =
    StateNotifierProvider<NoteListNotifier, List<VoiceNote>>(
        (ref) => NoteListNotifier());

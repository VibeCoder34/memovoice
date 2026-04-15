import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/folder.dart';
import '../models/smart_action.dart';
import '../models/voice_note.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  SupabaseClient get _client => Supabase.instance.client;
  String? get _userId => _client.auth.currentUser?.id;

  bool get isConfigured {
    try {
      // Throws if Supabase.initialize() was never called.
      // ignore: unnecessary_statements
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<AuthResponse> signUp(String email, String password) =>
      _client.auth.signUp(email: email, password: password);

  Future<AuthResponse> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<void> signOut() => _client.auth.signOut();

  Stream<AuthState> get authStateStream => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  // ── Notes ─────────────────────────────────────────────────────────────────

  Future<void> saveNote(VoiceNote note) async {
    final uid = _userId;
    if (uid == null) return;

    await _client.from('voice_notes').upsert({
      'id': note.id,
      'user_id': uid,
      'transcript': note.transcript,
      'summary': note.summary,
      'category': note.category,
      'tags': note.tags,
      'full_text': note.transcript,
      'folder_path': note.folderPath,
      'is_favorite': note.isFavorite,
      'audio_duration_seconds': note.audioLengthSeconds,
      'created_at': note.createdAt.toIso8601String(),
      'updated_at': note.updatedAt.toIso8601String(),
    });

    // Save smart actions in separate table (schema: smart_actions).
    await _client.from('smart_actions').delete().eq('note_id', note.id);
    if (note.actions.isNotEmpty) {
      final payloads =
          note.actions.map((a) => _smartActionToRow(note.id, a)).toList();
      await _client.from('smart_actions').insert(payloads);
    }
  }

  Future<List<VoiceNote>> fetchNotes() async {
    final uid = _userId;
    if (uid == null) return [];

    final response = await _client
        .from('voice_notes')
        .select('*, smart_actions(*)')
        .eq('user_id', uid)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => VoiceNote.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateNote(VoiceNote note) async {
    final uid = _userId;
    if (uid == null) return;

    await _client
        .from('voice_notes')
        .update({
          'summary': note.summary,
          'category': note.category,
          'tags': note.tags,
          'folder_path': note.folderPath,
          'is_favorite': note.isFavorite,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', note.id)
        .eq('user_id', uid);

    await _client.from('smart_actions').delete().eq('note_id', note.id);
    if (note.actions.isNotEmpty) {
      final payloads =
          note.actions.map((a) => _smartActionToRow(note.id, a)).toList();
      await _client.from('smart_actions').insert(payloads);
    }
  }

  Future<void> deleteNote(String noteId) async {
    final uid = _userId;
    if (uid == null) return;
    await _client
        .from('voice_notes')
        .delete()
        .eq('id', noteId)
        .eq('user_id', uid);
  }

  Map<String, dynamic> _smartActionToRow(String noteId, SmartAction a) {
    String? dateOnly;
    if (a.date != null) {
      final d = a.date!;
      dateOnly =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    return {
      'note_id': noteId,
      'action_type': a.type,
      'action_date': dateOnly,
      'action_time': a.time,
      'action_title': a.title,
      'action_level': a.level,
      'recipient': a.recipient,
      'platform': a.platform,
      'days_before': a.daysBefore,
      'is_done': a.isDone,
    };
  }

  // ── Folders ───────────────────────────────────────────────────────────────

  Future<void> saveFolder(Folder folder) async {
    final uid = _userId;
    if (uid == null) return;

    await _client.from('folders').upsert({
      'id': folder.id,
      'user_id': uid,
      'name': folder.name,
      'parent_path': folder.parentPath,
      'created_at': folder.createdAt.toIso8601String(),
    });
  }

  Future<List<Folder>> fetchFolders() async {
    final uid = _userId;
    if (uid == null) return [];

    final response = await _client
        .from('folders')
        .select()
        .eq('user_id', uid);

    return (response as List<dynamic>)
        .map((row) => Folder.fromJson(row as Map<String, dynamic>))
        .toList();
  }
}

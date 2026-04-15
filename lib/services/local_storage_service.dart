import 'dart:convert';
import 'package:hive/hive.dart';
import '../config/constants.dart';
import '../models/folder.dart';
import '../models/voice_note.dart';

class LocalStorageService {
  static final LocalStorageService _instance =
      LocalStorageService._internal();
  factory LocalStorageService() => _instance;
  LocalStorageService._internal();

  Box<String> get _notesBox => Hive.box<String>(AppConstants.notesBoxName);
  Box<String> get _foldersBox =>
      Hive.box<String>(AppConstants.foldersBoxName);
  Box<String> get _settingsBox =>
      Hive.box<String>(AppConstants.settingsBoxName);

  // Notes
  Future<void> saveNote(VoiceNote note) async {
    await _notesBox.put(note.id, jsonEncode(note.toJson()));
  }

  Future<void> deleteNote(String id) async {
    await _notesBox.delete(id);
  }

  List<VoiceNote> getAllNotes() {
    return _notesBox.values.map((json) {
      try {
        return VoiceNote.fromJson(jsonDecode(json) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<VoiceNote>().toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  VoiceNote? getNote(String id) {
    final raw = _notesBox.get(id);
    if (raw == null) return null;
    try {
      return VoiceNote.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // Folders
  Future<void> saveFolder(Folder folder) async {
    await _foldersBox.put(folder.id, jsonEncode(folder.toJson()));
  }

  Future<void> deleteFolder(String id) async {
    await _foldersBox.delete(id);
  }

  List<Folder> getAllFolders() {
    return _foldersBox.values.map((json) {
      try {
        return Folder.fromJson(jsonDecode(json) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<Folder>().toList();
  }

  // Settings
  String? getSetting(String key) => _settingsBox.get(key);

  Future<void> setSetting(String key, String value) =>
      _settingsBox.put(key, value);

  // Clear all cached notes
  Future<void> clearNotes() => _notesBox.clear();
}

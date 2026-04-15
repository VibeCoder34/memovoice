import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/folder.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

class FolderNotifier extends StateNotifier<List<Folder>> {
  FolderNotifier() : super([]);

  final _local = LocalStorageService();
  final _supabase = SupabaseService();

  Future<void> loadFolders() async {
    state = _local.getAllFolders();

    try {
      final remote = await _supabase.fetchFolders();
      if (remote.isNotEmpty) {
        for (final f in remote) {
          await _local.saveFolder(f);
        }
        state = _local.getAllFolders();
      }
    } catch (_) {}
  }

  Future<void> addFolder(Folder folder) async {
    await _local.saveFolder(folder);
    state = [...state, folder];

    try {
      await _supabase.saveFolder(folder);
    } catch (_) {}
  }

  List<String> get folderPaths {
    final paths = <String>{'Uncategorized'};
    for (final f in state) {
      paths.add(f.fullPath);
    }
    return paths.toList()..sort();
  }
}

final folderProvider =
    StateNotifierProvider<FolderNotifier, List<Folder>>(
        (ref) => FolderNotifier());

final selectedFolderProvider = StateProvider<String>((ref) => 'All');

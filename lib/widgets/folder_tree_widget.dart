import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/folder.dart';
import '../providers/folder_provider.dart';
import '../providers/note_provider.dart';

class FolderDrawer extends ConsumerWidget {
  final void Function(String folder) onFolderSelected;

  const FolderDrawer({super.key, required this.onFolderSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFolder = ref.watch(selectedFolderProvider);
    final notes = ref.watch(noteListProvider);
    final folders = ref.watch(folderProvider);

    final paths = <String>{'All', 'Uncategorized'};
    for (final f in folders) {
      paths.add(f.fullPath);
    }
    for (final n in notes) {
      paths.add(n.folderPath);
    }
    final sortedPaths = paths.toList()
      ..sort((a, b) {
        if (a == 'All') return -1;
        if (b == 'All') return 1;
        return a.compareTo(b);
      });

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
              child: Text(
                'Folders',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: sortedPaths.map((path) {
                  final isSelected = selectedFolder == path;
                  final count = path == 'All'
                      ? notes.length
                      : notes.where((n) => n.folderPath == path).length;
                  final isChild = path != 'All' && path.contains('/');
                  final indent = isChild ? 32.0 : 16.0;

                  return ListTile(
                    contentPadding: EdgeInsets.fromLTRB(indent, 0, 16, 0),
                    leading: Icon(
                      path == 'All'
                          ? Icons.inbox_outlined
                          : Icons.folder_outlined,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey,
                      size: 20,
                    ),
                    title: Text(
                      path == 'All' ? 'All Notes' : path.split('/').last,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        fontSize: 14,
                      ),
                    ),
                    trailing: count > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withAlpha(25)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.grey,
                              ),
                            ),
                          )
                        : null,
                    selected: isSelected,
                    onTap: () {
                      ref.read(selectedFolderProvider.notifier).state = path;
                      onFolderSelected(path);
                      Navigator.pop(context);
                    },
                  );
                }).toList(),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.create_new_folder_outlined),
              title: const Text('New Folder'),
              onTap: () {
                Navigator.pop(context);
                _showNewFolderDialog(context, ref);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showNewFolderDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final parentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Folder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Folder name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: parentCtrl,
              decoration: const InputDecoration(
                labelText: 'Parent folder (optional)',
                hintText: 'e.g. Work',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isNotEmpty) {
                final folder = Folder(
                  id: const Uuid().v4(),
                  name: name,
                  parentPath: parentCtrl.text.trim(),
                  createdAt: DateTime.now(),
                );
                ref.read(folderProvider.notifier).addFolder(folder);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

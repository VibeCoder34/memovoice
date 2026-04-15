import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../providers/note_provider.dart';
import '../providers/ui_provider.dart';
import '../models/voice_note.dart';
import '../widgets/note_card.dart';
import '../utils/app_router.dart';
import 'note_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(noteListProvider.notifier).loadNotes();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<VoiceNote> _applyFiltersAndSort(List<VoiceNote> all) {
    final selectedCategory = ref.read(selectedCategoryProvider);
    final searchQuery = ref.read(searchQueryProvider).toLowerCase();
    final sort = ref.read(sortOrderProvider);

    var filtered = all.where((n) {
      final categoryMatch =
          selectedCategory == null || n.category == selectedCategory;
      final searchMatch = searchQuery.isEmpty ||
          n.summary.toLowerCase().contains(searchQuery) ||
          n.transcript.toLowerCase().contains(searchQuery) ||
          n.tags.any((t) => t.toLowerCase().contains(searchQuery));
      return categoryMatch && searchMatch;
    }).toList();

    switch (sort) {
      case SortOrder.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case SortOrder.oldest:
        filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case SortOrder.favorites:
        filtered.sort((a, b) {
          if (a.isFavorite == b.isFavorite) {
            return b.createdAt.compareTo(a.createdAt);
          }
          return a.isFavorite ? -1 : 1;
        });
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final allNotes = ref.watch(noteListProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final sort = ref.watch(sortOrderProvider);

    final filtered = _applyFiltersAndSort(allNotes);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, allNotes.length, sort),
      body: Column(
        children: [
          // Active search banner
          if (searchQuery.isNotEmpty)
            _SearchBanner(
              query: searchQuery,
              onClear: () {
                ref.read(searchQueryProvider.notifier).state = '';
                _searchCtrl.clear();
              },
            ),

          // Category filter chips
          _CategoryChips(
            notes: allNotes,
            selected: selectedCategory,
            onSelect: (cat) =>
                ref.read(selectedCategoryProvider.notifier).state = cat,
          ),

          // Notes list
          Expanded(
            child: filtered.isEmpty
                ? _EmptyState(hasFilters: searchQuery.isNotEmpty || selectedCategory != null)
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 120),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final note = filtered[index];
                      // Staggered entrance: cap at index 12 so long lists don't lag
                      final delay = index.clamp(0, 12) * 45;
                      return TweenAnimationBuilder<double>(
                        key: ValueKey(note.id),
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 350 + delay),
                        curve: Curves.easeOutCubic,
                        builder: (_, value, child) => Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 28 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: NoteCard(
                        note: note,
                        onTap: () => _openNote(context, note),
                        onDelete: () => ref
                            .read(noteListProvider.notifier)
                            .deleteNote(note.id),
                        onFavorite: () => ref
                            .read(noteListProvider.notifier)
                            .toggleFavorite(note.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    int totalCount,
    SortOrder sort,
  ) {
    return AppBar(
      backgroundColor: AppColors.background,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('MemoVoice'),
          Text(
            '$totalCount note${totalCount != 1 ? 's' : ''}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      actions: [
        // Search
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () => _showSearchDialog(context),
          tooltip: 'Search',
        ),
        // Sort
        PopupMenuButton<SortOrder>(
          icon: const Icon(Icons.sort_rounded),
          tooltip: 'Sort',
          initialValue: sort,
          onSelected: (s) => ref.read(sortOrderProvider.notifier).state = s,
          itemBuilder: (_) => [
            _sortMenuItem(SortOrder.newest, 'Newest first',
                Icons.arrow_downward_rounded, sort),
            _sortMenuItem(SortOrder.oldest, 'Oldest first',
                Icons.arrow_upward_rounded, sort),
            _sortMenuItem(SortOrder.favorites, 'Favorites first',
                Icons.favorite_rounded, sort),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  PopupMenuItem<SortOrder> _sortMenuItem(
    SortOrder value,
    String label,
    IconData icon,
    SortOrder current,
  ) {
    final selected = current == value;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: selected ? AppColors.primary : AppColors.textSecondary),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.primary : AppColors.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          if (selected) ...[
            const Spacer(),
            const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
          ],
        ],
      ),
    );
  }

  void _openNote(BuildContext context, VoiceNote note) {
    Navigator.push(context, AppRouter.slideUp(NoteDetailScreen(note: note)));
  }

  void _showSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Search Notes'),
        content: TextField(
          controller: _searchCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search summaries, tags, content…',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onSubmitted: (val) {
            ref.read(searchQueryProvider.notifier).state = val.trim();
            Navigator.pop(ctx);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(searchQueryProvider.notifier).state = '';
              _searchCtrl.clear();
              Navigator.pop(ctx);
            },
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(searchQueryProvider.notifier).state =
                  _searchCtrl.text.trim();
              Navigator.pop(ctx);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }
}

// ── Search Banner ─────────────────────────────────────────────────────────────

class _SearchBanner extends StatelessWidget {
  final String query;
  final VoidCallback onClear;

  const _SearchBanner({required this.query, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryLight,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Results for "$query"',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: onClear,
            child: const Icon(Icons.close_rounded,
                size: 16, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

// ── Category Chips ────────────────────────────────────────────────────────────

class _CategoryChips extends StatelessWidget {
  final List<VoiceNote> notes;
  final String? selected;
  final void Function(String? cat) onSelect;

  const _CategoryChips({
    required this.notes,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _Chip(
            label: 'All',
            count: notes.length,
            selected: selected == null,
            color: AppColors.primary,
            onTap: () => onSelect(null),
          ),
          ...AppConstants.categories.map((cat) {
            final count = notes.where((n) => n.category == cat).length;
            final color = AppConstants.categoryColors[cat] ?? AppColors.primary;
            return _Chip(
              label: cat,
              count: count,
              selected: selected == cat,
              color: color,
              onTap: () => onSelect(selected == cat ? null : cat),
            );
          }),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.count,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
        decoration: BoxDecoration(
          color: selected ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textSecondary,
                fontSize: 12,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withAlpha(50)
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final bool hasFilters;

  const _EmptyState({required this.hasFilters});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                hasFilters ? Icons.search_off_rounded : Icons.mic_none_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              hasFilters ? 'No notes found' : 'No notes yet',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Try a different search or filter'
                  : 'Tap the mic button below to capture your first voice note',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

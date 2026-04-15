import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../providers/auth_provider.dart';
import '../providers/ui_provider.dart';
import '../services/local_storage_service.dart';
import '../services/supabase_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appModeProvider);
    final user = ref.watch(currentUserProvider);
    ref.watch(settingsVersionProvider);
    final local = LocalStorageService();
    final lang =
        (local.getSetting(AppConstants.settingWhisperLanguage) ?? '').trim();
    final langLabel = switch (lang) {
      '' => 'Auto-detect',
      'tr' => 'Turkish (tr)',
      'en' => 'English (en)',
      _ => lang,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // ── Account ──────────────────────────────────────────────────────────
          _Section(title: 'Account'),
          if (user != null)
            _Tile(
              icon: Icons.person_rounded,
              iconColor: AppColors.primary,
              title: user.email ?? 'Signed In',
              subtitle: 'Signed in with Supabase',
              trailing: TextButton(
                onPressed: () async => SupabaseService().signOut(),
                child: const Text('Sign Out',
                    style: TextStyle(color: Color(0xFFEF4444))),
              ),
            )
          else
            _Tile(
              icon: Icons.lock_outline_rounded,
              iconColor: AppColors.textSecondary,
              title: 'Not signed in',
              subtitle: 'Notes saved locally only',
            ),

          // ── Processing Mode ───────────────────────────────────────────────────
          _Section(title: 'Processing Mode'),
          _ModeCard(
            mode: AppMode.smart,
            current: mode,
            title: 'Smart Mode',
            subtitle: 'Uses ${AppConstants.smartModeModel} · Extracts calendar events, todos & priorities',
            icon: Icons.auto_awesome_rounded,
            color: AppColors.primary,
            onTap: () => ref.read(appModeProvider.notifier).state = AppMode.smart,
          ),
          const SizedBox(height: 8),
          _ModeCard(
            mode: AppMode.quick,
            current: mode,
            title: 'Quick Mode',
            subtitle: 'Uses ${AppConstants.quickModeModel} · Faster & cheaper, basic summary only',
            icon: Icons.flash_on_rounded,
            color: const Color(0xFFD97706),
            onTap: () => ref.read(appModeProvider.notifier).state = AppMode.quick,
          ),

          // ── Language ──────────────────────────────────────────────────────────
          _Section(title: 'Language'),
          _Tile(
            icon: Icons.translate_rounded,
            iconColor: AppColors.primary,
            title: 'Transcription language',
            subtitle: langLabel,
            onTap: () async {
              final selected = await showModalBottomSheet<String>(
                context: context,
                backgroundColor: AppColors.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (ctx) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const ListTile(
                        title: Text(
                          'Transcription language',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('Auto-detect is recommended.'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Auto-detect'),
                        trailing: lang.isEmpty
                            ? const Icon(Icons.check_rounded,
                                color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.pop(ctx, ''),
                      ),
                      ListTile(
                        title: const Text('Turkish (tr)'),
                        trailing: lang == 'tr'
                            ? const Icon(Icons.check_rounded,
                                color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.pop(ctx, 'tr'),
                      ),
                      ListTile(
                        title: const Text('English (en)'),
                        trailing: lang == 'en'
                            ? const Icon(Icons.check_rounded,
                                color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.pop(ctx, 'en'),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              );

              if (selected == null) return;
              await local.setSetting(
                AppConstants.settingWhisperLanguage,
                selected,
              );
              ref.read(settingsVersionProvider.notifier).state++;
            },
          ),

          // ── Storage ───────────────────────────────────────────────────────────
          _Section(title: 'Storage'),
          _Tile(
            icon: Icons.delete_sweep_rounded,
            iconColor: const Color(0xFFEF4444),
            title: 'Clear Local Cache',
            subtitle: 'Remove all cached notes from this device',
            onTap: () => _confirmClear(context),
          ),

          // ── About ─────────────────────────────────────────────────────────────
          _Section(title: 'About'),
          _Tile(
            icon: Icons.mic_rounded,
            iconColor: AppColors.primary,
            title: 'MemoVoice',
            subtitle: 'Version 1.0.0',
          ),
          _Tile(
            icon: Icons.info_outline_rounded,
            iconColor: AppColors.textSecondary,
            title: 'Powered by',
            subtitle: 'OpenAI Whisper · ${AppConstants.smartModeModel} · Supabase',
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text(
            'This will remove all locally cached notes. Notes synced to Supabase will remain.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await LocalStorageService().clearNotes();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cache cleared')),
        );
      }
    }
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;

  const _Section({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _Tile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        subtitle: Text(subtitle,
            style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondary)),
        trailing: trailing,
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final AppMode mode;
  final AppMode current;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModeCard({
    required this.mode,
    required this.current,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = mode == current;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withAlpha(15) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected ? color : AppColors.textPrimary,
                      )),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      )),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}

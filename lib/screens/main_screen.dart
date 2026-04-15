import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import '../providers/note_provider.dart';
import 'calendar_screen.dart';
import 'home_screen.dart';
import 'recording_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';

enum _Tab { notes, calendar, tasks, settings }

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  _Tab _tab = _Tab.notes;

  static const _screens = [
    HomeScreen(),
    CalendarScreen(),
    TasksScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Pending task badge count
    final notes = ref.watch(noteListProvider);
    final pendingCount = notes
        .expand((n) => n.actions)
        .where((a) => a.type == 'todo' && !a.isDone)
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _AnimatedTabBody(index: _tab.index, screens: _screens),
      floatingActionButton: _CenterFab(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecordingScreen()),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _BottomBar(
        current: _tab,
        pendingTaskCount: pendingCount,
        onTap: (tab) => setState(() => _tab = tab),
      ),
    );
  }
}

// ── Animated Tab Body ─────────────────────────────────────────────────────────

class _AnimatedTabBody extends StatefulWidget {
  final int index;
  final List<Widget> screens;

  const _AnimatedTabBody({required this.index, required this.screens});

  @override
  State<_AnimatedTabBody> createState() => _AnimatedTabBodyState();
}

class _AnimatedTabBodyState extends State<_AnimatedTabBody>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.index;
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..value = 1.0;
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void didUpdateWidget(_AnimatedTabBody old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _fadeCtrl.reverse().then((_) {
        if (mounted) {
          setState(() => _currentIndex = widget.index);
          _fadeCtrl.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: IndexedStack(
        index: _currentIndex,
        children: widget.screens,
      ),
    );
  }
}

// ── Center FAB ────────────────────────────────────────────────────────────────

class _CenterFab extends StatefulWidget {
  final VoidCallback onTap;
  const _CenterFab({required this.onTap});

  @override
  State<_CenterFab> createState() => _CenterFabState();
}

class _CenterFabState extends State<_CenterFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _breathCtrl;
  late Animation<double> _breathAnim;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _breathAnim = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedBuilder(
        animation: _breathAnim,
        builder: (_, child) => Transform.scale(
          scale: _pressed ? 0.93 : _breathAnim.value,
          child: child,
        ),
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.recordGradientStart,
                AppColors.recordGradientEnd,
              ],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(_pressed ? 40 : 90),
                blurRadius: _pressed ? 8 : 20,
                spreadRadius: _pressed ? 0 : 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.mic_rounded, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

// ── Bottom Bar ────────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final _Tab current;
  final int pendingTaskCount;
  final void Function(_Tab) onTap;

  const _BottomBar({
    required this.current,
    required this.pendingTaskCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 10,
      color: AppColors.surface,
      elevation: 8,
      shadowColor: Colors.black.withAlpha(20),
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            // Left side: Notes + Calendar
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _NavItem(
                    icon: Icons.notes_rounded,
                    label: 'Notes',
                    selected: current == _Tab.notes,
                    onTap: () => onTap(_Tab.notes),
                  ),
                  _NavItem(
                    icon: Icons.calendar_month_rounded,
                    label: 'Calendar',
                    selected: current == _Tab.calendar,
                    onTap: () => onTap(_Tab.calendar),
                  ),
                ],
              ),
            ),

            // Center gap for FAB
            const SizedBox(width: 80),

            // Right side: Tasks + Settings
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _NavItem(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Tasks',
                    selected: current == _Tab.tasks,
                    badge: pendingTaskCount > 0 ? pendingTaskCount : null,
                    onTap: () => onTap(_Tab.tasks),
                  ),
                  _NavItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    selected: current == _Tab.settings,
                    onTap: () => onTap(_Tab.settings),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int? badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? AppColors.primary : AppColors.textSecondary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primaryLight
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                if (badge != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                          minWidth: 16, minHeight: 16),
                      child: Text(
                        '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

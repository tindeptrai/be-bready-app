import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/sound_service.dart';
import '../courses/course_list_screen.dart';
import '../review/review_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [
    CourseListScreen(),
    ReviewScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  static const _items = [
    _NavItem(emoji: '📚', label: 'Khóa Học'),
    _NavItem(emoji: '📒', label: 'Ôn Tập'),
    _NavItem(emoji: '📊', label: 'Thống Kê'),
    _NavItem(emoji: '⚙️', label: 'Cài Đặt'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.divider, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: List.generate(_items.length, (i) {
                final selected = _index == i;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: _items[i].label,
                    child: GestureDetector(
                    onTap: () {
                      SoundService.instance.tick();
                      setState(() => _index = i);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: selected
                            ? c.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _items[i].emoji,
                            style: TextStyle(
                              fontSize: selected ? 24 : 22,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _items[i].label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: selected ? c.primary : c.textSub,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: selected ? 4 : 0,
                            height: selected ? 4 : 0,
                            decoration: BoxDecoration(
                              color: c.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String emoji;
  final String label;
  const _NavItem({required this.emoji, required this.label});
}

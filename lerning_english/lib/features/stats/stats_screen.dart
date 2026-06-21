import 'package:flutter/material.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/count_up_text.dart';
import '../../providers/providers.dart';

String _companionAsset(String key) {
  switch (key) {
    case 'think': return 'assets/mascot_think.png';
    case 'celebrate': return 'assets/mascot_celebrate.png';
    case 'sleep': return 'assets/mascot_sleep.png';
    default: return 'assets/mascot_banner.png';
  }
}

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final statsAsync = ref.watch(statsProvider);
    final streak = statsAsync.valueOrNull?.streak ?? 0;
    final todayCount = statsAsync.valueOrNull?.todayCount ?? 0;
    final totalLearned = statsAsync.valueOrNull?.totalLearned ?? 0;
    final masteredWords = statsAsync.valueOrNull?.masteredWords ?? 0;

    const accuracy = 0;
    const totalWords = 0;

    final achievements = _buildAchievements(
      streak: streak,
      totalLearned: totalLearned,
      accuracy: accuracy,
      masteredWords: masteredWords,
      totalWords: totalWords,
    );

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thống Kê 📊',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: c.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Theo dõi tiến trình học tập',
                          style: TextStyle(fontSize: 14, color: c.textSub),
                        ),
                      ],
                    ),
                  ),
                  Consumer(
                    builder: (context, ref, _) {
                      final key = ref.watch(settingsProvider).valueOrNull?['companion'] as String? ?? 'happy';
                      return Image.asset(_companionAsset(key), width: 52, height: 52);
                    },
                  )
                      .animate(onPlay: (ctrl) => ctrl.repeat(reverse: true))
                      .moveY(begin: 0, end: -5, duration: 1400.ms, curve: Curves.easeInOut),
                ],
              ),
              const SizedBox(height: 20),

              // ── 2×2 Stat cards (gradient purple bg) ──
              Row(
                children: [
                  _GradientStatCard(
                    emoji: '🔥',
                    label: 'Chuỗi Ngày',
                    value: '$streak ngày',
                    countValue: streak,
                    suffix: ' ngày',
                    gradientColors: const [Color(0xFFFF6B6B), Color(0xFFE53935)],
                    shadowColor: const Color(0xFFE53935),
                  ),
                  const SizedBox(width: 12),
                  _GradientStatCard(
                    emoji: '📚',
                    label: 'Tổng Từ',
                    value: '$totalLearned',
                    countValue: totalLearned,
                    gradientColors: const [Color(0xFFFFC02E), Color(0xFFF5870C)],
                    shadowColor: const Color(0xFFF9A825),
                  ),
                ],
              )
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 12),
              Row(
                children: [
                  _GradientStatCard(
                    emoji: '⚡',
                    label: 'Hôm Nay',
                    value: '$todayCount từ',
                    countValue: todayCount,
                    suffix: ' từ',
                    gradientColors: const [Color(0xFFFFB347), Color(0xFFF57C00)],
                    shadowColor: const Color(0xFFF57C00),
                  ),
                  const SizedBox(width: 12),
                  _GradientStatCard(
                    emoji: '🌱',
                    label: 'Thành Thạo',
                    value: '$masteredWords từ',
                    countValue: masteredWords,
                    gradientColors: const [Color(0xFF43D88B), Color(0xFF1B9E5B)],
                    shadowColor: const Color(0xFF1B9E5B),
                  ),
                ],
              )
                  .animate(delay: 80.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 20),

              // ── Tuần Này ──
              _WeeklySection()
                  .animate(delay: 160.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.1, end: 0),
              const SizedBox(height: 20),

              // ── Thành Tích ──
              if (achievements.isNotEmpty) ...[
                _AchievementsCard(achievements: achievements)
                    .animate(delay: 240.ms)
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.1, end: 0),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<_Achievement> _buildAchievements({
    required int streak,
    required int totalLearned,
    required int accuracy,
    required int masteredWords,
    required int totalWords,
  }) {
    return [
      _Achievement(
        emoji: '🔥',
        title: 'Chuỗi 7 Ngày',
        desc: 'Học liên tục 7 ngày liên tiếp',
        unlocked: streak >= 7,
        progress: streak / 7,
      ),
      _Achievement(
        emoji: '📚',
        title: 'Từ Điển Mini',
        desc: 'Học được 50 từ đầu tiên',
        unlocked: totalLearned >= 50,
        progress: totalLearned / 50,
      ),
      _Achievement(
        emoji: '🌟',
        title: 'Thành Thạo',
        desc: 'Thành thạo 100 từ',
        unlocked: masteredWords >= 100,
        progress: masteredWords / 100,
      ),
      _Achievement(
        emoji: '🎯',
        title: 'Thiện Xạ',
        desc: 'Đạt 80% độ chính xác',
        unlocked: accuracy >= 80,
        progress: accuracy / 80,
      ),
      _Achievement(
        emoji: '🏆',
        title: 'Học Bá',
        desc: 'Thành thạo 500 từ',
        unlocked: masteredWords >= 500,
        progress: masteredWords / 500,
      ),
    ];
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Gradient stat card (purple bg, white text)
// ─────────────────────────────────────────────────────────────────────────────
class _GradientStatCard extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final int countValue;
  final String? suffix;
  final List<Color> gradientColors;
  final Color shadowColor;

  const _GradientStatCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.countValue,
    this.suffix,
    this.gradientColors = const [Color(0xFFFFC02E), Color(0xFFF5870C)],
    this.shadowColor = const Color(0xFFF9A825),
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: shadowColor.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$emoji $label',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 8),
            CountUpText(
              value: countValue,
              formatter: suffix != null ? (v) => '$v$suffix' : null,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Weekly bar chart card
// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
// Weekly section: fetch từ API rồi render _WeeklyCard
// ─────────────────────────────────────────────────────────────────────────────
class _WeeklySection extends ConsumerWidget {
  const _WeeklySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final weeklyAsync = ref.watch(weeklyStatsProvider);
    const weekLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    return weeklyAsync.when(
      loading: () => Container(
        height: 160,
        padding: const EdgeInsets.all(16),
        decoration: figmaCard(c),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tuần Này', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.textMain)),
            const Spacer(),
            const MascotLoader(),
            const Spacer(),
          ],
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) => _WeeklyCard(
        weekLabels: weekLabels,
        weekdayCounts: (data['weekdayCounts'] as Map<int, int>),
        todayWd: data['todayWd'] as int,
      ),
    );
  }
}

class _WeeklyCard extends StatelessWidget {
  final List<String> weekLabels;
  final Map<int, int> weekdayCounts;
  final int todayWd;

  const _WeeklyCard({
    required this.weekLabels,
    required this.weekdayCounts,
    required this.todayWd,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final maxCount = weekdayCounts.values.fold(0, (a, b) => a > b ? a : b);
    const barMaxHeight = 80.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: figmaCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tuần Này',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: c.textMain,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final count = weekdayCounts[i] ?? 0;
              final barH = maxCount == 0
                  ? 4.0
                  : (count / maxCount * barMaxHeight).clamp(4.0, barMaxHeight);
              final isToday = i == todayWd;
              final isDone = count > 0 && !isToday;

              return Expanded(
                child: Column(
                  children: [
                    // Count label
                    SizedBox(
                      height: 20,
                      child: count > 0
                          ? Center(
                              child: Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: c.textSub,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 4),
                    // Bar
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: barH),
                      duration: Duration(milliseconds: 600 + i * 60),
                      curve: Curves.easeOut,
                      builder: (_, h, __) => Container(
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          gradient: count > 0 ? kPrimaryGradient : null,
                          color: count == 0 ? c.surfaceAlt : null,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6)),
                          boxShadow: isToday && count > 0
                              ? [BoxShadow(
                                  color: c.primary.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                )]
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Day label
                    Text(
                      weekLabels[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isToday ? c.primary : c.textSub,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // ✅ icon for completed days
                    SizedBox(
                      height: 14,
                      child: isDone
                          ? const Text('✅', style: TextStyle(fontSize: 10))
                          : isToday
                              ? Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: c.primary,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Achievements card
// ─────────────────────────────────────────────────────────────────────────────
class _Achievement {
  final String emoji;
  final String title;
  final String desc;
  final bool unlocked;
  final double progress; // 0.0 → 1.0+

  const _Achievement({
    required this.emoji,
    required this.title,
    required this.desc,
    required this.unlocked,
    required this.progress,
  });
}

class _AchievementsCard extends StatelessWidget {
  final List<_Achievement> achievements;
  const _AchievementsCard({required this.achievements});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: figmaCard(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thành Tích 🏆',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: c.textMain,
            ),
          ),
          const SizedBox(height: 12),
          ...achievements.asMap().entries.map((e) {
            final i = e.key;
            final ach = e.value;
            return _AchievementRow(achievement: ach, index: i);
          }),
        ],
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  final _Achievement achievement;
  final int index;
  const _AchievementRow({required this.achievement, required this.index});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ach = achievement;
    final prog = ach.progress.clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ach.unlocked
            ? c.primary.withValues(alpha: 0.05)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Icon box
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ach.unlocked ? c.primarySoft : c.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(ach.emoji,
                  style: TextStyle(fontSize: 20,
                      color: ach.unlocked ? null : null)),
            ),
          ),
          const SizedBox(width: 12),
          // Text + progress
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ach.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: ach.unlocked ? c.textMain : c.textSub,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ach.desc,
                  style: TextStyle(fontSize: 12, color: c.textSub),
                ),
                if (!ach.unlocked && prog > 0) ...[
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: prog),
                      duration: Duration(milliseconds: 700 + index * 100),
                      curve: Curves.easeOut,
                      builder: (_, v, __) => Stack(
                        children: [
                          Container(height: 5, width: double.infinity, color: c.surfaceAlt),
                          FractionallySizedBox(
                            widthFactor: v,
                            child: Container(
                              height: 5,
                              decoration: BoxDecoration(
                                gradient: kPrimaryGradient,
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Status
          if (ach.unlocked)
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: c.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text('✓',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: c.success)),
              ),
            )
          else
            Icon(Icons.lock_outline_rounded, size: 18, color: c.textSub.withValues(alpha: 0.5)),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: index * 60))
        .fadeIn(duration: 250.ms)
        .slideX(begin: 0.05, end: 0);
  }
}

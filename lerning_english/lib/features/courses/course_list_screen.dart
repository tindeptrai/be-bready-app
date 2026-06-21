import 'package:flutter/material.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/course.dart';
import '../../providers/providers.dart';
import '../decks/deck_list_screen.dart';
import '../dictionary/dictionary_screen.dart';

// Gradient màu icon box — tím, cam, teal, hồng (theo Figma)
const _kIconGradients = [
  [Color(0xFFEDE9FF), Color(0xFFD4CFFF)],
  [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
  [Color(0xFFE0F7F5), Color(0xFFB2DFDB)],
  [Color(0xFFFFE9F3), Color(0xFFFFCCE5)],
];
const _kIconColors = [
  Color(0xFFF9A825),
  Color(0xFFF0A23C),
  Color(0xFF4ECDC4),
  Color(0xFFFF6B9D),
];
const _kEmojis = ['📚', '🎓', '🌍', '💡', '🧠', '📖', '✨', '🏆'];

class CourseListScreen extends ConsumerWidget {
  const CourseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final coursesAsync = ref.watch(coursesProvider);
    final settings = ref.watch(settingsProvider).valueOrNull ?? {};
    final statsAsync = ref.watch(statsProvider);
    final streak = statsAsync.valueOrNull?.streak ?? 0;
    final todayCount = statsAsync.valueOrNull?.todayCount ?? 0;
    final dailyGoal = (settings['cardsPerDay'] as int?) ?? 20;
    final companionKey = (settings['companion'] as String?) ?? 'happy';
    final companionAsset = _companionAsset(companionKey);
    // Tên người dùng (lưu khi đăng nhập/đăng ký) để chào cá nhân hóa
    final userName =
        Hive.box('settings').get('userName', defaultValue: '') as String;
    final firstName = userName.trim().isEmpty
        ? ''
        : userName.trim().split(' ').last; // lấy tên gọi cho gọn

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: coursesAsync.when(
          loading: () => const MascotLoader(),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (courses) => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Greeting row ──
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  firstName.isEmpty
                                      ? 'XIN CHÀO! 👋'
                                      : 'XIN CHÀO, ${firstName.toUpperCase()}! 👋',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: c.textSub,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Học gì hôm nay?',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    color: c.textMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Streak badge + nút tra từ điển
                          Row(
                            children: [
                              if (streak > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: c.warning,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '🔥 $streak ngày',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: c.textMain,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Semantics(
                                button: true,
                                label: 'Tra từ điển',
                                child: GestureDetector(
                                  onTap: () {
                                    SoundService.instance.tick();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const DictionaryScreen()),
                                    );
                                  },
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: c.primarySoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(Icons.menu_book_rounded,
                                        color: c.primary, size: 22),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ── Mục Tiêu Hôm Nay banner ──
                      _DailyGoalBanner(
                        todayCount: todayCount,
                        dailyGoal: dailyGoal,
                        companionAsset: companionAsset,
                      ),
                      const SizedBox(height: 24),

                      // ── Section heading ──
                      Text(
                        'Khóa Học Của Bạn',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: c.textMain,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // ── Course list / empty state ──
              if (courses.isEmpty)
                SliverFillRemaining(
                  child: _EmptyState(
                    onAdd: () => _showCourseDialog(context, ref),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _CourseCard(course: courses[i], index: i),
                      childCount: courses.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

}

void _showCourseDialog(BuildContext context, WidgetRef ref,
    [Course? existing]) {
    final nameCtrl = TextEditingController(text: existing?.name);
    final descCtrl = TextEditingController(text: existing?.description);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Khóa học mới' : 'Sửa khóa học'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Tên khóa học'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration:
                  const InputDecoration(labelText: 'Mô tả (tùy chọn)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy')),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              try {
                if (existing != null) {
                  existing
                    ..name = name
                    ..description = descCtrl.text.trim();
                  await ref.read(courseRepositoryProvider).updateViaApi(existing);
                } else {
                  final course = Course(
                    id: 'tmp',
                    name: name,
                    description: descCtrl.text.trim(),
                    createdAt: DateTime.now(),
                  );
                  await ref.read(courseRepositoryProvider).createViaApi(course);
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lỗi lưu khóa học. Kiểm tra lại mạng.')),
                  );
                }
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
}

// ─────────────────────────────────────────────────────────────────────────────
String _companionAsset(String key) {
  switch (key) {
    case 'think':
      return 'assets/mascot_think.png';
    case 'celebrate':
      return 'assets/mascot_celebrate.png';
    case 'sleep':
      return 'assets/mascot_sleep.png';
    default:
      return 'assets/mascot_banner.png';
  }
}

// Daily Goal Banner — gradient tím, mascot, progress
// ─────────────────────────────────────────────────────────────────────────────
class _DailyGoalBanner extends StatelessWidget {
  final int todayCount;
  final int dailyGoal;
  final String companionAsset;
  const _DailyGoalBanner(
      {required this.todayCount, required this.dailyGoal, required this.companionAsset});

  @override
  Widget build(BuildContext context) {
    final progress =
        dailyGoal == 0 ? 0.0 : (todayCount / dailyGoal).clamp(0.0, 1.0);
    final remaining = (dailyGoal - todayCount).clamp(0, dailyGoal);
    final isDone = todayCount >= dailyGoal;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: kPrimaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF9A825).withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Label
              Text(
                'MỤC TIÊU HÔM NAY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.9),
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              // Big number
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: todayCount),
                duration: const Duration(milliseconds: 800),
                builder: (_, v, __) => RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$v',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      TextSpan(
                        text: ' / $dailyGoal từ',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOut,
                  builder: (_, v, __) => Stack(
                    children: [
                      Container(
                        height: 10,
                        width: double.infinity,
                        color: const Color(0xFFE8EAF6).withValues(alpha: 0.35),
                      ),
                      FractionallySizedBox(
                        widthFactor: v,
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Hint text
              Text(
                isDone
                    ? '🎉 Hoàn thành mục tiêu hôm nay!'
                    : 'Chỉ còn $remaining từ nữa thôi! Cố lên! 💪',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          // Mascot
          Positioned(
            right: -4,
            top: -16,
            child: Image.asset(companionAsset, width: 90, height: 90)
                .animate(onPlay: (ctrl) => ctrl.repeat(reverse: true))
                .moveY(begin: 0, end: -6, duration: 1500.ms,
                    curve: Curves.easeInOut),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Course Card — theo đúng Figma: icon box + name + % + desc + bar + stats
// ─────────────────────────────────────────────────────────────────────────────
class _CourseCard extends ConsumerWidget {
  final Course course;
  final int index;
  const _CourseCard({required this.course, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final topicsAsync = ref.watch(decksForCourseProvider(course.id));
    final topicCount = topicsAsync.valueOrNull?.length ?? 0;
    const int totalCards = 0;
    const int learnedCards = 0;
    const int percent = 0;
    const double progressRatio = 0.0;

    final iconBg = _kIconGradients[index % _kIconGradients.length];
    final iconColor = _kIconColors[index % _kIconColors.length];
    final emoji = _kEmojis[index % _kEmojis.length];
    final isNew = totalCards == 0 || learnedCards == 0;

    return GestureDetector(
      onTap: () {
        SoundService.instance.tick();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TopicListScreen(course: course)),
        );
      },
      onLongPress: () => _showOptions(context, ref),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: figmaCard(c),
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon box (56×56)
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: iconBg,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(emoji,
                      style: const TextStyle(fontSize: 26)),
                ),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + % badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            course.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: c.textMain,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isNew ? c.surfaceAlt : c.primarySoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isNew ? 'Mới' : '$percent%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isNew ? c.textSub : c.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (course.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        course.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.textSub),
                      ),
                    ],
                    const SizedBox(height: 8),
                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Stack(
                        children: [
                          Container(
                            height: 8,
                            width: double.infinity,
                            color: c.surfaceAlt,
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: progressRatio),
                            duration: Duration(milliseconds: 600 + index * 80),
                            curve: Curves.easeOut,
                            builder: (_, v, __) => FractionallySizedBox(
                              widthFactor: v,
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [iconColor, iconColor.withValues(alpha: 0.6)],
                                  ),
                                  borderRadius: BorderRadius.circular(100),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Stats row
                    Text(
                      '$learnedCards / $totalCards từ · $topicCount chủ đề',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.textSub),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    )
        .animate(delay: Duration(milliseconds: index * 60))
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.12, end: 0, duration: 300.ms, curve: Curves.easeOut);
  }

  void _showOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Sửa'),
              onTap: () {
                Navigator.pop(ctx);
                _showCourseDialog(context, ref, course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Xóa', style: TextStyle(color: Colors.red)),
              subtitle: const Text('Xóa cả chủ đề và từ vựng bên trong'),
              onTap: () {
                Navigator.pop(ctx);
                // Server cascade xóa decks + cards
                ref.read(courseRepositoryProvider).deleteViaApi(course.id).then((_) {
                  ref.invalidate(coursesProvider);
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty State
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📚', style: TextStyle(fontSize: 64))
              .animate()
              .fadeIn(duration: 500.ms)
              .then()
              .scale(
                begin: const Offset(1, 1),
                end: const Offset(1.08, 1.08),
                duration: 700.ms,
                curve: Curves.easeInOut,
              )
              .then()
              .scale(
                begin: const Offset(1.08, 1.08),
                end: const Offset(1, 1),
                duration: 700.ms,
              ),
          const SizedBox(height: 16),
          Text(
            'Chưa có khóa học nào',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: c.textMain),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 6),
          Text(
            'Nhấn + để tạo khóa học đầu tiên!',
            style: TextStyle(fontSize: 14, color: c.textSub),
          ).animate().fadeIn(delay: 350.ms),
          const SizedBox(height: 28),
          Pressable(
            onTap: onAdd,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                gradient: kPrimaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF9A825).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'Tạo khóa học',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
          ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2),
        ],
      ),
    );
  }
}

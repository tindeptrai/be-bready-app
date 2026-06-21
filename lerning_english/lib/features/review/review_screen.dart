import 'package:flutter/material.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/flashcard.dart';
import '../../providers/providers.dart';
import 'practice_screen.dart';

String _companionAsset(String key) {
  switch (key) {
    case 'think': return 'assets/mascot_think.png';
    case 'celebrate': return 'assets/mascot_celebrate.png';
    case 'sleep': return 'assets/mascot_sleep.png';
    default: return 'assets/mascot_banner.png';
  }
}

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(notebookProvider);
      ref.invalidate(statsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final notebookAsync = ref.watch(notebookProvider);
    final todayCount = ref.watch(statsProvider).valueOrNull?.todayCount ?? 0;
    final now = DateTime.now();
    final masteredCount = notebookAsync.valueOrNull?.where((w) => w.level >= 5).length ?? 0;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: notebookAsync.when(
          loading: () => const MascotLoader(),
          error: (e, _) => Center(child: Text('Lỗi: $e')),
          data: (words) {
            final dueCount = words.where((w) => !w.dueDate.isAfter(now)).length;

            return Column(
              children: [
                // ── Header ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ôn Tập 📖',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: c.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ôn lại những từ chưa thuộc',
                        style: TextStyle(fontSize: 14, color: c.textSub),
                      ),
                      const SizedBox(height: 16),

                      // ── Stats row ──
                      Row(
                        children: [
                          _StatCard(label: 'Cần Ôn', count: dueCount, color: c.danger),
                          const SizedBox(width: 10),
                          _StatCard(label: 'Đã Thuộc', count: masteredCount, color: c.success),
                          const SizedBox(width: 10),
                          _StatCard(label: 'Hôm Nay', count: todayCount, color: c.primary),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),

                // ── Notebook content ──
                Expanded(
                  child: words.isEmpty
                      ? _EmptyNotebook()
                      : _NotebookList(words: words),
                ),

                // ── CTA button ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: _CtaButton(words: words),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat card
// ─────────────────────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _StatCard({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: figmaCard(c),
        child: Column(
          children: [
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: count),
              duration: const Duration(milliseconds: 700),
              builder: (_, v, __) => Text(
                '$v',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color),
              ),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textSub)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyNotebook extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 48))
              .animate()
              .scale(begin: const Offset(0.5, 0.5), duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          Text(
            'Tuyệt vời! Bạn chưa quên\ntừ nào cả 🎊',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textMain),
          ),
          const SizedBox(height: 8),
          Text(
            'Học thêm để có từ mới trong sổ tay',
            style: TextStyle(fontSize: 13, color: c.textSub),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Notebook word list
// ─────────────────────────────────────────────────────────────────────────────
class _NotebookList extends StatelessWidget {
  final List<Flashcard> words;
  const _NotebookList({required this.words});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'Sổ Tay Ôn Tập',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.textMain),
              ),
              const Spacer(),
              Consumer(
                builder: (context, ref, _) {
                  final key = ref.watch(settingsProvider).valueOrNull?['companion'] as String? ?? 'happy';
                  return Image.asset(_companionAsset(key), width: 40, height: 40);
                },
              )
                  .animate(onPlay: (ctrl) => ctrl.repeat(reverse: true))
                  .moveY(begin: 0, end: -4, duration: 1200.ms, curve: Curves.easeInOut),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            itemCount: words.length,
            itemBuilder: (_, i) {
              final card = words[i];
              return _WordCard(card: card, deckName: '', index: i);
            },
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Word card item
// ─────────────────────────────────────────────────────────────────────────────
class _WordCard extends StatelessWidget {
  final Flashcard card;
  final String deckName;
  final int index;
  const _WordCard({required this.card, required this.deckName, required this.index});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final dots = card.forgotCount.clamp(0, 3);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: figmaCard(c),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.front,
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900, color: c.textMain)),
                const SizedBox(height: 4),
                Text(card.back,
                    style: TextStyle(fontSize: 14, color: c.textSub),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (deckName.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: c.primarySoft, borderRadius: BorderRadius.circular(100)),
                    child: Text(deckName,
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700, color: c.primary)),
                  ),
                ],
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => Container(
                margin: const EdgeInsets.only(bottom: 4),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    color: i < dots ? c.warning : c.surfaceAlt, shape: BoxShape.circle),
              ),
            ),
          ),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: index * 50))
        .fadeIn(duration: 250.ms)
        .slideX(begin: 0.05, end: 0);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CTA button
// ─────────────────────────────────────────────────────────────────────────────
class _CtaButton extends StatelessWidget {
  final List<Flashcard> words;
  const _CtaButton({required this.words});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isEmpty = words.isEmpty;

    return Pressable(
      onTap: isEmpty
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PracticeScreen(cards: words, allCards: words),
                ),
              );
            },
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          gradient: isEmpty ? null : kPrimaryGradient,
          color: isEmpty ? c.surfaceAlt : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isEmpty
              ? null
              : [BoxShadow(
                  color: const Color(0xFFF9A825).withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )],
        ),
        child: Center(
          child: Text(
            isEmpty
                ? '📖 Chưa có từ nào để ôn'
                : '⚡ Ôn Tập Ngay (${words.length} từ)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: isEmpty ? c.textSub : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

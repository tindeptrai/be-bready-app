import 'package:flutter/material.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/categories.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/course.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../data/models/deck.dart';
import '../../providers/providers.dart';
import '../study/study_screen.dart';

/// Ảnh đại diện chuẩn cho chủ đề — lấy theo tên deck (tiếng Anh) qua LoremFlickr,
/// deterministic nhờ lock nên mỗi chủ đề luôn ra cùng 1 ảnh khớp từ khóa.
String deckImageUrl(String name) {
  const stop = {'a', 'an', 'the', 'of', 'and', 'in', 'on', 'to'};
  final words = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z\s]'), '')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !stop.contains(w))
      .toList();
  final tags = (words.isEmpty ? ['vocabulary'] : words).take(2).join(',');
  var h = 0;
  for (final code in name.codeUnits) {
    h = (h * 31 + code) % 100000;
  }
  return 'https://loremflickr.com/200/200/${Uri.encodeComponent(tags)}?lock=${h + 1}';
}

class TopicListScreen extends ConsumerWidget {
  final Course course;
  const TopicListScreen({super.key, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final decksAsync = ref.watch(decksForCourseProvider(course.id));

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Text(course.name),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: c.primary),
            onPressed: () => _showDeckDialog(context, ref),
          ),
        ],
      ),
      body: decksAsync.when(
        loading: () => const MascotLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (decks) {
          if (decks.isEmpty) {
            return Center(
              child: Text(
                'Chưa có chủ đề nào.\nNhấn + để thêm chủ đề!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: c.textSub),
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // _ProgressCard(
                      //   totalCards: totalCards,
                      //   masteredCards: masteredCards,
                      //   overallRatio: overallRatio,
                      //   decksDue: decksDue,
                      //   deckCount: decks.length,
                      // ),
                      const SizedBox(height: 16),
                      Text(
                        'Chủ đề (${decks.length})',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: c.textSub,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DeckGridCard(deck: decks[i]),
                    ),
                    childCount: decks.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeckDialog(BuildContext context, WidgetRef ref,
      [Deck? existing]) {
    showDialog(
      context: context,
      builder: (_) =>
          DeckFormDialog(existing: existing, ref: ref, courseId: course.id),
    );
  }
}

// ─────────────────────────────────────────────
// Progress card
// ─────────────────────────────────────────────
class _ProgressCard extends StatelessWidget {
  final int totalCards;
  final int masteredCards;
  final double overallRatio;
  final int decksDue;
  final int deckCount;
  const _ProgressCard({
    required this.totalCards,
    required this.masteredCards,
    required this.overallRatio,
    required this.decksDue,
    required this.deckCount,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pct = (overallRatio * 100).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tiến độ tổng',
                        style: TextStyle(
                            fontSize: 12,
                            color: c.textSub,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text('$pct%',
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: c.textMain)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$masteredCards/$totalCards thành thạo',
                      style: TextStyle(
                          fontSize: 12,
                          color: c.success,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('$decksDue chủ đề cần học',
                      style: TextStyle(
                          fontSize: 12, color: c.warning)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: overallRatio,
              minHeight: 6,
              backgroundColor: c.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(c.primary),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// 2-column deck grid card
// ─────────────────────────────────────────────
class _DeckGridCard extends ConsumerWidget {
  final Deck deck;
  const _DeckGridCard({required this.deck});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final progressAsync = ref.watch(deckProgressProvider(deck.id));
    final cat = categoryByName(deck.category);
    final progress = progressAsync.valueOrNull;
    final total = progress?.total ?? 0;
    final learned = progress?.learned ?? 0;
    final isCompleted = total > 0 && (progress?.masteredRatio ?? 0) >= 1.0;

    return Container(
      decoration: BoxDecoration(
        color: isCompleted ? c.success.withValues(alpha: 0.08) : c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted ? c.success.withValues(alpha: 0.4) : c.divider,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          SoundService.instance.tick();
          final newLimit = Hive.box('settings')
              .get('cardsPerDay', defaultValue: 20) as int;
          try {
            var cards = await ref
                .read(flashcardRepositoryProvider)
                .getDueCards(deck.id, dailyNewBudget: newLimit);
            if (!context.mounted) return;

            // Fallback: deck không có cards nào (chưa seed hoặc deck trống)
            if (cards.isEmpty) {
              cards = await ref
                  .read(flashcardRepositoryProvider)
                  .getByDeck(deck.id);
              if (!context.mounted) return;
              if (cards.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chủ đề chưa có từ vựng nào.')),
                );
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ôn lại toàn bộ chủ đề'),
                  duration: Duration(seconds: 1),
                ),
              );
            }
            await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => StudyScreen.forDeck(deck: deck, cards: cards)),
            );
            // Sau khi học xong, cập nhật lại tiến độ + sổ tay + stats
            ref.invalidate(cardsForDeckProvider(deck.id));
            ref.invalidate(deckProgressProvider(deck.id));
            ref.invalidate(statsProvider);
            ref.invalidate(notebookProvider);
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Không tải được thẻ. Kiểm tra mạng.')),
              );
            }
          }
        },
        onLongPress: () => _showOptions(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Ảnh đại diện chủ đề (theo tên deck) — lỗi thì về icon category
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Image.network(
                    deckImageUrl(deck.name),
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, p) => p == null
                        ? child
                        : Container(color: cat.color.withValues(alpha: 0.15)),
                    errorBuilder: (_, __, ___) => Container(
                      color: cat.color.withValues(alpha: 0.15),
                      child: Icon(cat.icon, color: cat.color, size: 22),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Tên + mô tả + số từ
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textMain),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$total từ${deck.description.isNotEmpty ? ' · ${deck.description}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.textSub),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Badge trạng thái
              if (isCompleted)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: c.success, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: learned > 0 ? c.success.withValues(alpha: 0.12) : c.surfaceAlt,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    learned > 0 ? 'Đã học' : 'Chưa học',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: learned > 0 ? c.success : c.textSub,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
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
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (_) => DeckFormDialog(
                      existing: deck,
                      ref: ref,
                      courseId: deck.courseId),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                // Server cascade xóa cards khi xóa deck
                ref.read(deckRepositoryProvider).deleteViaApi(deck.id);
                ref.invalidate(decksForCourseProvider(deck.courseId));
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Deck form dialog (unchanged logic)
// ─────────────────────────────────────────────
class DeckFormDialog extends StatefulWidget {
  final Deck? existing;
  final WidgetRef ref;
  final String courseId;
  const DeckFormDialog({
    super.key,
    this.existing,
    required this.ref,
    required this.courseId,
  });

  @override
  State<DeckFormDialog> createState() => _DeckFormDialogState();
}

class _DeckFormDialogState extends State<DeckFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late String _category;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name);
    _descCtrl = TextEditingController(text: widget.existing?.description);
    _category = widget.existing?.category ?? 'General';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New Deck' : 'Edit Deck'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descCtrl,
              decoration:
                  const InputDecoration(labelText: 'Description (optional)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Topic'),
              items: kCategories
                  .map((c) => DropdownMenuItem(
                        value: c.name,
                        child: Row(
                          children: [
                            Icon(c.icon, color: c.color, size: 18),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _category = v ?? _category),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context);
            try {
              if (widget.existing != null) {
                widget.existing!
                  ..name = name
                  ..description = _descCtrl.text.trim()
                  ..category = _category;
                await widget.ref.read(deckRepositoryProvider).updateViaApi(widget.existing!);
              } else {
                final deck = Deck(
                  id: 'tmp',
                  name: name,
                  description: _descCtrl.text.trim(),
                  createdAt: DateTime.now(),
                  category: _category,
                  courseId: widget.courseId,
                );
                await widget.ref.read(deckRepositoryProvider).createViaApi(deck);
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Lỗi lưu chủ đề. Kiểm tra lại mạng.')),
                );
              }
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

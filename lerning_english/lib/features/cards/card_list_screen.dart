import 'package:flutter/material.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/deck.dart';
import '../../data/models/flashcard.dart';
import '../../providers/providers.dart';
import '../study/study_screen.dart';

class CardListScreen extends ConsumerWidget {
  final Deck deck;
  const CardListScreen({super.key, required this.deck});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final cardsAsync = ref.watch(cardsForDeckProvider(deck.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(deck.name),
        actions: [
          cardsAsync.maybeWhen(
            data: (cards) => cards.isNotEmpty
                ? FilledButton.tonal(
                    onPressed: () async {
                      final newLimit = Hive.box('settings').get('cardsPerDay', defaultValue: 20) as int;
                      try {
                        final dueCards = await ref
                            .read(flashcardRepositoryProvider)
                            .getDueCards(deck.id, dailyNewBudget: newLimit);
                        if (!context.mounted) return;
                        if (dueCards.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Không có thẻ cần học!')),
                          );
                          return;
                        }
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => StudyScreen.forDeck(deck: deck, cards: dueCards),
                        ));
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Không tải được thẻ.')),
                          );
                        }
                      }
                    },
                    child: const Text('Học'),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: cardsAsync.when(
        data: (cards) {
          if (cards.isEmpty) {
            return Center(
              child: Text(
                'Chưa có từ nào.\nNhấn + để thêm từ!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: c.textSub),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: cards.length,
            itemBuilder: (_, i) => _CardTile(card: cards[i]),
          );
        },
        loading: () => const MascotLoader(),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCardDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showCardDialog(BuildContext context, WidgetRef ref,
      [Flashcard? existing]) {
    final frontCtrl = TextEditingController(text: existing?.front);
    final backCtrl = TextEditingController(text: existing?.back);
    final exCtrl = TextEditingController(text: existing?.example);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Thêm từ mới' : 'Sửa từ'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: frontCtrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Từ / Mặt trước'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: backCtrl,
                decoration: const InputDecoration(labelText: 'Nghĩa / Mặt sau'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: exCtrl,
                decoration:
                    const InputDecoration(labelText: 'Ví dụ (tùy chọn)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy')),
          FilledButton(
            onPressed: () async {
              final front = frontCtrl.text.trim();
              final back = backCtrl.text.trim();
              if (front.isEmpty || back.isEmpty) return;
              Navigator.pop(ctx);
              try {
                if (existing != null) {
                  existing
                    ..front = front
                    ..back = back
                    ..example = exCtrl.text.trim();
                  await ref.read(flashcardRepositoryProvider).updateViaApi(existing);
                } else {
                  final card = Flashcard(
                    id: 'tmp',
                    deckId: deck.id,
                    front: front,
                    back: back,
                    example: exCtrl.text.trim(),
                    dueDate: DateTime.now(),
                  );
                  await ref.read(flashcardRepositoryProvider).createViaApi(card);
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lỗi lưu thẻ. Kiểm tra lại mạng.')),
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
}

class _CardTile extends ConsumerWidget {
  final Flashcard card;
  const _CardTile({required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final now = DateTime.now();
    final isDue = !card.dueDate.isAfter(now);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          card.front,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: c.textMain,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text(card.back,
                style: TextStyle(fontSize: 14, color: c.textSub)),
            if (card.example.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  card.example,
                  style: TextStyle(
                    fontSize: 12,
                    color: c.textSub,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
        trailing: SizedBox(
          width: 50,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isDue ? Icons.schedule : Icons.check_circle,
                color: isDue ? c.warning : c.success,
                size: 18,
              ),
              const SizedBox(height: 4),
              Text(
                'Lần ${card.repetition}',
                style: TextStyle(fontSize: 10, color: c.textSub),
              ),
            ],
          ),
        ),
        onLongPress: () => _showOptions(context, ref),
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
              title: const Text('Sửa'),
              onTap: () {
                Navigator.pop(ctx);
                final frontCtrl =
                    TextEditingController(text: card.front);
                final backCtrl =
                    TextEditingController(text: card.back);
                final exCtrl =
                    TextEditingController(text: card.example);
                showDialog(
                  context: context,
                  builder: (dlgCtx) => AlertDialog(
                    title: const Text('Sửa từ'),
                    content: SingleChildScrollView(
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                                controller: frontCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Từ / Mặt trước')),
                            TextField(
                                controller: backCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Nghĩa / Mặt sau')),
                            TextField(
                                controller: exCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Ví dụ')),
                          ]),
                    ),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dlgCtx),
                          child: const Text('Hủy')),
                      FilledButton(
                        onPressed: () async {
                          Navigator.pop(dlgCtx);
                          card
                            ..front = frontCtrl.text.trim()
                            ..back = backCtrl.text.trim()
                            ..example = exCtrl.text.trim();
                          try {
                            await ref.read(flashcardRepositoryProvider).updateViaApi(card);
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Lỗi cập nhật thẻ.')),
                              );
                            }
                          }
                        },
                        child: const Text('Lưu'),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Xóa',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(flashcardRepositoryProvider).deleteViaApi(card.id).then((_) {
                  ref.invalidate(cardsForDeckProvider(card.deckId));
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

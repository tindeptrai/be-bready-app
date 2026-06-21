import 'package:flutter/material.dart';
import '../../core/widgets/mascot_loader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/flashcard.dart';
import '../../domain/srs/level_srs.dart';
import '../../providers/providers.dart';

class NotebookScreen extends ConsumerStatefulWidget {
  const NotebookScreen({super.key});

  @override
  ConsumerState<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends ConsumerState<NotebookScreen> {
  final TtsService _tts = TtsService();
  String _query = '';
  int _levelFilter = 0;

  @override
  void initState() {
    super.initState();
    // Luôn re-fetch khi mở sổ tay để có data mới nhất từ server
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(notebookProvider);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final notebookAsync = ref.watch(notebookProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Sổ tay từ vựng')),
      body: notebookAsync.when(
        loading: () => const MascotLoader(),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (words) {
          var filtered = words.where((w) {
            final matchLevel =
                _levelFilter == 0 || w.level == _levelFilter;
            final q = _query.toLowerCase();
            final matchQuery = q.isEmpty ||
                w.front.toLowerCase().contains(q) ||
                w.back.toLowerCase().contains(q);
            return matchLevel && matchQuery;
          }).toList()
            ..sort((a, b) =>
                a.front.toLowerCase().compareTo(b.front.toLowerCase()));

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Tìm từ...',
                    prefixIcon: Icon(Icons.search, color: c.textSub),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _filterChip(context, 'Tất cả', 0),
                    for (int lv = 1; lv <= kMaxLevel; lv++)
                      _filterChip(context, 'Cấp $lv', lv),
                  ],
                ),
              ),
              Divider(height: 1, color: c.divider),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text('Không có từ phù hợp',
                            style: TextStyle(color: c.textSub)))
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: c.divider),
                        itemBuilder: (_, i) => _WordTile(
                          card: filtered[i],
                          onSpeak: () => _tts.speak(filtered[i].front),
                          onToggleSkip: () async {
                            final card = filtered[i];
                            card.skipped = !card.skipped;
                            try {
                              await ApiClient().dio.patch(
                                '${ApiEndpoints.userCards}/${card.id}',
                                data: {'skipped': card.skipped},
                              );
                              ref.invalidate(notebookProvider);
                            } catch (_) {
                              card.skipped = !card.skipped; // rollback
                            }
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(BuildContext context, String label, int level) {
    final c = AppColors.of(context);
    final selected = _levelFilter == level;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: c.primary,
        labelStyle: TextStyle(
            color: selected ? Colors.white : c.textSub,
            fontSize: 12),
        onSelected: (_) => setState(() => _levelFilter = level),
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  final Flashcard card;
  final VoidCallback onSpeak;
  final VoidCallback onToggleSkip;

  const _WordTile({
    required this.card,
    required this.onSpeak,
    required this.onToggleSkip,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: _LevelDots(level: card.level),
      title: Text(
        card.front,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          decoration: card.skipped ? TextDecoration.lineThrough : null,
          color: card.skipped ? c.textSub : c.textMain,
        ),
      ),
      subtitle: Text(
        card.back,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 13, color: c.textSub),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(Icons.volume_up, size: 20),
            color: c.primary,
            onPressed: onSpeak,
          ),
          IconButton(
            tooltip: card.skipped ? 'Bật ôn tập lại' : 'Bỏ ôn tập',
            icon: Icon(
              card.skipped
                  ? Icons.notifications_off
                  : Icons.notifications_active,
              size: 20,
              color: card.skipped ? c.textSub : c.success,
            ),
            onPressed: onToggleSkip,
          ),
        ],
      ),
    );
  }
}

class _LevelDots extends StatelessWidget {
  final int level;
  const _LevelDots({required this.level});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Tooltip(
      message: kLevelNames[level.clamp(0, kMaxLevel)],
      child: SizedBox(
        width: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                kMaxLevel,
                (i) => Icon(
                  Icons.circle,
                  size: 6,
                  color: i < level ? c.warning : c.divider,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text('Cấp $level',
                style: TextStyle(fontSize: 9, color: c.textSub)),
          ],
        ),
      ),
    );
  }
}

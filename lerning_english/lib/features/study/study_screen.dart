import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/services/tts_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/app_theme.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/deck.dart';
import '../../data/models/flashcard.dart';
import '../../data/models/review_event.dart';
import '../../core/widgets/celebration_view.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/ipa_text.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_endpoints.dart';
import '../../providers/providers.dart';
import '../review/notebook_screen.dart';
import '../dictionary/dictionary_screen.dart';

/// Nền màn học: xám nhạt ở light mode (thay nền vàng kem), giữ nền tối ở dark.
Color _studyBg(BuildContext context) {
  final c = AppColors.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? c.bg : const Color(0xFFF2F2F2);
}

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

class StudyScreen extends ConsumerStatefulWidget {
  final String title;
  final List<Flashcard> cards;

  const StudyScreen({super.key, required this.title, required this.cards});

  StudyScreen.forDeck({super.key, required Deck deck, required this.cards})
    : title = deck.name;

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

enum _Phase { flashcard, spellListen, letterFill }

class _StudyScreenState extends ConsumerState<StudyScreen> {
  late List<Flashcard> _queue;
  int _index = 0;
  bool _flipped = false;
  final TtsService _tts = TtsService();
  late int _total;
  final Set<String> _completed = {};
  // Đếm số lần mỗi từ được lặp lại trong phiên — tối đa 3 lần.
  final Map<String, int> _repeatCount = {};
  // Events giữ trong memory — chỉ flush lên server khi học XONG toàn bộ chủ đề
  final List<ReviewEvent> _pendingEvents = [];
  // CardIds mà user trả lời "chưa thuộc" (pre-check trong màn lưu sổ tay)
  final Set<String> _unknownCards = {};
  // Future của lần flush cuối để màn lưu sổ tay chờ hoàn thành
  Future<void>? _flushFuture;
  // Đã qua màn chọn từ → hiện CelebrationView
  bool _notebookSaved = false;

  _Phase _phase = _Phase.flashcard;
  Flashcard? _practiceCard;
  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _queue = List.from(widget.cards);
    _total = widget.cards.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_queue.isNotEmpty) _tts.speak(_current.front);
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Flashcard get _current => _queue[_index];

  void _flip() => setState(() => _flipped = !_flipped);

  // Flush tất cả events lên server khi học xong
  Future<void> _flushAll() async {
    if (_pendingEvents.isEmpty) return;
    final repo = ref.read(reviewApiRepositoryProvider);
    for (final e in _pendingEvents) {
      await repo.queueAndFlush(e);
    }
    _pendingEvents.clear();
  }

  void _advanceQueue() {
    final willFinish = _index + 1 >= _queue.length;
    setState(() {
      _phase = _Phase.flashcard;
      _practiceCard = null;
      _flipped = false;
      if (!willFinish) {
        _index++;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tts.speak(_current.front);
        });
      } else {
        _index = _queue.length; // done
      }
    });
    if (willFinish) _flushFuture = _flushAll(); // chỉ flush khi học hết
  }

  // Hiện dialog xác nhận thoát — nếu chọn "Thoát" không flush events
  void _showExitDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExitDialog(
        onStay: () => Navigator.pop(context),
        onExit: () {
          _pendingEvents.clear(); // bỏ hết, không lưu
          Navigator.pop(context); // đóng dialog
          Navigator.pop(context); // thoát study screen
        },
      ),
    );
  }

  void _showCorrectOverlay() {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CorrectOverlay(onDone: () => entry.remove()),
    );
    overlay.insert(entry);
    _tts.speak('Correct');
  }

  void _answer(bool known) {
    final card = _current;
    // repeatInSession = !known (server sẽ xác nhận, client dùng quy tắc này tạm thời)
    final repeatInSession = !known;

    // Giữ event trong memory — chỉ flush khi học xong toàn bộ chủ đề
    _pendingEvents.add(
      ReviewEvent(
        clientEventId: _uuid.v4(),
        cardId: card.id,
        known: known,
        practiceMode: false,
        answeredAt: DateTime.now(),
      ),
    );
    if (!known) _unknownCards.add(card.id);

    if (!known) {
      // Chưa thuộc → thêm lại queue nếu cần, rồi luôn bắt đầu bước luyện tập.
      if (repeatInSession) {
        final count = _repeatCount[card.id] ?? 0;
        if (count < 3) {
          _queue.add(card);
          _repeatCount[card.id] = count + 1;
        }
      }
      setState(() {
        _flipped = false;
        _practiceCard = card;
        _phase = _Phase.spellListen;
      });
    } else {
      setState(() {
        _completed.add(card.id);
        _flipped = false;
      });
      _advanceQueue();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDone = _index >= _queue.length;
    final progress = _total == 0 ? 1.0 : _completed.length / _total;
    final currentNum = (_completed.length + 1).clamp(1, _total);

    if (isDone && !_notebookSaved) {
      return _SessionWordReview(
        cards: widget.cards,
        unknownCardIds: _unknownCards,
        flushFuture: _flushFuture,
        onSaved: () => setState(() => _notebookSaved = true),
      );
    }
    if (isDone && _notebookSaved) {
      final userName =
          Hive.box('settings').get('userName', defaultValue: '') as String;
      final firstName = userName.trim().isEmpty
          ? ''
          : userName.trim().split(' ').last;
      return CelebrationView(
        icon: Icons.celebration,
        imageAsset: 'assets/mascot_success.png',
        title: firstName.isEmpty
            ? 'Hoàn thành phiên học!'
            : 'Giỏi lắm, $firstName! 🎉',
        stats: [
          CelebrationStat(label: 'từ đã thuộc', value: _completed.length),
          if (_unknownCards.isNotEmpty)
            CelebrationStat(
                label: 'cần ôn lại', value: _unknownCards.length),
        ],
        onBack: () => Navigator.pop(context),
      );
    }

    // Bước luyện tập sau khi lật thẻ chưa thuộc
    if (_phase == _Phase.spellListen && _practiceCard != null) {
      return _SpellListenView(
        card: _practiceCard!,
        tts: _tts,
        progress: progress,
        currentNum: currentNum,
        total: _total,
        onContinue: () => setState(() => _phase = _Phase.letterFill),
        onClose: _showExitDialog,
      );
    }
    if (_phase == _Phase.letterFill && _practiceCard != null) {
      return _LetterFillView(
        card: _practiceCard!,
        progress: progress,
        currentNum: currentNum,
        total: _total,
        onContinue: _advanceQueue,
        onClose: _showExitDialog,
        onCorrect: _showCorrectOverlay,
      );
    }

    return Scaffold(
      backgroundColor: _studyBg(context),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.close, color: c.textSub, size: 22),
                    onPressed: _showExitDialog,
                  ),
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOut,
                      builder: (_, v, __) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: v,
                          minHeight: 6,
                          backgroundColor: c.surfaceAlt,
                          valueColor: AlwaysStoppedAnimation(c.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$currentNum/$_total',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSub,
                    ),
                  ),
                ],
              ),
            ),
            // ── Notebook link ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotebookScreen()),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('📓', style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Text(
                      'Sổ tay ôn tập',
                      style: TextStyle(
                        fontSize: 13,
                        color: c.textSub,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ── Card area ─────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 20),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // Thẻ — chừa khoảng trên để nút audio đè lên mép
                    Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: _FlipCard(
                        key: ValueKey(_index),
                        card: _current,
                        flipped: _flipped,
                        onTap: _flipped ? null : _flip,
                      ),
                    ),
                    // Nút audio nổi phía trên, đè lên mép trên của thẻ
                    Positioned(
                      top: 0,
                      child: _AudioOptions(
                        onSpeak: () => _tts.speak(_current.front),
                        onSpeakSlow: () => _tts.speakSlow(_current.front),
                        onLookup: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DictionaryScreen(initialWord: _current.front),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ── Bottom area ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
              child: _flipped
                  ? _DrillButton(onDrill: () => _answer(false))
                  : _KnowButton(onKnow: () => _answer(true)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3D Flip card — entrance fadeIn+slideX, lật rotateY perspective
// ─────────────────────────────────────────────────────────────────────────────
class _FlipCard extends StatefulWidget {
  final Flashcard card;
  final bool flipped;
  final VoidCallback? onTap;

  const _FlipCard({
    super.key,
    required this.card,
    required this.flipped,
    this.onTap,
  });

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _angle;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: widget.flipped ? 1 : 0,
    );
    _angle = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(_FlipCard old) {
    super.didUpdateWidget(old);
    if (widget.flipped != old.flipped) {
      widget.flipped ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _angle,
            builder: (_, __) {
              final v = _angle.value;
              final fullAngle = v * 3.14159; // 0 → π
              final isFront = fullAngle < 3.14159 / 2;
              // Mặt sau counter-rotate bằng (angle - π) để chữ không bị gương.
              final displayAngle = isFront ? fullAngle : fullAngle - 3.14159;
              return Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(displayAngle),
                alignment: Alignment.center,
                child: isFront
                    ? _FrontFace(card: widget.card)
                    : _BackFace(card: widget.card),
              );
            },
          ),
        )
        .animate(key: widget.key)
        .fadeIn(duration: 250.ms)
        .slideX(begin: 0.05, end: 0, duration: 250.ms, curve: Curves.easeOut);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Front face
// ─────────────────────────────────────────────────────────────────────────────
class _FrontFace extends StatefulWidget {
  final Flashcard card;

  const _FrontFace({required this.card});

  @override
  State<_FrontFace> createState() => _FrontFaceState();
}

class _FrontFaceState extends State<_FrontFace> {
  bool _imageFailed = false;

  /// Câu ví dụ với từ khóa được in đậm + gạch chân (như mẫu MochiVocab).
  /// Không có ví dụ → hiển thị riêng từ khóa.
  Widget _sentence(AppColors c) {
    final word = widget.card.front.trim();
    final example = widget.card.example.trim();
    const baseStyle = TextStyle(fontSize: 22, height: 1.4);
    final main = baseStyle.copyWith(color: c.textMain);
    final bold = baseStyle.copyWith(
      color: c.textMain,
      fontWeight: FontWeight.w800,
      decoration: TextDecoration.underline,
      decorationThickness: 1,
    );

    if (example.isEmpty) {
      return Text(word, textAlign: TextAlign.center, style: bold);
    }

    // Tách câu quanh các lần xuất hiện của từ khóa (không phân biệt hoa thường).
    final spans = <TextSpan>[];
    final lower = example.toLowerCase();
    final target = word.toLowerCase();
    int i = 0;
    while (target.isNotEmpty && i < example.length) {
      final hit = lower.indexOf(target, i);
      if (hit < 0) {
        spans.add(TextSpan(text: example.substring(i), style: main));
        break;
      }
      if (hit > i) {
        spans.add(TextSpan(text: example.substring(i, hit), style: main));
      }
      spans.add(
        TextSpan(
          text: example.substring(hit, hit + target.length),
          style: bold,
        ),
      );
      i = hit + target.length;
    }
    if (spans.isEmpty) spans.add(TextSpan(text: example, style: main));
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(children: spans),
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasImage =
        card.imageUrl != null && card.imageUrl!.isNotEmpty && !_imageFailed;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: MediaQuery.of(context).size.height/2,
      ),
      decoration: cartoonBox(c, isDark: isDark, radius: 24),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        // chừa lề trên để không đụng nút audio đang đè lên mép thẻ
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ảnh minh họa — bo góc, lề đều; lỗi load thì ẩn hẳn
            if (hasImage) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 1.05,
                  child: Image.network(
                    card.imageUrl!,
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : Container(
                            color: c.surfaceAlt,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                    errorBuilder: (_, __, ___) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && !_imageFailed) {
                          setState(() => _imageFailed = true);
                        }
                      });
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            // Câu ví dụ với từ khóa nổi bật
            _sentence(c),
            const SizedBox(height: 6),
            // Phiên âm IPA (tải có cache)
            IpaText(
              card.front,
              style: TextStyle(fontSize: 15, color: c.textSub),
            ),
            const SizedBox(height: 10),
            // Gợi ý chạm để lật
            Align(
              alignment: Alignment.centerRight,
              child: Text('👆', style: TextStyle(fontSize: 22)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AudioOptions extends StatelessWidget {
  final VoidCallback onSpeak;
  final VoidCallback onSpeakSlow;
  final VoidCallback onLookup;

  const _AudioOptions({
    required this.onSpeak,
    required this.onSpeakSlow,
    required this.onLookup,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        _AudioOptionButton(
          tooltip: 'Nghe bình thường',
          onTap: onSpeak,
          child: Icon(Icons.volume_up_rounded, size: 22, color: c.primary),
        ),
        const SizedBox(width: 12),
        _AudioOptionButton(
          tooltip: 'Nghe chậm',
          onTap: onSpeakSlow,
          child: Text('🐌', style: const TextStyle(fontSize: 20)),
        ),
        const SizedBox(width: 12),
        _AudioOptionButton(
          tooltip: 'Tra từ điển',
          onTap: onLookup,
          child: Icon(Icons.menu_book_rounded, size: 21, color: c.primary),
        ),
      ],
    );
  }
}

class _AudioOptionButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  const _AudioOptionButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 6, // tăng/giảm độ bóng
        shadowColor: Colors.black.withOpacity(0.5),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: SoundService.instance.tap(onTap),
          child: SizedBox(width: 46, height: 46, child: Center(child: child)),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Back face
// ─────────────────────────────────────────────────────────────────────────────
class _BackFace extends StatelessWidget {
  final Flashcard card;
  const _BackFace({required this.card});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: cartoonBox(
        c,
        color: c.primarySoft,
        isDark: isDark,
        radius: 24,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            card.front,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: c.textSub,
            ),
            textAlign: TextAlign.center,
          ),
          // Phiên âm IPA (tải có cache)
          IpaText(
            card.front,
            style: TextStyle(fontSize: 15, color: c.textSub),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: c.divider, width: 60),
          const SizedBox(height: 20),
          Text(
            card.back,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: c.primary,
              height: 1.3,
            ),
            textAlign: TextAlign.center,
          ),
          if (card.example.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '"${card.example}"',
              style: TextStyle(
                fontSize: 14,
                color: c.textSub,
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// "Biết rồi" button — mặt trước, known=true
// ─────────────────────────────────────────────────────────────────────────────
class _KnowButton extends StatelessWidget {
  final VoidCallback onKnow;
  const _KnowButton({required this.onKnow});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressable(
          onTap: onKnow,
          child: Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              color: c.success,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: c.success.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 8),
                const Text(
                  'Mình biết từ này rồi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Nhấn thẻ để xem nghĩa',
          style: TextStyle(fontSize: 12, color: c.textSub),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Nút khi đã lật thẻ — lật = chưa thuộc → luyện thêm
// ─────────────────────────────────────────────────────────────────────────────
class _DrillButton extends StatelessWidget {
  final VoidCallback onDrill;
  const _DrillButton({required this.onDrill});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onDrill,
      child: Container(
        width: double.infinity,
        height: 56,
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
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Tiếp tục',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 6),
            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Phase 1: Nghe & Gõ
// ─────────────────────────────────────────────────────────────────────────────
class _SpellListenView extends StatefulWidget {
  final Flashcard card;
  final TtsService tts;
  final double progress;
  final int currentNum;
  final int total;
  final VoidCallback onContinue;
  final VoidCallback onClose;

  const _SpellListenView({
    required this.card,
    required this.tts,
    required this.progress,
    required this.currentNum,
    required this.total,
    required this.onContinue,
    required this.onClose,
  });

  @override
  State<_SpellListenView> createState() => _SpellListenViewState();
}

class _SpellListenViewState extends State<_SpellListenView> {
  final _ctrl = TextEditingController();
  bool? _isCorrect;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.tts.speak(widget.card.front);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _check() {
    final input = _ctrl.text.trim().toLowerCase();
    final answer = widget.card.front.trim().toLowerCase();
    setState(() => _isCorrect = input == answer);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: _studyBg(context),
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              progress: widget.progress,
              currentNum: widget.currentNum,
              total: widget.total,
              onClose: widget.onClose,
              label: 'Nghe & Viết lại',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Nghĩa: ${widget.card.back}',
                            style: TextStyle(fontSize: 15, color: c.textSub),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () => widget.tts.speak(widget.card.front),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: c.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.volume_up_rounded,
                                color: c.primary,
                                size: 32,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _ctrl,
                      autofocus: true,
                      enabled: _isCorrect == null,
                      textCapitalization: TextCapitalization.none,
                      style: TextStyle(fontSize: 18, color: c.textMain),
                      decoration: InputDecoration(
                        hintText: 'Gõ từ tiếng Anh vừa nghe...',
                        hintStyle: TextStyle(color: c.textSub),
                        filled: true,
                        fillColor: c.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: c.primary, width: 2),
                        ),
                      ),
                      onSubmitted: (_) => _isCorrect == null ? _check() : null,
                    ),
                    if (_isCorrect != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isCorrect!
                              ? c.success.withValues(alpha: 0.12)
                              : c.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isCorrect! ? Icons.check_circle : Icons.cancel,
                              color: _isCorrect! ? c.success : c.danger,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _isCorrect!
                                    ? 'Chính xác!'
                                    : 'Đáp án đúng: ${widget.card.front}',
                                style: TextStyle(
                                  color: _isCorrect! ? c.success : c.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (_isCorrect == null)
                      _GradientButton(label: 'Kiểm tra', onTap: _check)
                    else
                      _GradientButton(
                        label: 'Tiếp tục →',
                        onTap: widget.onContinue,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Phase 2: Điền chữ cái
// ─────────────────────────────────────────────────────────────────────────────
class _LetterFillView extends StatefulWidget {
  final Flashcard card;
  final double progress;
  final int currentNum;
  final int total;
  final VoidCallback onContinue;
  final VoidCallback onClose;
  final VoidCallback? onCorrect;

  const _LetterFillView({
    required this.card,
    required this.progress,
    required this.currentNum,
    required this.total,
    required this.onContinue,
    required this.onClose,
    this.onCorrect,
  });

  @override
  State<_LetterFillView> createState() => _LetterFillViewState();
}

class _LetterFillViewState extends State<_LetterFillView> {
  late List<TextEditingController> _controllers;
  late List<FocusNode> _focusNodes;
  late List<bool?> _correct; // null=not checked, true=correct, false=wrong
  bool _checked = false;

  // Tách từ thành list segments: 'go to bed' → ['go', 'to', 'bed']
  late final List<String> _segments;
  // Map index trong _controllers → index segment
  late final List<(int seg, int pos)> _slotMap;

  @override
  void initState() {
    super.initState();
    _segments = widget.card.front.trim().split(' ');
    // Xây dựng slotMap: mỗi ký tự trong mỗi segment
    _slotMap = [];
    for (int s = 0; s < _segments.length; s++) {
      for (int p = 0; p < _segments[s].length; p++) {
        _slotMap.add((s, p));
      }
    }
    final n = _slotMap.length;
    _controllers = List.generate(n, (_) => TextEditingController());
    _focusNodes = List.generate(n, (_) => FocusNode());
    _correct = List.filled(n, null);

    // Gán listener tự động nhảy focus
    for (int i = 0; i < n; i++) {
      final idx = i;
      _controllers[i].addListener(() {
        if (_controllers[idx].text.length == 1 && idx + 1 < n) {
          _focusNodes[idx + 1].requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _check() {
    final newCorrect = List<bool?>.filled(_slotMap.length, null);
    bool allOk = true;
    for (int i = 0; i < _slotMap.length; i++) {
      final (seg, pos) = _slotMap[i];
      final expected = _segments[seg][pos].toLowerCase();
      final actual = _controllers[i].text.trim().toLowerCase();
      final ok = actual == expected;
      newCorrect[i] = ok;
      if (!ok) allOk = false;
    }
    setState(() {
      _correct = newCorrect;
      _checked = true;
      if (!allOk) {
        // Tự điền đáp án đúng vào ô sai
        for (int i = 0; i < _slotMap.length; i++) {
          if (_correct[i] == false) {
            final (seg, pos) = _slotMap[i];
            _controllers[i].text = _segments[seg][pos];
          }
        }
      }
    });
    if (allOk) widget.onCorrect?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final allOk = _checked && _correct.every((v) => v == true);

    return Scaffold(
      backgroundColor: _studyBg(context),
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              progress: widget.progress,
              currentNum: widget.currentNum,
              total: widget.total,
              onClose: widget.onClose,
              label: 'Điền từ',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Nghĩa tiếng Việt
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.card.back,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: c.textMain,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Các ô chữ cái theo từng segment
                    ..._buildLetterRows(c),
                    const Spacer(),
                    if (_checked && !allOk) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.danger.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.cancel, color: c.danger, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Đáp án: ${widget.card.front}',
                                  style: TextStyle(
                                    color: c.danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (!_checked)
                      _GradientButton(label: 'Kiểm tra', onTap: _check)
                    else
                      _GradientButton(
                        label: allOk ? 'Xuất sắc! Tiếp tục →' : 'Tiếp tục →',
                        onTap: widget.onContinue,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildLetterRows(AppColors c) {
    final rows = <Widget>[];
    int slotIdx = 0;
    for (int s = 0; s < _segments.length; s++) {
      final segLen = _segments[s].length;
      final segSlots = <Widget>[];
      for (int p = 0; p < segLen; p++) {
        final i = slotIdx++;
        final isOk = _correct[i];
        segSlots.add(
          _LetterBox(
            controller: _controllers[i],
            focusNode: _focusNodes[i],
            isCorrect: isOk,
            enabled: !_checked,
            onBackspace: () {
              if (_controllers[i].text.isEmpty && i > 0) {
                _focusNodes[i - 1].requestFocus();
              }
            },
          ),
        );
      }
      rows.add(
        Wrap(alignment: WrapAlignment.center, spacing: 6, children: segSlots),
      );
      if (s < _segments.length - 1) {
        rows.add(const SizedBox(height: 10));
      }
    }
    return rows;
  }
}

class _LetterBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool? isCorrect;
  final bool enabled;
  final VoidCallback onBackspace;

  const _LetterBox({
    required this.controller,
    required this.focusNode,
    required this.isCorrect,
    required this.enabled,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Color borderColor = c.divider;
    Color bgColor = c.surface;
    if (isCorrect == true) {
      borderColor = c.success;
      bgColor = c.success.withValues(alpha: 0.12);
    } else if (isCorrect == false) {
      borderColor = c.danger;
      bgColor = c.danger.withValues(alpha: 0.12);
    }

    return SizedBox(
      width: 40,
      height: 50,
      child: KeyboardListener(
        focusNode: FocusNode(canRequestFocus: false),
        onKeyEvent: (event) {
          if (event is KeyDownEvent &&
              event.logicalKey.keyLabel == 'Backspace') {
            onBackspace();
          }
        },
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          maxLength: 1,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.none,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: c.textMain,
          ),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: bgColor,
            contentPadding: EdgeInsets.zero,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: borderColor, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: c.primary, width: 2),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: borderColor, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared: Top bar & Gradient button
// ─────────────────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final double progress;
  final int currentNum;
  final int total;
  final VoidCallback onClose;
  final String label;

  const _TopBar({
    required this.progress,
    required this.currentNum,
    required this.total,
    required this.onClose,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.close, color: c.textSub, size: 22),
                onPressed: onClose,
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: c.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation(c.primary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$currentNum/$total',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSub,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 0, 0),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: c.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _GradientButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: SoundService.instance.tap(onTap),
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: kPrimaryGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Correct answer overlay — mascot celebrate + green flash
// ─────────────────────────────────────────────────────────────────────────────
class _CorrectOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const _CorrectOverlay({required this.onDone});

  @override
  State<_CorrectOverlay> createState() => _CorrectOverlayState();
}

class _CorrectOverlayState extends State<_CorrectOverlay> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 900), widget.onDone);
  }

  @override
  Widget build(BuildContext context) {
    final companionKey =
        Hive.box('settings').get('companion', defaultValue: 'happy') as String;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 80),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(_companionAsset(companionKey), width: 96, height: 96)
                  .animate()
                  .scale(
                    begin: const Offset(0.3, 0.3),
                    end: const Offset(1.0, 1.0),
                    duration: 350.ms,
                    curve: Curves.elasticOut,
                  )
                  .fadeIn(duration: 200.ms),
              const SizedBox(height: 8),
              Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2ECC71),
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2ECC71).withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text(
                      '✓ Chính xác!',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 100.ms, duration: 250.ms)
                  .slideY(begin: 0.3, end: 0),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Màn chọn từ lưu sổ tay sau khi học xong
// ─────────────────────────────────────────────────────────────────────────────
class _SessionWordReview extends ConsumerStatefulWidget {
  final List<Flashcard> cards;
  final Set<String> unknownCardIds;
  final Future<void>? flushFuture;
  final VoidCallback onSaved;
  const _SessionWordReview({
    required this.cards,
    required this.unknownCardIds,
    required this.flushFuture,
    required this.onSaved,
  });

  @override
  ConsumerState<_SessionWordReview> createState() => _SessionWordReviewState();
}

class _SessionWordReviewState extends ConsumerState<_SessionWordReview> {
  late final Set<String> _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Pre-check những từ chưa thuộc
    _selected = Set.from(widget.unknownCardIds);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      // Chờ flush review events hoàn thành trước
      if (widget.flushFuture != null) await widget.flushFuture;

      // Batch update: selected → skipped=false, unselected → skipped=true
      final entries = widget.cards
          .map((c) => {'cardId': c.id, 'skipped': !_selected.contains(c.id)})
          .toList();

      await ApiClient().dio.patch(
        ApiEndpoints.userCards,
        data: {'entries': entries},
      );

      if (mounted) widget.onSaved();
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final allChecked = _selected.length == widget.cards.length;
    return Scaffold(
      backgroundColor: _studyBg(context),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lưu vào sổ tay',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: c.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Chọn những từ bạn muốn ôn tập sau',
                          style: TextStyle(fontSize: 13, color: c.textSub),
                        ),
                      ],
                    ),
                  ),
                  // Chọn / bỏ chọn tất cả
                  TextButton(
                    onPressed: () => setState(() {
                      if (allChecked)
                        _selected.clear();
                      else
                        _selected.addAll(widget.cards.map((c) => c.id));
                    }),
                    child: Text(
                      allChecked ? 'Bỏ chọn tất cả' : 'Chọn tất cả',
                      style: TextStyle(
                        fontSize: 13,
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Danh sách từ
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: widget.cards.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: c.divider),
                itemBuilder: (_, i) {
                  final card = widget.cards[i];
                  final checked = _selected.contains(card.id);
                  return InkWell(
                    onTap: () => setState(() {
                      if (checked)
                        _selected.remove(card.id);
                      else
                        _selected.add(card.id);
                    }),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          // Checkbox custom
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: checked ? c.primary : Colors.transparent,
                              border: Border.all(
                                color: checked
                                    ? c.primary
                                    : c.textSub.withValues(alpha: 0.4),
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: checked
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  card.front,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: c.textMain,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  card.back,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.textSub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!checked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: c.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Đã thuộc',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: c.success,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.divider)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Lưu ${_selected.isEmpty ? '' : '${_selected.length} từ '}vào sổ tay',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _saving ? null : widget.onSaved,
                    child: Text(
                      'Bỏ qua',
                      style: TextStyle(fontSize: 14, color: c.textSub),
                    ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Dialog xác nhận thoát — mascot khóc, nếu thoát không lưu kết quả
// ─────────────────────────────────────────────────────────────────────────────
class _ExitDialog extends StatelessWidget {
  final VoidCallback onStay;
  final VoidCallback onExit;
  const _ExitDialog({required this.onStay, required this.onExit});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: c.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          // Mascot khóc
          Image.asset('assets/mascot_sad.png', width: 140, height: 94),
          const SizedBox(height: 16),
          Text(
            'Làm nốt bài đi.',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: c.textMain,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Thoát bây giờ là toàn bộ kết quả học\nkhông được lưu lại đó.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.textSub, height: 1.5),
          ),
          const SizedBox(height: 24),
          // Ở lại
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: onStay,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Ở lại học tiếp',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Thoát
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: onExit,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textSub,
                side: BorderSide(color: c.divider),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Thoát',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

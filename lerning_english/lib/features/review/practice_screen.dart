import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/celebration_view.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/flashcard.dart';
import '../../data/models/review_event.dart';
import '../../providers/providers.dart';

enum _ExType { fillBlank, multiChoice, trueFalse }

class PracticeScreen extends ConsumerStatefulWidget {
  final List<Flashcard> cards;
  final List<Flashcard> allCards; // để tạo wrong options cho trắc nghiệm

  const PracticeScreen({
    super.key,
    required this.cards,
    required this.allCards,
  });

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  late final List<Flashcard> _cards;
  late final List<_ExType> _types;
  int _index = 0;
  int _score = 0;
  bool _answered = false;

  final _rand = Random();
  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.cards)..shuffle(_rand);
    // Xen kẽ 3 dạng round-robin
    _types = List.generate(
      _cards.length,
      (i) => _ExType.values[i % _ExType.values.length],
    );
  }

  void _onAnswer(bool correct) {
    final card = _cards[_index];
    // Gửi lên server (practiceMode=true: sai hạ 1 cấp), không chờ response.
    ref.read(reviewApiRepositoryProvider).queueAndFlush(ReviewEvent(
      clientEventId: _uuid.v4(),
      cardId: card.id,
      known: correct,
      practiceMode: true,
      answeredAt: DateTime.now(),
    ));
    setState(() {
      _answered = true;
      if (correct) _score++;
    });
  }

  void _next() {
    if (_index + 1 >= _cards.length) {
      setState(() => _index = _cards.length); // done
    } else {
      setState(() {
        _index++;
        _answered = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDone = _index >= _cards.length;
    final progress = _cards.isEmpty ? 1.0 : _index / _cards.length;

    if (isDone) {
      final pct = _cards.isEmpty ? 0 : ((_score / _cards.length) * 100).round();
      return CelebrationView(
        icon: Icons.psychology_rounded,
        title: 'Ôn luyện xong!',
        stats: [
          CelebrationStat(label: 'câu đúng', value: _score),
          CelebrationStat(
            label: '% chính xác',
            value: pct,
            formatter: (v) => '$v%',
          ),
        ],
        onBack: () => Navigator.pop(context),
      );
    }

    final card = _cards[_index];
    final type = _types[_index];

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.close, color: c.textSub, size: 22),
                    onPressed: () => Navigator.pop(context),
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
                    '${_index + 1}/${_cards.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSub,
                    ),
                  ),
                ],
              ),
            ),
            // Badge loại bài
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _typeLabel(type),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: c.primary,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: _buildExercise(card, type, c),
              )
                  .animate(key: ValueKey(_index))
                  .fadeIn(duration: 250.ms)
                  .slideY(begin: 0.05, end: 0, duration: 250.ms),
            ),
          ],
        ),
      ),
    );
  }

  String _typeLabel(_ExType t) {
    switch (t) {
      case _ExType.fillBlank:
        return 'Điền từ';
      case _ExType.multiChoice:
        return 'Trắc nghiệm';
      case _ExType.trueFalse:
        return 'Đúng - Sai';
    }
  }

  Widget _buildExercise(Flashcard card, _ExType type, AppColors c) {
    switch (type) {
      case _ExType.fillBlank:
        return _FillBlankExercise(
          card: card,
          answered: _answered,
          onAnswer: _onAnswer,
          onNext: _next,
        );
      case _ExType.multiChoice:
        return _MultiChoiceExercise(
          card: card,
          allCards: widget.allCards,
          answered: _answered,
          onAnswer: _onAnswer,
          onNext: _next,
        );
      case _ExType.trueFalse:
        return _TrueFalseExercise(
          card: card,
          allCards: widget.allCards,
          answered: _answered,
          onAnswer: _onAnswer,
          onNext: _next,
        );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Điền từ
// ─────────────────────────────────────────────────────────────────────────────
class _FillBlankExercise extends StatefulWidget {
  final Flashcard card;
  final bool answered;
  final void Function(bool) onAnswer;
  final VoidCallback onNext;

  const _FillBlankExercise({
    required this.card,
    required this.answered,
    required this.onAnswer,
    required this.onNext,
  });

  @override
  State<_FillBlankExercise> createState() => _FillBlankExerciseState();
}

class _FillBlankExerciseState extends State<_FillBlankExercise> {
  final _ctrl = TextEditingController();
  bool? _isCorrect;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _check() {
    final ok = _ctrl.text.trim().toLowerCase() ==
        widget.card.front.trim().toLowerCase();
    setState(() => _isCorrect = ok);
    widget.onAnswer(ok);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text('Nghĩa của từ:',
                  style: TextStyle(fontSize: 12, color: c.textSub)),
              const SizedBox(height: 8),
              Text(
                widget.card.back,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: c.textMain,
                ),
                textAlign: TextAlign.center,
              ),
              if (widget.card.example.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '"${widget.card.example}"',
                  style: TextStyle(
                    fontSize: 13,
                    color: c.textSub,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _ctrl,
          autofocus: true,
          enabled: !widget.answered,
          textCapitalization: TextCapitalization.none,
          style: TextStyle(fontSize: 18, color: c.textMain),
          decoration: InputDecoration(
            hintText: 'Nhập từ tiếng Anh...',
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
          _FeedbackBanner(
              isCorrect: _isCorrect!, answer: widget.card.front),
        ],
        const Spacer(),
        if (!widget.answered)
          _PrimaryButton(label: 'Kiểm tra', onTap: _check)
        else
          _PrimaryButton(label: 'Tiếp theo →', onTap: widget.onNext),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Trắc nghiệm
// ─────────────────────────────────────────────────────────────────────────────
class _MultiChoiceExercise extends StatefulWidget {
  final Flashcard card;
  final List<Flashcard> allCards;
  final bool answered;
  final void Function(bool) onAnswer;
  final VoidCallback onNext;

  const _MultiChoiceExercise({
    required this.card,
    required this.allCards,
    required this.answered,
    required this.onAnswer,
    required this.onNext,
  });

  @override
  State<_MultiChoiceExercise> createState() => _MultiChoiceExerciseState();
}

class _MultiChoiceExerciseState extends State<_MultiChoiceExercise> {
  late List<String> _options;
  int? _selectedIndex;
  final _rand = Random();

  @override
  void initState() {
    super.initState();
    _buildOptions();
  }

  void _buildOptions() {
    final correct = widget.card.front;
    // Lấy 3 wrong options từ allCards (front của từ khác)
    final pool = widget.allCards
        .where((c) => c.front != correct)
        .map((c) => c.front)
        .toList()
      ..shuffle(_rand);
    final wrongs = pool.take(3).toList();
    _options = [correct, ...wrongs]..shuffle(_rand);
  }

  void _select(int i) {
    if (widget.answered) return;
    setState(() => _selectedIndex = i);
    widget.onAnswer(_options[i] == widget.card.front);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text('Chọn từ tiếng Anh đúng:',
                  style: TextStyle(fontSize: 12, color: c.textSub)),
              const SizedBox(height: 8),
              Text(
                widget.card.back,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: c.textMain,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ...List.generate(_options.length, (i) {
          final isSelected = _selectedIndex == i;
          final isCorrectOption = _options[i] == widget.card.front;
          Color bg = c.surface;
          Color border = c.divider;
          Color textColor = c.textMain;
          if (widget.answered && isCorrectOption) {
            bg = c.success.withValues(alpha: 0.15);
            border = c.success;
            textColor = c.success;
          } else if (widget.answered && isSelected && !isCorrectOption) {
            bg = c.danger.withValues(alpha: 0.15);
            border = c.danger;
            textColor = c.danger;
          } else if (isSelected) {
            border = c.primary;
          }
          Widget optionWidget = GestureDetector(
            onTap: () => _select(i),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border, width: 1.5),
              ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: border.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          String.fromCharCode(65 + i), // A B C D
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: border,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _options[i],
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                    ),
                    if (widget.answered && isCorrectOption)
                      Icon(Icons.check_circle,
                          color: c.success, size: 18),
                    if (widget.answered && isSelected && !isCorrectOption)
                      Icon(Icons.cancel, color: c.danger, size: 18),
                  ],
                ),
              ),
            );
          if (widget.answered && isCorrectOption) {
            optionWidget = optionWidget
                .animate()
                .scale(begin: const Offset(1, 1), end: const Offset(1.03, 1.03), duration: 150.ms)
                .then()
                .scale(begin: const Offset(1.03, 1.03), end: const Offset(1, 1), duration: 150.ms);
          } else if (widget.answered && isSelected && !isCorrectOption) {
            optionWidget = optionWidget
                .animate()
                .shakeX(amount: 6, duration: 400.ms);
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: optionWidget,
          );
        }),
        const Spacer(),
        if (widget.answered)
          _PrimaryButton(label: 'Tiếp theo →', onTap: widget.onNext),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Đúng - Sai
// ─────────────────────────────────────────────────────────────────────────────
class _TrueFalseExercise extends StatefulWidget {
  final Flashcard card;
  final List<Flashcard> allCards;
  final bool answered;
  final void Function(bool) onAnswer;
  final VoidCallback onNext;

  const _TrueFalseExercise({
    required this.card,
    required this.allCards,
    required this.answered,
    required this.onAnswer,
    required this.onNext,
  });

  @override
  State<_TrueFalseExercise> createState() => _TrueFalseExerciseState();
}

class _TrueFalseExerciseState extends State<_TrueFalseExercise> {
  late final bool _isPairCorrect; // cặp hiển thị có đúng không
  late final String _shownBack;   // nghĩa hiển thị (có thể là nghĩa sai)
  bool? _userAnswer; // true = đúng, false = sai

  @override
  void initState() {
    super.initState();
    _isPairCorrect = Random().nextBool();
    if (_isPairCorrect) {
      _shownBack = widget.card.back;
    } else {
      final others = widget.allCards
          .where((c) => c.back != widget.card.back)
          .toList()
        ..shuffle();
      _shownBack = others.isNotEmpty ? others.first.back : widget.card.back;
    }
  }

  void _answer(bool userSaysTrue) {
    if (widget.answered) return;
    final correct = userSaysTrue == _isPairCorrect;
    setState(() => _userAnswer = userSaysTrue);
    widget.onAnswer(correct);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text('Cặp từ này có đúng không?',
                  style: TextStyle(fontSize: 13, color: c.textSub)),
              const SizedBox(height: 16),
              Text(
                widget.card.front,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: c.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Icon(Icons.compare_arrows_rounded,
                  color: c.textSub, size: 24),
              const SizedBox(height: 8),
              Text(
                _shownBack,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: c.textMain,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        if (widget.answered) ...[
          const SizedBox(height: 16),
          _FeedbackBanner(
            isCorrect: _userAnswer == _isPairCorrect,
            answer: _isPairCorrect
                ? 'Đúng! Nghĩa của "${widget.card.front}" là "${widget.card.back}"'
                : 'Sai! Nghĩa đúng là "${widget.card.back}"',
          ),
        ],
        const Spacer(),
        if (!widget.answered)
          Row(
            children: [
              Expanded(
                child: _TFButton(
                  label: '✓ Đúng',
                  color: c.success,
                  onTap: () => _answer(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TFButton(
                  label: '✗ Sai',
                  color: c.danger,
                  onTap: () => _answer(false),
                ),
              ),
            ],
          )
        else
          _PrimaryButton(label: 'Tiếp theo →', onTap: widget.onNext),
      ],
    );
  }
}

class _TFButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _TFButton(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared widgets
// ─────────────────────────────────────────────────────────────────────────────
class _FeedbackBanner extends StatelessWidget {
  final bool isCorrect;
  final String answer;

  const _FeedbackBanner({required this.isCorrect, required this.answer});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = isCorrect ? c.success : c.danger;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isCorrect ? Icons.check_circle : Icons.cancel,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isCorrect ? 'Chính xác!' : 'Chưa đúng. $answer',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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

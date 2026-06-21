import '../../../data/models/flashcard.dart';
import 'level_srs.dart';

/// Kết quả sau một lần ôn — trả về card đã mutate + cờ cần lặp phiên.
class ReviewOutcome {
  final Flashcard card;
  final bool repeatInSession;

  const ReviewOutcome({required this.card, required this.repeatInSession});
}

/// Engine học thuần (không phụ thuộc Flutter/Riverpod) — dễ unit-test.
///
/// Gọi [applyReview] → nhận [ReviewOutcome] → widget tự lo persistence + UI.
class ReviewService {
  /// Áp dụng kết quả ôn vào [card] (mutate trực tiếp) và trả về outcome.
  ///
  /// [practiceMode] = true: chế độ nhẹ (Ôn lại) — sai chỉ hạ 1 cấp, không 2.
  ReviewOutcome applyReview(
    Flashcard card,
    bool known, {
    DateTime? now,
    bool practiceMode = false,
  }) {
    final wasNew = card.level == 0;
    final result = reviewWord(
      level: card.level,
      known: known,
      easeFactor: card.easeFactor,
      now: now,
      prevInterval: card.interval,
      prevDueDate: card.dueDate,
    );

    final newLevel = (!known && practiceMode)
        ? (card.level - 1).clamp(1, kMaxLevel)
        : result.level;

    card
      ..level = newLevel
      ..easeFactor = result.newEaseFactor
      ..interval = result.dueDate.difference(now ?? DateTime.now()).inDays.clamp(0, 365)
      ..repetition = known ? card.repetition + 1 : (practiceMode ? card.repetition : 0)
      ..dueDate = result.dueDate
      ..forgotCount = known ? card.forgotCount : card.forgotCount + 1;

    // Đóng dấu firstSeenDate ngay lần đầu gặp từ — kể cả khi trả lời sai.
    if (wasNew) card.firstSeenDate ??= now ?? DateTime.now();

    return ReviewOutcome(
      card: card,
      repeatInSession: result.repeatInSession,
    );
  }
}

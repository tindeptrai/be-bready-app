/// Cơ chế ôn tập kiểu MochiVocab: 5 cấp độ ghi nhớ + "Golden Time".
///
/// Khác với SM-2 (người dùng tự chấm Hard/Good/Easy), MochiVocab chỉ hỏi
/// "Thuộc rồi" hay "Chưa thuộc". Mỗi từ có một cấp độ 0-5; cấp càng cao thì
/// khoảng cách giữa các lần ôn ("interval") càng xa — đúng thời điểm ngay
/// trước khi bạn quên (Golden Time).
library;

/// Khoảng cách ôn (số ngày) tương ứng với từng cấp độ.
/// Index 0 không dùng (từ chưa học). Cấp 1→1 ngày … cấp 5→30 ngày.
const List<int> kLevelIntervals = [0, 1, 3, 7, 14, 30];

/// Tên hiển thị từng cấp độ.
const List<String> kLevelNames = [
  'Chưa học',
  'Mới học',
  'Nhớ sơ',
  'Đang nhớ',
  'Nhớ tốt',
  'Thuộc lòng',
];

const int kMaxLevel = 5;

/// Từ đã "thuộc lòng" (cấp max) tiếp tục giãn interval thay vì kẹt 30 ngày.
const double kMatureGrowth = 2.2;
const int kMaxInterval = 365;

/// Thưởng quá hạn: nhớ được dù trễ → cộng một phần số ngày trễ.
const double kOverdueCredit = 0.5;

class LevelResult {
  /// Cấp độ mới sau khi ôn.
  final int level;

  /// Ngày đến hạn ôn lại tiếp theo.
  final DateTime dueDate;

  /// Có cần lặp lại ngay trong phiên học hiện tại không (khi "Chưa thuộc").
  final bool repeatInSession;

  /// easeFactor mới sau lần ôn này (dùng để lưu lại vào Flashcard).
  final double newEaseFactor;

  const LevelResult({
    required this.level,
    required this.dueDate,
    required this.repeatInSession,
    required this.newEaseFactor,
  });
}

/// Tính cấp độ & lịch ôn mới với adaptive interval.
///
/// - [known] = true: tăng 1 cấp, interval × (easeFactor/2.5) → từ dễ ôn thưa hơn.
/// - [known] = false: tụt về cấp 1, ôn lại ngay, easeFactor giảm → từ khó ôn dày hơn.
/// - [easeFactor] mặc định 2.5; clamp trong [1.3, 3.0].
/// Lưu ý: đây là bản mirror xác định. Server ([level-srs.strategy.ts]) là nguồn
/// chính tắc và còn thêm fuzz ±10% + trần số thẻ/phiên (không có ở client).
LevelResult reviewWord({
  required int level,
  required bool known,
  double easeFactor = 2.5,
  DateTime? now,
  int prevInterval = 0,
  DateTime? prevDueDate,
}) {
  final today = now ?? DateTime.now();
  final base = DateTime(today.year, today.month, today.day);

  if (known) {
    final newLevel = (level + 1).clamp(1, kMaxLevel);
    final newEF = (easeFactor + 0.1).clamp(1.3, 3.0);

    // Cấp 1-4: thang cố định. Đã ở cấp max: giãn tiếp từ interval cũ.
    int adapted;
    if (level >= kMaxLevel) {
      final grown = (prevInterval * kMatureGrowth * (newEF / 2.5)).round();
      adapted = grown < kLevelIntervals[kMaxLevel]
          ? kLevelIntervals[kMaxLevel]
          : grown.clamp(1, kMaxInterval);
    } else {
      final baseInterval = kLevelIntervals[newLevel];
      adapted =
          (baseInterval * easeFactor / 2.5).round().clamp(1, baseInterval * 3);
    }

    // Thưởng quá hạn: nhớ được dù trễ → cộng một phần số ngày trễ.
    if (prevDueDate != null) {
      final daysLate = base.difference(prevDueDate).inDays;
      if (daysLate > 0) {
        adapted = (adapted + (daysLate * kOverdueCredit).round())
            .clamp(1, kMaxInterval);
      }
    }

    return LevelResult(
      level: newLevel,
      dueDate: base.add(Duration(days: adapted)),
      repeatInSession: false,
      newEaseFactor: newEF,
    );
  } else {
    // Chưa thuộc: hạ 2 cấp (không về 1 cứng), đến hạn hôm nay + lặp lại trong phiên.
    final newEF = (easeFactor - 0.2).clamp(1.3, 3.0);
    final newLevel = (level - 2).clamp(1, kMaxLevel);
    return LevelResult(
      level: newLevel,
      dueDate: base,
      repeatInSession: true,
      newEaseFactor: newEF,
    );
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:lerning_english/domain/srs/level_srs.dart';

void main() {
  final now = DateTime(2026, 6, 20);

  test('Thuộc rồi tăng 1 cấp', () {
    final r = reviewWord(level: 2, known: true, now: now);
    expect(r.level, 3);
    expect(r.repeatInSession, false);
    expect(r.dueDate, DateTime(2026, 6, 20).add(Duration(days: kLevelIntervals[3])));
  });

  test('Thuộc rồi không vượt quá cấp tối đa', () {
    final r = reviewWord(level: 5, known: true, now: now);
    expect(r.level, kMaxLevel);
  });

  test('Từ mới (cấp 0) thuộc rồi lên cấp 1', () {
    final r = reviewWord(level: 0, known: true, now: now);
    expect(r.level, 1);
    expect(r.dueDate, DateTime(2026, 6, 21));
  });

  test('Chưa thuộc hạ 2 cấp và lặp trong phiên', () {
    final r = reviewWord(level: 4, known: false, now: now);
    expect(r.level, 2); // 4-2=2, không về cấp 1 cứng
    expect(r.repeatInSession, true);
    expect(r.dueDate, DateTime(2026, 6, 20));
  });

  test('Chưa thuộc không xuống dưới cấp 1', () {
    final r = reviewWord(level: 1, known: false, now: now);
    expect(r.level, 1); // clamp(1, kMaxLevel)
  });

  test('B1: EF thấp cho interval ngắn hơn EF cao ở cùng cấp', () {
    // Từ khó (EF 1.3) phải được lên lịch sớm hơn từ dễ (EF 3.0)
    final rHard = reviewWord(level: 2, known: true, easeFactor: 1.3, now: now);
    final rNormal = reviewWord(level: 2, known: true, easeFactor: 2.5, now: now);
    expect(rHard.dueDate.isBefore(rNormal.dueDate), isTrue,
        reason: 'Từ khó (EF 1.3) phải được ôn sớm hơn từ thường (EF 2.5)');
  });

  // Adaptive easeFactor tests
  test('EF tăng khi biết từ', () {
    final r = reviewWord(level: 2, known: true, easeFactor: 2.5, now: now);
    expect(r.newEaseFactor, closeTo(2.6, 0.001));
  });

  test('EF giảm khi không biết từ', () {
    final r = reviewWord(level: 2, known: false, easeFactor: 2.5, now: now);
    expect(r.newEaseFactor, closeTo(2.3, 0.001));
  });

  test('Adaptive interval dài hơn khi EF cao', () {
    final rLow = reviewWord(level: 3, known: true, easeFactor: 1.3, now: now);
    final rHigh = reviewWord(level: 3, known: true, easeFactor: 3.0, now: now);
    expect(rHigh.dueDate.isAfter(rLow.dueDate), isTrue);
  });

  test('EF được clamp trong [1.3, 3.0]', () {
    final rMin = reviewWord(level: 1, known: false, easeFactor: 1.3, now: now);
    expect(rMin.newEaseFactor, 1.3); // không xuống dưới 1.3

    final rMax = reviewWord(level: 1, known: true, easeFactor: 3.0, now: now);
    expect(rMax.newEaseFactor, 3.0); // không vượt quá 3.0
  });
}

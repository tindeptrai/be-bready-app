import 'package:flutter_test/flutter_test.dart';
import 'package:lerning_english/domain/srs/sm2.dart';

void main() {
  final fixedNow = DateTime(2024, 1, 1);

  test('quality < 3 resets repetition and interval', () {
    final result = sm2Schedule(
      quality: 2,
      repetition: 3,
      easeFactor: 2.5,
      interval: 10,
      now: fixedNow,
    );
    expect(result.repetition, 0);
    expect(result.interval, 1);
    expect(result.dueDate, DateTime(2024, 1, 2));
  });

  test('first repetition (quality >= 3) gives interval 1', () {
    final result = sm2Schedule(
      quality: 4,
      repetition: 0,
      easeFactor: 2.5,
      interval: 1,
      now: fixedNow,
    );
    expect(result.repetition, 1);
    expect(result.interval, 1);
  });

  test('second repetition gives interval 6', () {
    final result = sm2Schedule(
      quality: 4,
      repetition: 1,
      easeFactor: 2.5,
      interval: 1,
      now: fixedNow,
    );
    expect(result.repetition, 2);
    expect(result.interval, 6);
  });

  test('third repetition multiplies by easeFactor', () {
    final result = sm2Schedule(
      quality: 4,
      repetition: 2,
      easeFactor: 2.5,
      interval: 6,
      now: fixedNow,
    );
    expect(result.repetition, 3);
    expect(result.interval, 15);
  });

  test('easeFactor increases on quality 5', () {
    final result = sm2Schedule(
      quality: 5,
      repetition: 1,
      easeFactor: 2.5,
      interval: 1,
      now: fixedNow,
    );
    expect(result.easeFactor, greaterThan(2.5));
  });

  test('easeFactor never drops below 1.3', () {
    final result = sm2Schedule(
      quality: 3,
      repetition: 1,
      easeFactor: 1.3,
      interval: 1,
      now: fixedNow,
    );
    expect(result.easeFactor, greaterThanOrEqualTo(1.3));
  });
}

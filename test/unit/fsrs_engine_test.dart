import 'package:flutter_test/flutter_test.dart';
import 'package:recall/features/spaced_repetition/domain/fsrs_engine.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';

void main() {
  group('FSRSEngine Tests', () {
    final baseDate = DateTime(2026, 1, 1, 10, 0);

    test('Initial review with Good rating creates baseline stability', () {
      final res = FSRSEngine.calculate(
        currentRepetitions: 0,
        currentIntervalDays: 0,
        currentStability: 0.0,
        currentDifficulty: 5.0,
        rating: ReviewRating.good,
        reviewDate: baseDate,
      );

      expect(res.repetitionCount, 1);
      expect(res.intervalDays, greaterThanOrEqualTo(3));
      expect(res.stability, 3.0);
    });

    test('Rating Again on mature card resets repetitions and shortens interval', () {
      final res = FSRSEngine.calculate(
        currentRepetitions: 4,
        currentIntervalDays: 20,
        currentStability: 20.0,
        currentDifficulty: 5.0,
        rating: ReviewRating.again,
        reviewDate: baseDate,
      );

      expect(res.repetitionCount, 0);
      expect(res.intervalDays, 1);
      expect(res.stability, lessThan(20.0));
    });

    test('Easy rating yields higher stability and interval than Good rating', () {
      final goodRes = FSRSEngine.calculate(
        currentRepetitions: 1,
        currentIntervalDays: 3,
        currentStability: 3.0,
        currentDifficulty: 5.0,
        rating: ReviewRating.good,
        reviewDate: baseDate,
      );

      final easyRes = FSRSEngine.calculate(
        currentRepetitions: 1,
        currentIntervalDays: 3,
        currentStability: 3.0,
        currentDifficulty: 5.0,
        rating: ReviewRating.easy,
        reviewDate: baseDate,
      );

      expect(easyRes.stability, greaterThan(goodRes.stability));
      expect(easyRes.intervalDays, greaterThanOrEqualTo(goodRes.intervalDays));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';

void main() {
  group('SM2Engine Tests', () {
    final baseDate = DateTime(2026, 1, 1, 10, 0);

    test('New card with rating Good gives repetition=1, interval=1', () {
      final res = SM2Engine.calculate(
        currentRepetitions: 0,
        currentIntervalDays: 0,
        currentEaseFactor: 2.5,
        rating: ReviewRating.good,
        reviewDate: baseDate,
      );

      expect(res.repetitionCount, 1);
      expect(res.intervalDays, 1);
      expect(res.easeFactor, 2.5);
      expect(res.nextReviewAt, baseDate.add(const Duration(days: 1)));
    });

    test('Card with repetition 1 with rating Good gives repetition=2, interval=6', () {
      final res = SM2Engine.calculate(
        currentRepetitions: 1,
        currentIntervalDays: 1,
        currentEaseFactor: 2.5,
        rating: ReviewRating.good,
        reviewDate: baseDate,
      );

      expect(res.repetitionCount, 2);
      expect(res.intervalDays, 6);
      expect(res.easeFactor, 2.5);
      expect(res.nextReviewAt, baseDate.add(const Duration(days: 6)));
    });

    test('Rating Again resets repetitions and schedules for 1 day', () {
      final res = SM2Engine.calculate(
        currentRepetitions: 5,
        currentIntervalDays: 30,
        currentEaseFactor: 2.5,
        rating: ReviewRating.again,
        reviewDate: baseDate,
      );

      expect(res.repetitionCount, 0);
      expect(res.intervalDays, 1);
      expect(res.easeFactor, lessThan(2.5));
      expect(res.nextReviewAt, baseDate.add(const Duration(days: 1)));
    });

    test('Ease factor does not drop below minimum (1.3)', () {
      double ef = 1.35;
      for (int i = 0; i < 5; i++) {
        final res = SM2Engine.calculate(
          currentRepetitions: 0,
          currentIntervalDays: 1,
          currentEaseFactor: ef,
          rating: ReviewRating.again,
          reviewDate: baseDate,
        );
        ef = res.easeFactor;
      }
      expect(ef, greaterThanOrEqualTo(1.3));
    });

    test('Easy rating increases interval and ease factor', () {
      final res = SM2Engine.calculate(
        currentRepetitions: 2,
        currentIntervalDays: 6,
        currentEaseFactor: 2.5,
        rating: ReviewRating.easy,
        reviewDate: baseDate,
      );

      expect(res.repetitionCount, 3);
      expect(res.easeFactor, greaterThan(2.5));
      expect(res.intervalDays, greaterThan(6));
    });
  });
}

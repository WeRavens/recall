import 'dart:math' as math;

/// Rating given by user during study session.
enum ReviewRating {
  again(1, 'Belum ingat'),
  hard(3, 'Ingat dengan sulit'),
  good(4, 'Ingat dengan wajar'),
  easy(5, 'Sangat mudah');

  final int quality;
  final String description;

  const ReviewRating(this.quality, this.description);

  static ReviewRating fromIndex(int index) {
    if (index >= 0 && index < ReviewRating.values.length) {
      return ReviewRating.values[index];
    }
    return ReviewRating.good;
  }
}

/// Result of SM-2 algorithm calculation.
class SM2Result {
  final int repetitionCount;
  final int intervalDays;
  final double easeFactor;
  final DateTime nextReviewAt;

  const SM2Result({
    required this.repetitionCount,
    required this.intervalDays,
    required this.easeFactor,
    required this.nextReviewAt,
  });
}

/// SM-2 Spaced Repetition Engine
/// Independent of Flutter UI and persistent storage.
class SM2Engine {
  static const double defaultEaseFactor = 2.5;
  static const double minEaseFactor = 1.3;
  static const int maxIntervalDays = 36500; // ~100 years

  /// Calculates next review parameters based on SM-2.
  /// [currentRepetitions]: current successful review count.
  /// [currentIntervalDays]: current interval in days.
  /// [currentEaseFactor]: current ease factor (default 2.5).
  /// [rating]: user rating (again, hard, good, easy).
  /// [reviewDate]: reference date (defaults to DateTime.now() if null).
  static SM2Result calculate({
    required int currentRepetitions,
    required int currentIntervalDays,
    required double currentEaseFactor,
    required ReviewRating rating,
    DateTime? reviewDate,
  }) {
    final now = reviewDate ?? DateTime.now();
    final q = rating.quality;

    // 1. Calculate new Ease Factor:
    // EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))
    double newEf = currentEaseFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
    if (newEf < minEaseFactor) {
      newEf = minEaseFactor;
    }

    int nextRepetitions;
    int nextInterval;

    if (q < 3) {
      // Failed to recall (Again)
      nextRepetitions = 0;
      nextInterval = 1;
    } else {
      // Successfully recalled (Hard, Good, Easy)
      if (currentRepetitions == 0) {
        nextInterval = 1;
      } else if (currentRepetitions == 1) {
        // If rating is hard, we can moderate interval to 3 or 4 days, or standard 6 days for good/easy.
        // In standard SM-2, second repetition is 6 days.
        nextInterval = (rating == ReviewRating.hard) ? 3 : 6;
      } else {
        final calculated = (currentIntervalDays * newEf).round();
        // If hard, interval factor can be slightly reduced:
        if (rating == ReviewRating.hard) {
          nextInterval = math.max(currentIntervalDays + 1, (calculated * 0.8).round());
        } else if (rating == ReviewRating.easy) {
          nextInterval = (calculated * 1.3).round();
        } else {
          nextInterval = calculated;
        }
      }

      nextRepetitions = currentRepetitions + 1;
    }

    if (nextInterval > maxIntervalDays) {
      nextInterval = maxIntervalDays;
    }
    if (nextInterval < 1) {
      nextInterval = 1;
    }

    final nextReviewDate = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    ).add(Duration(days: nextInterval));

    return SM2Result(
      repetitionCount: nextRepetitions,
      intervalDays: nextInterval,
      easeFactor: double.parse(newEf.toStringAsFixed(2)),
      nextReviewAt: nextReviewDate,
    );
  }
}

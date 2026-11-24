import 'dart:math' as math;
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';

/// FSRS (Free Spaced Repetition Scheduler) state and calculation engine.
/// Simulates memory Stability (S) and Difficulty (D) for optimal retention.
class FSRSResult {
  final int repetitionCount;
  final int intervalDays;
  final double stability;
  final double difficulty;
  final DateTime nextReviewAt;

  const FSRSResult({
    required this.repetitionCount,
    required this.intervalDays,
    required this.stability,
    required this.difficulty,
    required this.nextReviewAt,
  });
}

class FSRSEngine {
  // Target retention: 90% (0.9)
  static const double targetRetention = 0.9;
  static const double minStability = 0.1;
  static const double maxIntervalDays = 36500;

  /// Calculates next interval using FSRS memory models.
  static FSRSResult calculate({
    required int currentRepetitions,
    required int currentIntervalDays,
    required double currentStability,
    required double currentDifficulty,
    required ReviewRating rating,
    DateTime? reviewDate,
  }) {
    final now = reviewDate ?? DateTime.now();
    final grade = rating.quality; // 1 (Again), 3 (Hard), 4 (Good), 5 (Easy)

    double newStability;
    double newDifficulty;
    int nextRepetitions;

    if (currentRepetitions == 0) {
      // First review initial parameters based on rating
      switch (rating) {
        case ReviewRating.again:
          newStability = 0.4;
          newDifficulty = 7.0;
          nextRepetitions = 0;
          break;
        case ReviewRating.hard:
          newStability = 1.2;
          newDifficulty = 6.0;
          nextRepetitions = 1;
          break;
        case ReviewRating.good:
          newStability = 3.0;
          newDifficulty = 5.0;
          nextRepetitions = 1;
          break;
        case ReviewRating.easy:
          newStability = 6.0;
          newDifficulty = 3.5;
          nextRepetitions = 1;
          break;
      }
    } else {
      // Updating Difficulty: D' = D - w * (grade - 3)
      newDifficulty = currentDifficulty - 0.5 * (grade - 3.5);
      newDifficulty = newDifficulty.clamp(1.0, 10.0);

      if (grade < 3) {
        // Failed recall (Again)
        nextRepetitions = 0;
        // Lapse stability drop
        newStability = math.max(minStability, currentStability * 0.25);
      } else {
        // Successful recall (Hard, Good, Easy)
        nextRepetitions = currentRepetitions + 1;
        // Stability growth factor
        double growthFactor = 1.0 + (11.0 - newDifficulty) * 0.25;
        if (rating == ReviewRating.hard) {
          growthFactor *= 0.75;
        } else if (rating == ReviewRating.easy) {
          growthFactor *= 1.35;
        }
        newStability = currentStability * growthFactor;
      }
    }

    // Interval derived from stability and target retention:
    // I = S * (ln(R) / ln(0.9)) -> with R=0.9, I = S.
    int nextInterval;
    if (grade < 3) {
      nextInterval = 1;
    } else {
      nextInterval = math.max(1, newStability.round());
    }

    if (nextInterval > maxIntervalDays) {
      nextInterval = maxIntervalDays.toInt();
    }

    final nextReviewDate = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    ).add(Duration(days: nextInterval));

    return FSRSResult(
      repetitionCount: nextRepetitions,
      intervalDays: nextInterval,
      stability: double.parse(newStability.toStringAsFixed(2)),
      difficulty: double.parse(newDifficulty.toStringAsFixed(2)),
      nextReviewAt: nextReviewDate,
    );
  }
}

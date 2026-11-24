import 'dart:math' as math;
import 'package:recall/core/database/app_database.dart';

class ForgettingCurvePoint {
  final int dayOffset;
  final double personalRetention; // 0.0 - 1.0
  final double standardRetention; // 0.0 - 1.0

  const ForgettingCurvePoint({
    required this.dayOffset,
    required this.personalRetention,
    required this.standardRetention,
  });
}

class IntervalRetentionBucket {
  final String rangeKey; // e.g. '1', '2-6', '7-21', '22+'
  final int totalReviews;
  final int passedReviews;

  const IntervalRetentionBucket({
    required this.rangeKey,
    required this.totalReviews,
    required this.passedReviews,
  });

  double get recallRate =>
      totalReviews > 0 ? (passedReviews / totalReviews).clamp(0.0, 1.0) : 0.0;
}

class AtRiskCard {
  final String id;
  final String deckId;
  final String front;
  final double retention; // 0.0 - 1.0
  final double stabilityDays;
  final int daysSinceReview;

  const AtRiskCard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.retention,
    required this.stabilityDays,
    required this.daysSinceReview,
  });
}

class ForgettingCurveAnalysis {
  static const int minCalibrationReviews = 10;
  static const double riskThreshold = 0.80;

  final int analyzedCardsCount;
  final double averageCurrentRetention; // 0.0 - 1.0
  final int atRiskCount;
  final int fadingIn7DaysCount;
  final int repeatReviewsAnalyzed;
  final bool hasPersonalCalibration;
  final double personalStabilityMultiplier;
  final List<ForgettingCurvePoint> projection30Days;
  final List<IntervalRetentionBucket> intervalBuckets;
  final List<AtRiskCard> weakestCards;

  const ForgettingCurveAnalysis({
    required this.analyzedCardsCount,
    required this.averageCurrentRetention,
    required this.atRiskCount,
    required this.fadingIn7DaysCount,
    required this.repeatReviewsAnalyzed,
    required this.hasPersonalCalibration,
    required this.personalStabilityMultiplier,
    required this.projection30Days,
    required this.intervalBuckets,
    required this.weakestCards,
  });

  /// FSRS exponential memory decay: R(t) = 0.9^(t / (S * k))
  static double retentionAt({
    required double elapsedDays,
    required double stabilityDays,
    double multiplier = 1.0,
  }) {
    if (elapsedDays <= 0) return 1.0;
    final effectiveS = math.max(0.1, stabilityDays * multiplier);
    final val = math.pow(0.9, elapsedDays / effectiveS).toDouble();
    if (val.isNaN || val.isInfinite) return 0.0;
    return val.clamp(0.0, 1.0);
  }

  factory ForgettingCurveAnalysis.analyze({
    required List<FlashcardEntry> activeCards,
    required List<ReviewLogEntry> reviews,
    required DateTime now,
  }) {
    // 1. Personal memory calibration from historical repeat reviews
    final sortedReviews = List<ReviewLogEntry>.from(reviews)
      ..sort((a, b) => a.reviewedAt.compareTo(b.reviewedAt));

    final lastReviewedAtByCard = <String, DateTime>{};
    var repeatReviewsCount = 0;
    var sumExpected = 0.0;
    var sumActual = 0.0;

    final bucketTotals = <String, int>{
      '1': 0,
      '2-6': 0,
      '7-21': 0,
      '22+': 0,
    };
    final bucketPasses = <String, int>{
      '1': 0,
      '2-6': 0,
      '7-21': 0,
      '22+': 0,
    };

    for (final log in sortedReviews) {
      final prevTime = lastReviewedAtByCard[log.flashcardId];
      lastReviewedAtByCard[log.flashcardId] = log.reviewedAt;

      if (log.previousIntervalDays <= 0) {
        continue;
      }

      final gapDays = prevTime != null
          ? math.max(
              0.25,
              log.reviewedAt.difference(prevTime).inMinutes / 1440.0,
            )
          : log.previousIntervalDays.toDouble();

      final expected = retentionAt(
        elapsedDays: gapDays,
        stabilityDays: log.previousIntervalDays.toDouble(),
      );
      final passed = log.rating > 0 ? 1 : 0;

      repeatReviewsCount++;
      sumExpected += expected;
      sumActual += passed;

      final String bucketKey;
      if (gapDays <= 1.5) {
        bucketKey = '1';
      } else if (gapDays <= 6.5) {
        bucketKey = '2-6';
      } else if (gapDays <= 21.5) {
        bucketKey = '7-21';
      } else {
        bucketKey = '22+';
      }
      bucketTotals[bucketKey] = (bucketTotals[bucketKey] ?? 0) + 1;
      bucketPasses[bucketKey] = (bucketPasses[bucketKey] ?? 0) + passed;
    }

    final hasCalibration = repeatReviewsCount >= minCalibrationReviews;
    double multiplier = 1.0;
    if (hasCalibration) {
      final avgExpected = (sumExpected / repeatReviewsCount).clamp(0.05, 0.99);
      final avgActual = (sumActual / repeatReviewsCount).clamp(0.05, 0.99);
      final raw = math.log(avgExpected) / math.log(avgActual);
      if (!raw.isNaN && !raw.isInfinite) {
        multiplier = double.parse(raw.clamp(0.5, 2.0).toStringAsFixed(2));
      }
    }

    final buckets = bucketTotals.keys
        .where((k) => (bucketTotals[k] ?? 0) > 0)
        .map(
          (k) => IntervalRetentionBucket(
            rangeKey: k,
            totalReviews: bucketTotals[k]!,
            passedReviews: bucketPasses[k] ?? 0,
          ),
        )
        .toList();

    // 2. Card-level current & projected retention
    final reviewedCards = activeCards
        .where(
          (c) =>
              !c.isSuspended &&
              (c.lastReviewAt != null || c.repetitionCount > 0),
        )
        .toList();

    if (reviewedCards.isEmpty) {
      return ForgettingCurveAnalysis(
        analyzedCardsCount: 0,
        averageCurrentRetention: 0.0,
        atRiskCount: 0,
        fadingIn7DaysCount: 0,
        repeatReviewsAnalyzed: repeatReviewsCount,
        hasPersonalCalibration: hasCalibration,
        personalStabilityMultiplier: multiplier,
        projection30Days: const [],
        intervalBuckets: buckets,
        weakestCards: const [],
      );
    }

    final cardStates = <({
      FlashcardEntry card,
      double stability,
      double elapsedDays,
      double retentionNow,
    })>[];

    var sumRetentionNow = 0.0;
    var atRisk = 0;
    var fading7d = 0;

    for (final card in reviewedCards) {
      final stability = card.intervalDays > 0
          ? card.intervalDays.toDouble()
          : 0.4;
      final lastReview = card.lastReviewAt ?? card.updatedAt;
      final elapsed = math.max(
        0.0,
        now.difference(lastReview).inMinutes / 1440.0,
      );
      final rNow = retentionAt(
        elapsedDays: elapsed,
        stabilityDays: stability,
        multiplier: multiplier,
      );
      final r7d = retentionAt(
        elapsedDays: elapsed + 7.0,
        stabilityDays: stability,
        multiplier: multiplier,
      );

      sumRetentionNow += rNow;
      if (rNow < riskThreshold) {
        atRisk++;
      } else if (r7d < riskThreshold) {
        fading7d++;
      }

      cardStates.add((
        card: card,
        stability: stability,
        elapsedDays: elapsed,
        retentionNow: rNow,
      ));
    }

    final projection = List<ForgettingCurvePoint>.generate(31, (day) {
      var sumPersonal = 0.0;
      var sumStandard = 0.0;
      for (final item in cardStates) {
        sumPersonal += retentionAt(
          elapsedDays: item.elapsedDays + day,
          stabilityDays: item.stability,
          multiplier: multiplier,
        );
        sumStandard += retentionAt(
          elapsedDays: item.elapsedDays + day,
          stabilityDays: item.stability,
        );
      }
      return ForgettingCurvePoint(
        dayOffset: day,
        personalRetention: (sumPersonal / cardStates.length).clamp(0.0, 1.0),
        standardRetention: (sumStandard / cardStates.length).clamp(0.0, 1.0),
      );
    });

    cardStates.sort((a, b) => a.retentionNow.compareTo(b.retentionNow));
    final weakest = cardStates.take(5).map((item) {
      return AtRiskCard(
        id: item.card.id,
        deckId: item.card.deckId,
        front: item.card.front,
        retention: item.retentionNow,
        stabilityDays: item.stability,
        daysSinceReview: item.elapsedDays.floor(),
      );
    }).toList();

    return ForgettingCurveAnalysis(
      analyzedCardsCount: cardStates.length,
      averageCurrentRetention: (sumRetentionNow / cardStates.length).clamp(
        0.0,
        1.0,
      ),
      atRiskCount: atRisk,
      fadingIn7DaysCount: fading7d,
      repeatReviewsAnalyzed: repeatReviewsCount,
      hasPersonalCalibration: hasCalibration,
      personalStabilityMultiplier: multiplier,
      projection30Days: projection,
      intervalBuckets: buckets,
      weakestCards: weakest,
    );
  }
}

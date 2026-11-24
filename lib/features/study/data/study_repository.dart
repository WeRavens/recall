import 'package:drift/drift.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/features/spaced_repetition/domain/fsrs_engine.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:uuid/uuid.dart';

class ReviewUndoSnapshot {
  final String sessionId;
  final String flashcardId;
  final int previousRepetitionCount;
  final int previousIntervalDays;
  final double previousEaseFactor;
  final DateTime previousNextReviewAt;
  final DateTime? previousLastReviewAt;

  const ReviewUndoSnapshot({
    required this.sessionId,
    required this.flashcardId,
    required this.previousRepetitionCount,
    required this.previousIntervalDays,
    required this.previousEaseFactor,
    required this.previousNextReviewAt,
    required this.previousLastReviewAt,
  });
}

class StudyRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  StudyRepository(this._db);

  static int previewNextIntervalDays({
    required FlashcardEntry card,
    required ReviewRating rating,
    required String algorithm,
  }) {
    if (algorithm == 'fsrs') {
      return FSRSEngine.calculate(
        currentRepetitions: card.repetitionCount,
        currentIntervalDays: card.intervalDays,
        currentStability: card.intervalDays > 0 ? card.intervalDays.toDouble() : 0.0,
        currentDifficulty: (10.0 - (card.easeFactor * 2.0)).clamp(1.0, 10.0),
        rating: rating,
      ).intervalDays;
    } else {
      return SM2Engine.calculate(
        currentRepetitions: card.repetitionCount,
        currentIntervalDays: card.intervalDays,
        currentEaseFactor: card.easeFactor,
        rating: rating,
      ).intervalDays;
    }
  }

  Future<StudySessionEntry> startSession({String? deckId}) async {
    final session = StudySessionEntry(
      id: _uuid.v4(),
      deckId: deckId,
      startedAt: DateTime.now(),
      completedAt: null,
      cardsReviewed: 0,
      isCompleted: false,
    );

    await _db.into(_db.studySessions).insert(session);
    return session;
  }

  Future<SM2Result> recordReview({
    required String sessionId,
    required String flashcardId,
    required ReviewRating rating,
    String algorithm = 'sm2',
  }) async {
    return _db.transaction(() async {
      // 1. Fetch current flashcard
      final card = await (_db.select(_db.flashcards)..where((f) => f.id.equals(flashcardId))).getSingle();

      int nextRepetitions;
      int nextIntervalDays;
      double nextEaseFactor;
      DateTime nextReviewAt;

      if (algorithm == 'fsrs') {
        final fsrs = FSRSEngine.calculate(
          currentRepetitions: card.repetitionCount,
          currentIntervalDays: card.intervalDays,
          currentStability: card.intervalDays > 0 ? card.intervalDays.toDouble() : 0.0,
          currentDifficulty: (10.0 - (card.easeFactor * 2.0)).clamp(1.0, 10.0),
          rating: rating,
        );
        nextRepetitions = fsrs.repetitionCount;
        nextIntervalDays = fsrs.intervalDays;
        // Map FSRS difficulty (1.0..10.0) bijectively back to easeFactor (1.3..4.5)
        nextEaseFactor = double.parse(
          ((10.0 - fsrs.difficulty) / 2.0).clamp(1.3, 4.5).toStringAsFixed(2),
        );
        nextReviewAt = fsrs.nextReviewAt;
      } else {
        // Standard SM-2
        final sm2 = SM2Engine.calculate(
          currentRepetitions: card.repetitionCount,
          currentIntervalDays: card.intervalDays,
          currentEaseFactor: card.easeFactor,
          rating: rating,
        );
        nextRepetitions = sm2.repetitionCount;
        nextIntervalDays = sm2.intervalDays;
        nextEaseFactor = sm2.easeFactor;
        nextReviewAt = sm2.nextReviewAt;
      }

      final now = DateTime.now();

      // 3. Log review
      final log = ReviewLogEntry(
        id: _uuid.v4(),
        flashcardId: flashcardId,
        sessionId: sessionId,
        reviewedAt: now,
        rating: rating.index,
        previousIntervalDays: card.intervalDays,
        nextIntervalDays: nextIntervalDays,
        previousEaseFactor: card.easeFactor,
        nextEaseFactor: nextEaseFactor,
      );
      await _db.into(_db.reviewLogs).insert(log);

      // 4. Update flashcard state
      await (_db.update(_db.flashcards)..where((f) => f.id.equals(flashcardId))).write(
        FlashcardsCompanion(
          repetitionCount: Value(nextRepetitions),
          intervalDays: Value(nextIntervalDays),
          easeFactor: Value(nextEaseFactor),
          nextReviewAt: Value(nextReviewAt),
          lastReviewAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      // 5. Increment cardsReviewed on session
      final session = await (_db.select(_db.studySessions)..where((s) => s.id.equals(sessionId))).getSingle();
      await (_db.update(_db.studySessions)..where((s) => s.id.equals(sessionId))).write(
        StudySessionsCompanion(
          cardsReviewed: Value(session.cardsReviewed + 1),
        ),
      );

      return SM2Result(
        repetitionCount: nextRepetitions,
        intervalDays: nextIntervalDays,
        easeFactor: nextEaseFactor,
        nextReviewAt: nextReviewAt,
      );
    });
  }

  Future<void> undoReview(ReviewUndoSnapshot snapshot) async {
    await _db.transaction(() async {
      await (_db.update(_db.flashcards)
            ..where((f) => f.id.equals(snapshot.flashcardId)))
          .write(
        FlashcardsCompanion(
          repetitionCount: Value(snapshot.previousRepetitionCount),
          intervalDays: Value(snapshot.previousIntervalDays),
          easeFactor: Value(snapshot.previousEaseFactor),
          nextReviewAt: Value(snapshot.previousNextReviewAt),
          lastReviewAt: Value(snapshot.previousLastReviewAt),
          updatedAt: Value(DateTime.now()),
        ),
      );

      final latestLog = await (_db.select(_db.reviewLogs)
            ..where(
              (l) =>
                  l.flashcardId.equals(snapshot.flashcardId) &
                  l.sessionId.equals(snapshot.sessionId),
            )
            ..orderBy([(l) => OrderingTerm.desc(l.reviewedAt)])
            ..limit(1))
          .getSingleOrNull();

      if (latestLog != null) {
        await (_db.delete(_db.reviewLogs)
              ..where((l) => l.id.equals(latestLog.id)))
            .go();
      }

      final session = await (_db.select(_db.studySessions)
            ..where((s) => s.id.equals(snapshot.sessionId)))
          .getSingleOrNull();
      if (session != null && session.cardsReviewed > 0) {
        await (_db.update(_db.studySessions)
              ..where((s) => s.id.equals(snapshot.sessionId)))
            .write(
          StudySessionsCompanion(
            cardsReviewed: Value(session.cardsReviewed - 1),
          ),
        );
      }
    });
  }

  Future<void> completeSession(String sessionId) async {
    await (_db.update(_db.studySessions)..where((s) => s.id.equals(sessionId))).write(
      StudySessionsCompanion(
        completedAt: Value(DateTime.now()),
        isCompleted: const Value(true),
      ),
    );
  }

  Future<int> getCardLapseCount(String flashcardId) async {
    final logs = await (_db.select(_db.reviewLogs)
          ..where(
            (l) =>
                l.flashcardId.equals(flashcardId) &
                l.rating.equals(ReviewRating.again.index),
          ))
        .get();
    return logs.length;
  }

  Future<List<StudySessionEntry>> getRecentSessions({int limit = 20}) {
    return (_db.select(_db.studySessions)
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(limit))
        .get();
  }
}

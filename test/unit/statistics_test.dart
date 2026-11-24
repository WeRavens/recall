import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/widgets/enhanced_statistics_widgets.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:recall/features/statistics/data/statistics_repository.dart';
import 'package:recall/features/study/data/study_repository.dart';

void main() {
  late AppDatabase db;
  late StatisticsRepository statsRepo;
  late DecksRepository decksRepo;
  late FlashcardsRepository cardsRepo;
  late StudyRepository studyRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    statsRepo = StatisticsRepository(db);
    decksRepo = DecksRepository(db);
    cardsRepo = FlashcardsRepository(db);
    studyRepo = StudyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('StatisticsRepository calculates metrics, retention rate, and streak correctly', () async {
    // Initial empty state
    var summary = await statsRepo.getSummary();
    expect(summary.totalActiveCards, 0);
    expect(summary.dueCardsCount, 0);
    expect(summary.reviewedTodayCount, 0);
    expect(summary.totalReviewsCount, 0);
    expect(summary.currentStreak, 0);
    expect(summary.longestStreak, 0);
    expect(summary.retentionRate, 0.0);
    expect(summary.last7Days.length, 7);
    expect(summary.heatmapDays.length, 70);

    // Create cards & do reviews
    final deck = await decksRepo.createDeck('Test Deck');
    final card1 = await cardsRepo.createFlashcard(deckId: deck.id, front: 'Q1', back: 'A1');
    final card2 = await cardsRepo.createFlashcard(deckId: deck.id, front: 'Q2', back: 'A2');

    final session = await studyRepo.startSession(deckId: deck.id);
    await studyRepo.recordReview(sessionId: session.id, flashcardId: card1.id, rating: ReviewRating.good);
    await studyRepo.recordReview(sessionId: session.id, flashcardId: card2.id, rating: ReviewRating.again);
    await studyRepo.completeSession(session.id);

    summary = await statsRepo.getSummary();
    expect(summary.totalActiveCards, 2);
    expect(summary.totalReviewsCount, 2);
    expect(summary.reviewedTodayCount, 2);
    expect(summary.currentStreak, 1);
    expect(summary.longestStreak, 1);
    // 1 Good (pass) + 1 Again (fail) = 50%
    expect(summary.retentionRate, 50.0);
    // Badges checking
    expect(summary.badges.length, 6);
    final firstStep = summary.badges.firstWhere((b) => b.id == 'first_step');
    expect(firstStep.isUnlocked, isTrue);
  });

  testWidgets('SimpleBarChart renders without crashing when values are 0', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SimpleBarChart(
            values: [0, 0, 0, 0, 0, 0, 0],
            labels: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
          ),
        ),
      ),
    );

    expect(find.text('Last 7 Days Reviews'), findsOneWidget);
    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('Total: 0 reviews'), findsOneWidget);
  });
}

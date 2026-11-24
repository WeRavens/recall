import 'package:drift/drift.dart' as drift show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/widgets/latex_formula_widget.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late DecksRepository decksRepo;
  late FlashcardsRepository cardsRepo;
  late StudyRepository studyRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    decksRepo = DecksRepository(db);
    cardsRepo = FlashcardsRepository(db);
    studyRepo = StudyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'Deck and Flashcard CRUD and relationship works (AC-001, AC-010)',
    () async {
      // 1. Create deck
      final deck = await decksRepo.createDeck(
        'Biologi',
        description: 'Materi sel dan organ',
      );
      expect(deck.name, 'Biologi');

      // 2. Create card
      final card = await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Apa fungsi mitokondria?',
        back: 'Pusat penghasil energi (ATP) bagi sel.',
        tagNames: ['organel', 'sel'],
      );
      expect(card.front, 'Apa fungsi mitokondria?');

      // 3. Search card
      final search = await cardsRepo.searchFlashcards('mitokondria');
      expect(search.length, 1);
      expect(search.first.tags.length, 2);

      // 4. Update card
      await cardsRepo.updateFlashcard(
        id: card.id,
        front: 'Apa fungsi utama mitokondria?',
        back: 'Penghasil energi sel (ATP).',
        tagNames: ['organel'],
      );
      final updatedSearch = await cardsRepo.searchFlashcards('utama');
      expect(updatedSearch.length, 1);
      expect(updatedSearch.first.tags.length, 1);

      // 5. Delete card
      await cardsRepo.deleteFlashcard(card.id);
      final emptySearch = await cardsRepo.searchFlashcards('mitokondria');
      expect(emptySearch, isEmpty);
    },
  );

  test(
    'Study session records SM-2 rating and updates review logs (AC-002, AC-003)',
    () async {
      final deck = await decksRepo.createDeck('Flutter Basics');
      final card = await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Apa itu Widget?',
        back: 'Komponen dasar UI di Flutter.',
      );

      // Check due cards
      final dueCards = await cardsRepo.getDueCards(deckId: deck.id);
      expect(dueCards.length, 1);

      // Start session
      final session = await studyRepo.startSession(deckId: deck.id);

      // Record review with Good rating
      final sm2 = await studyRepo.recordReview(
        sessionId: session.id,
        flashcardId: card.id,
        rating: ReviewRating.good,
      );

      expect(sm2.repetitionCount, 1);
      expect(sm2.intervalDays, 1);

      // Complete session
      await studyRepo.completeSession(session.id);
      final recent = await studyRepo.getRecentSessions();
      expect(recent.length, 1);
      expect(recent.first.isCompleted, true);
      expect(recent.first.cardsReviewed, 1);
    },
  );

  test('Cannot create duplicate deck or sub-deck names', () async {
    // 1. Root deck duplicate check
    await decksRepo.createDeck('HTML');
    expect(
      () => decksRepo.createDeck('html'), // case-insensitive duplicate
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('sudah ada'),
        ),
      ),
    );

    // 2. Sub-deck duplicate check
    final parent = await decksRepo.createDeck('CSS');
    await decksRepo.createDeck('Selector', parentId: parent.id);
    expect(
      () => decksRepo.createDeck('selector', parentId: parent.id),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('sudah ada'),
        ),
      ),
    );
  });

  test(
    'Root decks receive a default wallpaper unless one is provided',
    () async {
      final deck = await decksRepo.createDeck('Wallpaper acak');
      expect(DeckWallpapers.defaults, contains(deck.coverImagePath));

      final customDeck = await decksRepo.createDeck(
        'Wallpaper sendiri',
        coverImagePath: 'image/custom-cover.webp',
      );
      expect(customDeck.coverImagePath, 'image/custom-cover.webp');

      final subDeck = await decksRepo.createDeck(
        'Sub-deck tanpa sampul',
        parentId: deck.id,
      );
      expect(subDeck.coverImagePath, isNull);
    },
  );

  test(
    'Cannot create duplicate flashcard questions in the same deck',
    () async {
      final deck = await decksRepo.createDeck('Javascript');
      await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Apa itu Closure?',
        back: 'Fungsi yang memiliki akses ke scope induknya.',
      );

      // Duplicate question in same deck must throw
      expect(
        () => cardsRepo.createFlashcard(
          deckId: deck.id,
          front: '  apa itu closure?  ', // case-insensitive & trimmed duplicate
          back: 'Jawaban lain',
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('sudah ada'),
          ),
        ),
      );
    },
  );

  test(
    'FSRS keeps easeFactor mapped to difficulty and undoReview restores state',
    () async {
      final deck = await decksRepo.createDeck('FSRS Deck');
      final card = await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Pertanyaan FSRS',
        back: 'Jawaban FSRS',
      );
      final session = await studyRepo.startSession(deckId: deck.id);

      final snapshot = ReviewUndoSnapshot(
        sessionId: session.id,
        flashcardId: card.id,
        previousRepetitionCount: card.repetitionCount,
        previousIntervalDays: card.intervalDays,
        previousEaseFactor: card.easeFactor,
        previousNextReviewAt: card.nextReviewAt,
        previousLastReviewAt: card.lastReviewAt,
      );

      // 1st review with Easy -> interval becomes 6 days, easeFactor mapped to difficulty (not 6.0!)
      final firstResult = await studyRepo.recordReview(
        sessionId: session.id,
        flashcardId: card.id,
        rating: ReviewRating.easy,
        algorithm: 'fsrs',
      );
      expect(firstResult.intervalDays, 6);
      expect(firstResult.easeFactor, inInclusiveRange(1.3, 4.5));

      // 2nd review with Easy -> interval grows properly without corrupting easeFactor
      final secondResult = await studyRepo.recordReview(
        sessionId: session.id,
        flashcardId: card.id,
        rating: ReviewRating.easy,
        algorithm: 'fsrs',
      );
      expect(secondResult.intervalDays, greaterThan(6));
      expect(secondResult.easeFactor, inInclusiveRange(1.3, 4.5));

      // Undo the 2nd review and then 1st review back to initial snapshot
      await studyRepo.undoReview(
        ReviewUndoSnapshot(
          sessionId: session.id,
          flashcardId: card.id,
          previousRepetitionCount: firstResult.repetitionCount,
          previousIntervalDays: firstResult.intervalDays,
          previousEaseFactor: firstResult.easeFactor,
          previousNextReviewAt: firstResult.nextReviewAt,
          previousLastReviewAt: null,
        ),
      );
      await studyRepo.undoReview(snapshot);

      final restoredCard = await (db.select(
        db.flashcards,
      )..where((f) => f.id.equals(card.id))).getSingle();
      expect(restoredCard.repetitionCount, 0);
      expect(restoredCard.intervalDays, 0);
      expect(restoredCard.easeFactor, card.easeFactor);

      final logs = await (db.select(
        db.reviewLogs,
      )..where((l) => l.flashcardId.equals(card.id))).get();
      expect(logs, isEmpty);

      final updatedSession = await (db.select(
        db.studySessions,
      )..where((s) => s.id.equals(session.id))).getSingle();
      expect(updatedSession.cardsReviewed, 0);
    },
  );

  test(
    'Bury, Leech detection, and Global Card Browser bulk operations work',
    () async {
      final deckA = await decksRepo.createDeck('Deck A');
      final deckB = await decksRepo.createDeck('Deck B');

      final card1 = await cardsRepo.createFlashcard(
        deckId: deckA.id,
        front: 'Apa rumus luas lingkaran?',
        back: r'$$\pi r^2$$',
      );
      final card2 = await cardsRepo.createFlashcard(
        deckId: deckA.id,
        front: 'Rumus asam sulfat adalah?',
        back: r'\ce{H2SO4}',
      );

      // 1. Lapse count & Leech tagging
      final session = await studyRepo.startSession(deckId: deckA.id);
      await studyRepo.recordReview(
        sessionId: session.id,
        flashcardId: card1.id,
        rating: ReviewRating.again,
      );
      await studyRepo.recordReview(
        sessionId: session.id,
        flashcardId: card1.id,
        rating: ReviewRating.again,
      );
      expect(await studyRepo.getCardLapseCount(card1.id), 2);
      await cardsRepo.addTagToCard(card1.id, 'leech');

      final leechCards = await cardsRepo.queryGlobalFlashcards(
        statusFilter: 'leech',
      );
      expect(leechCards.length, 1);
      expect(leechCards.first.card.id, card1.id);

      // 2. Bury until tomorrow hides card from today's due queue
      await cardsRepo.buryFlashcardUntilTomorrow(card2.id);
      await (db.update(db.flashcards)..where((f) => f.id.equals(card2.id)))
          .write(const FlashcardsCompanion(repetitionCount: drift.Value(1)));
      final dueNow = await cardsRepo.getDueCards(deckId: deckA.id);
      expect(dueNow.any((c) => c.id == card2.id), isFalse);

      // 3. Bulk Find & Replace, Bulk Tag, Bulk Suspend, Bulk Move
      final replaced = await cardsRepo.bulkFindAndReplace(
        findText: 'asam sulfat',
        replaceText: 'Asam Sulfat Pekat',
      );
      expect(replaced, 1);

      await cardsRepo.bulkAddTag([card1.id, card2.id], 'ujian');
      await cardsRepo.bulkSetSuspended([card2.id], true);
      final suspended = await cardsRepo.queryGlobalFlashcards(
        statusFilter: 'suspended',
      );
      expect(suspended.length, 1);
      expect(suspended.first.card.front, contains('Asam Sulfat Pekat'));

      await cardsRepo.bulkMoveFlashcards([card1.id], deckB.id);
      final inDeckB = await cardsRepo.queryGlobalFlashcards(deckId: deckB.id);
      expect(inDeckB.length, 1);
      expect(inDeckB.first.card.id, card1.id);
    },
  );

  testWidgets(
    'LatexFormulaWidget detects and renders LaTeX and chemistry expressions',
    (WidgetTester tester) async {
      expect(LatexFormulaWidget.containsMath(r'$$x = \frac{-b}{2a}$$'), isTrue);
      expect(LatexFormulaWidget.containsMath(r'\ce{H2SO4 -> 2H+ + SO4^{2-}}'), isTrue);
      expect(LatexFormulaWidget.containsMath('Harga buku ini Rp 50.000'), isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: LatexFormulaWidget.buildMathAwareText(
                r'Hasil dari $$\frac{a + b}{\sqrt{c}}$$ dan reaksi \ce{H2O -> H+ + OH-}',
                isDark: false,
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  test('SettingsRepository tracks daily AI quota for Free/Pro and Rewarded Ad bonus', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settingsRepo = SettingsRepository(db, prefs);

    final day1 = DateTime(2026, 11, 13, 10, 0);
    final day2 = DateTime(2026, 11, 14, 9, 0);

    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: day1), 5);
    expect(settingsRepo.getRemainingAiQuota(isPremium: true, now: day1), 50);
    expect(settingsRepo.canUseAi(isPremium: false, now: day1), isTrue);

    for (int i = 0; i < 5; i++) {
      await settingsRepo.incrementAiUsage(day1);
    }

    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: day1), 0);
    expect(settingsRepo.canUseAi(isPremium: false, now: day1), isFalse);
    // Pro still has 45 left on the same day
    expect(settingsRepo.getRemainingAiQuota(isPremium: true, now: day1), 45);
    expect(settingsRepo.canUseAi(isPremium: true, now: day1), isTrue);

    // Resets automatically on a new calendar day
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: day2), 5);
    expect(settingsRepo.canUseAi(isPremium: false, now: day2), isTrue);

    // Watching a rewarded ad on day1 grants +5 extra AI quota for day1
    await settingsRepo.grantRewardedAiQuota(now: day1);
    expect(settingsRepo.getRewardedAiBonusToday(day1), 5);
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: day1), 5);
    expect(settingsRepo.canUseAi(isPremium: false, now: day1), isTrue);
    await settingsRepo.incrementAiUsage(day1);
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: day1), 4);
  });

  test('AI quota and rewarded ad bonus are isolated per account UID and restored from cloud after clearing local data', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    String? currentUid = 'user_a';
    final syncedPayloads = <Map<String, Object>>[];
    final settingsRepo = SettingsRepository(
      db,
      prefs,
      uidProvider: () => currentUid,
      onAiQuotaChanged: (uid, date, used, bonus) async {
        syncedPayloads.add({
          'uid': uid,
          'date': date,
          'used': used,
          'bonus': bonus,
        });
      },
    );

    final today = DateTime(2026, 11, 16, 7, 0);

    // User A earns +10 bonus (2 ads) and uses 5 base quota -> 10 / 15 remaining
    await settingsRepo.grantRewardedAiQuota(now: today);
    await settingsRepo.grantRewardedAiQuota(now: today);
    for (int i = 0; i < 5; i++) {
      await settingsRepo.incrementAiUsage(today);
    }
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: today), 10);
    expect(settingsRepo.getEffectiveDailyAiLimit(isPremium: false, now: today), 15);
    expect(syncedPayloads.last, {
      'uid': 'user_a',
      'date': '2026-11-16',
      'used': 5,
      'bonus': 10,
    });

    // Logout -> guest must NOT see User A's +10 bonus
    currentUid = null;
    expect(settingsRepo.getRewardedAiBonusToday(today), 0);
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: today), 5);

    // Login as User B -> must NOT inherit User A's +10 bonus or usage
    currentUid = 'user_b';
    expect(settingsRepo.getRewardedAiBonusToday(today), 0);
    expect(settingsRepo.getAiUsedToday(today), 0);
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: today), 5);
    expect(settingsRepo.getEffectiveDailyAiLimit(isPremium: false, now: today), 5);

    // Clear app data, then login back as User A and restore from cloud
    await prefs.clear();
    currentUid = 'user_a';
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: today), 5);

    final mergeResult = await settingsRepo.mergeCloudAiQuota(
      quotaDate: '2026-11-16',
      cloudUsed: 5,
      bonusDate: '2026-11-16',
      cloudBonus: 10,
      now: today,
    );
    expect(mergeResult.needsCloudPush, isFalse);
    expect(settingsRepo.getAiUsedToday(today), 5);
    expect(settingsRepo.getRewardedAiBonusToday(today), 10);
    expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: today), 10);
    expect(settingsRepo.getEffectiveDailyAiLimit(isPremium: false, now: today), 15);
    expect(settingsRepo.canClaimRewardedAiQuota(today), isFalse);

    // Attempting extra rewarded ads beyond the daily cap of 15 must NOT add more quota
    final cappedBonus = await settingsRepo.grantRewardedAiQuota(now: today);
    expect(cappedBonus, 10);
    expect(settingsRepo.getEffectiveDailyAiLimit(isPremium: false, now: today), 15);

    // Even if cloud data carried a legacy/tampered bonus > 10, merge clamps it to 10 (max 15 total)
    final clampedMerge = await settingsRepo.mergeCloudAiQuota(
      quotaDate: '2026-11-16',
      cloudUsed: 5,
      bonusDate: '2026-11-16',
      cloudBonus: 35,
      now: today,
    );
    expect(clampedMerge.bonus, 10);
    expect(settingsRepo.getEffectiveDailyAiLimit(isPremium: false, now: today), 15);
  });
}

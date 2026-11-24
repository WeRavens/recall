import 'dart:convert';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/services/groq_service.dart';
import 'package:recall/core/services/premium_service.dart';
import 'package:recall/core/services/security_integrity_service.dart';
import 'package:recall/features/inbox/data/inbox_repository.dart';
import 'package:recall/features/league/data/league_repository.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/statistics/data/statistics_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SecurityIntegrityService & Tamper Protection', () {
    test('rejects Lucky Patcher & Freedom forged Google Play receipts', () {
      const validToken = 'abcdefghijklmnop1234567890abcdef';

      final forgedOrderIdReceipt = jsonEncode({
        'orderId': '12999763169054705758.1234567890123456',
        'packageName': 'com.recall.app.recall',
        'productId': 'recall_pro_yearly',
        'purchaseToken': validToken,
        'purchaseState': 0,
      });

      expect(
        SecurityIntegrityService.isPurchaseReceiptAuthentic(
          productId: 'recall_pro_yearly',
          source: 'google_play',
          serverVerificationData: validToken,
          localVerificationData: forgedOrderIdReceipt,
        ),
        isFalse,
      );

      final wrongPackageReceipt = jsonEncode({
        'orderId': 'GPA.1234-5678-9012-34567',
        'packageName': 'com.hacker.clone',
        'productId': 'recall_pro_yearly',
        'purchaseToken': validToken,
        'purchaseState': 0,
      });

      expect(
        SecurityIntegrityService.isPurchaseReceiptAuthentic(
          productId: 'recall_pro_yearly',
          source: 'google_play',
          serverVerificationData: validToken,
          localVerificationData: wrongPackageReceipt,
        ),
        isFalse,
      );

      final shortTokenReceipt = jsonEncode({
        'orderId': 'GPA.1234-5678-9012-34567',
        'packageName': 'com.recall.app.recall',
        'productId': 'recall_pro_yearly',
        'purchaseToken': 'fake_short',
        'purchaseState': 0,
      });

      expect(
        SecurityIntegrityService.isPurchaseReceiptAuthentic(
          productId: 'recall_pro_yearly',
          source: 'google_play',
          serverVerificationData: 'fake_short',
          localVerificationData: shortTokenReceipt,
        ),
        isFalse,
      );

      final authenticReceipt = jsonEncode({
        'orderId': 'GPA.3312-9988-1122-44556',
        'packageName': 'com.recall.app.recall',
        'productId': 'recall_pro_yearly',
        'purchaseToken': validToken,
        'purchaseState': 0,
      });

      expect(
        SecurityIntegrityService.isPurchaseReceiptAuthentic(
          productId: 'recall_pro_yearly',
          source: 'google_play',
          serverVerificationData: validToken,
          localVerificationData: authenticReceipt,
        ),
        isTrue,
      );
    });

    test('SettingsRepository detects root XML tampering of AI quota', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);

      final today = DateTime(2026, 11, 13, 12, 0);
      await settingsRepo.incrementAiUsage(today);
      await settingsRepo.incrementAiUsage(today);
      expect(settingsRepo.getAiUsedToday(today), 2);
      expect(settingsRepo.getRemainingAiQuota(isPremium: false, now: today), 3);

      // Simulate rooted user resetting ai_quota_used_today back to 0 in XML
      await prefs.setInt('ai_quota_used_today', 0);

      // Integrity verification catches tampering and locks quota for today
      expect(settingsRepo.getAiUsedToday(today), 999999);
      expect(settingsRepo.canUseAi(isPremium: false, now: today), isFalse);
    });

    test('PremiumService rejects forged is_premium_user flag in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        'is_premium_user': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final premiumService = PremiumService(prefs);

      // Unsigned/forged flag must be rejected and cleared
      expect(premiumService.getCachedPremiumStatus('user_123'), isFalse);
      expect(prefs.getBool('is_premium_user'), isFalse);

      // Properly signed cache bound to user_123 is accepted
      await premiumService.setCachedPremiumStatus('user_123', true);
      expect(premiumService.getCachedPremiumStatus('user_123'), isTrue);
      // Cannot be transferred to a different UID
      expect(premiumService.getCachedPremiumStatus('user_999'), isFalse);
    });

    test('Rewarded AI quota bonus is date-bound, HMAC-protected, and expires next day', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);

      final day1 = DateTime(2026, 11, 14, 9, 0);
      final day2 = DateTime(2026, 11, 15, 0, 5);

      // Before rewarded ad, Free user has regular daily quota (5/day)
      expect(settingsRepo.getRewardedAiBonusToday(day1), 0);
      expect(
        settingsRepo.getRemainingAiQuota(isPremium: false, now: day1),
        5,
      );

      // Grant +5 AI quota via rewarded ad on day1
      await settingsRepo.grantRewardedAiQuota(now: day1);
      expect(settingsRepo.getRewardedAiBonusToday(day1), 5);
      expect(
        settingsRepo.getRemainingAiQuota(isPremium: false, now: day1),
        10,
      );

      // Stackable on same day (+5 again -> 10 bonus, 15 total)
      expect(settingsRepo.canClaimRewardedAiQuota(day1), isTrue);
      await settingsRepo.grantRewardedAiQuota(now: day1);
      expect(settingsRepo.getRewardedAiBonusToday(day1), 10);
      expect(
        settingsRepo.getRemainingAiQuota(isPremium: false, now: day1),
        15,
      );
      expect(settingsRepo.canClaimRewardedAiQuota(day1), isFalse);

      // 3rd rewarded ad on the same day stays capped at +10 bonus (15 total max)
      await settingsRepo.grantRewardedAiQuota(now: day1);
      expect(settingsRepo.getRewardedAiBonusToday(day1), 10);
      expect(
        settingsRepo.getRemainingAiQuota(isPremium: false, now: day1),
        15,
      );

      // Forged signature rejects bonus
      await prefs.setString('ai_bonus_sig', 'forged_sig');
      expect(settingsRepo.getRewardedAiBonusToday(day1), 0);
      expect(
        settingsRepo.getRemainingAiQuota(isPremium: false, now: day1),
        5,
      );

      // Valid bonus expires when date changes to day2
      await settingsRepo.grantRewardedAiQuota(now: day1);
      expect(settingsRepo.getRewardedAiBonusToday(day1), 5);
      expect(settingsRepo.getRewardedAiBonusToday(day2), 0);
      expect(
        settingsRepo.getRemainingAiQuota(isPremium: false, now: day2),
        5,
      );
    });

    test('Streak Freeze consumes 1 freeze for missed yesterday and preserves streak', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);
      final statsRepo = StatisticsRepository(db, settingsRepo: settingsRepo);

      final created = DateTime(2026, 11, 10, 8, 0);
      await db.into(db.decks).insert(
        DecksCompanion.insert(
          id: 'd1',
          name: 'Test Deck',
          createdAt: created,
          updatedAt: created,
        ),
      );
      await db.into(db.flashcards).insert(
        FlashcardsCompanion.insert(
          id: 'c1',
          deckId: 'd1',
          front: 'Front',
          back: 'Back',
          createdAt: created,
          updatedAt: created,
          nextReviewAt: created,
        ),
      );
      await db.into(db.reviewLogs).insert(
        ReviewLogsCompanion.insert(
          id: 'r_nov12',
          flashcardId: 'c1',
          reviewedAt: DateTime(2026, 11, 12, 10, 0),
          rating: 2,
          previousIntervalDays: 0,
          nextIntervalDays: 1,
          previousEaseFactor: 2.5,
          nextEaseFactor: 2.5,
        ),
      );

      // Check on Nov 14 afternoon after missing Nov 13: auto-consumes 1 freeze (2 -> 1)
      final nov14Afternoon = DateTime(2026, 11, 14, 15, 0);
      final beforeStudy = await statsRepo.getSummary(currentTime: nov14Afternoon);
      expect(beforeStudy.streakFreezesAvailable, 1);
      expect(beforeStudy.isStreakFrozenToday, isTrue);
      expect(beforeStudy.currentStreak, 1);
      expect(settingsRepo.getFrozenDates(), contains('2026-11-13'));

      // Calling getSummary again same day must not consume a second freeze
      final repeatCheck = await statsRepo.getSummary(
        currentTime: DateTime(2026, 11, 14, 15, 30),
      );
      expect(repeatCheck.streakFreezesAvailable, 1);

      // User studies on Nov 14: streak bridges frozen Nov 13 -> Nov 12 + Nov 14 = 2
      await db.into(db.reviewLogs).insert(
        ReviewLogsCompanion.insert(
          id: 'r_nov14',
          flashcardId: 'c1',
          reviewedAt: DateTime(2026, 11, 14, 16, 0),
          rating: 3,
          previousIntervalDays: 1,
          nextIntervalDays: 3,
          previousEaseFactor: 2.5,
          nextEaseFactor: 2.6,
        ),
      );
      final afterStudy = await statsRepo.getSummary(
        currentTime: DateTime(2026, 11, 14, 16, 30),
      );
      expect(afterStudy.currentStreak, 2);
      expect(afterStudy.longestStreak, 2);
      expect(afterStudy.streakFreezesAvailable, 1);
    });

    test('EXP wallet exchanges 500 XP for Streak Freeze up to cap 5 and detects tampering', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);

      final created = DateTime(2026, 11, 10, 8, 0);
      await db.into(db.decks).insert(
        DecksCompanion.insert(
          id: 'd1',
          name: 'XP Deck',
          createdAt: created,
          updatedAt: created,
        ),
      );
      await db.into(db.flashcards).insert(
        FlashcardsCompanion.insert(
          id: 'c1',
          deckId: 'd1',
          front: 'Q',
          back: 'A',
          createdAt: created,
          updatedAt: created,
          nextReviewAt: created,
        ),
      );
      // Historical XP: rating 3 (+20) + rating 2 (+15) = 35 XP
      await db.into(db.reviewLogs).insert(
        ReviewLogsCompanion.insert(
          id: 'r1',
          flashcardId: 'c1',
          reviewedAt: DateTime(2026, 11, 14, 9, 0),
          rating: 3,
          previousIntervalDays: 0,
          nextIntervalDays: 4,
          previousEaseFactor: 2.5,
          nextEaseFactor: 2.6,
        ),
      );
      await db.into(db.reviewLogs).insert(
        ReviewLogsCompanion.insert(
          id: 'r2',
          flashcardId: 'c1',
          reviewedAt: DateTime(2026, 11, 14, 9, 5),
          rating: 2,
          previousIntervalDays: 0,
          nextIntervalDays: 1,
          previousEaseFactor: 2.5,
          nextEaseFactor: 2.5,
        ),
      );

      await settingsRepo.addBonusXp(965);
      expect(await settingsRepo.getAvailableXp(), 1000);
      expect(settingsRepo.getStreakFreezes(), 2);

      final buy1 = await settingsRepo.buyStreakFreezeWithXp();
      expect(buy1.ok, isTrue);
      expect(buy1.remainingXp, 500);
      expect(buy1.freezes, 3);

      final buy2 = await settingsRepo.buyStreakFreezeWithXp();
      expect(buy2.ok, isTrue);
      expect(buy2.remainingXp, 0);
      expect(buy2.freezes, 4);

      // Insufficient XP rejected
      final buyInsufficient = await settingsRepo.buyStreakFreezeWithXp();
      expect(buyInsufficient.ok, isFalse);
      expect(buyInsufficient.freezes, 4);

      // Buy up to maxStreakFreezes (5)
      await settingsRepo.addBonusXp(1500);
      final buy3 = await settingsRepo.buyStreakFreezeWithXp();
      expect(buy3.ok, isTrue);
      expect(buy3.freezes, SettingsRepository.maxStreakFreezes);
      expect(buy3.remainingXp, 1000);

      // Cannot exceed cap of 5
      final buyOverCap = await settingsRepo.buyStreakFreezeWithXp();
      expect(buyOverCap.ok, isFalse);
      expect(buyOverCap.freezes, 5);
      expect(await settingsRepo.getAvailableXp(), 1000);

      // Root XML tampering resets bonus XP and clamps freezes to <= 2
      await prefs.setInt('user_bonus_xp', 99999);
      expect(settingsRepo.getBonusXp(), 0);
      expect(settingsRepo.getStreakFreezes(), 2);
    });

    test('Anti-cheat filters low-effort and personal household cards silently', () {
      expect(SettingsRepository.isLowEffortCard('yes', 'yes'), isTrue);
      expect(SettingsRepository.isLowEffortCard('a', 'b'), isTrue);
      expect(SettingsRepository.isLowEffortCard('aaaa', 'bbbb'), isTrue);
      expect(SettingsRepository.isLowEffortCard('asdf', 'test'), isTrue);
      expect(
        SettingsRepository.isLowEffortCard(
          '(bahasa jepang: pengenalan diri)',
          'ini adalah cara memperkenalkan diri menggunakan bahasa jepang',
        ),
        isFalse,
      );
      expect(SettingsRepository.isLowEffortCard('犬', 'anjing'), isFalse);

      expect(
        SettingsRepository.isPersonalOrTrivialCard(
          'dimana letak kunci kamar?',
          'dibawah karpet lantai',
        ),
        isTrue,
      );
      expect(
        SettingsRepository.isPersonalOrTrivialCard(
          'Apa fungsi mitokondria pada sel?',
          'Organel penghasil energi ATP melalui respirasi seluler',
        ),
        isFalse,
      );
    });

    test('Weekly prep points enforce daily Cram cap (150) and weekly cap (500)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);

      final wed = DateTime(2026, 11, 11, 14, 0);
      final added1 = await settingsRepo.addWeeklyPrepPoints(
        100,
        isCram: true,
        now: wed,
      );
      final added2 = await settingsRepo.addWeeklyPrepPoints(
        100,
        isCram: true,
        now: wed,
      );
      expect(added1, 100);
      expect(added2, 50); // capped at 150/day for Cram
      expect(settingsRepo.getDailyCramLeaguePoints(wed), 150);
      expect(settingsRepo.getWeeklyPrepPoints(wed), 150);

      // Regular SRS prep can continue up to weekly cap 500
      final addedSrs = await settingsRepo.addWeeklyPrepPoints(400, now: wed);
      expect(addedSrs, 350);
      expect(settingsRepo.getWeeklyPrepPoints(wed), 500);
    });

    test('InboxRepository seeds official developer letter and prevents double reward claim', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);
      final inboxRepo = InboxRepository(prefs, settingsRepo);

      final messages = inboxRepo.getMessages();
      expect(messages.length, greaterThanOrEqualTo(2));
      expect(inboxRepo.getUnreadCount(), greaterThanOrEqualTo(2));

      final devMsg = messages.firstWhere((m) => m.id == 'welcome_dev_v1');
      expect(devMsg.category, 'developer');
      expect(devMsg.hasUnclaimedReward, isTrue);

      final claim1 = await inboxRepo.claimReward('welcome_dev_v1');
      expect(claim1.ok, isTrue);
      expect(await settingsRepo.getAvailableXp(), 100);

      final claim2 = await inboxRepo.claimReward('welcome_dev_v1');
      expect(claim2.ok, isFalse);
      expect(await settingsRepo.getAvailableXp(), 100);
    });

    test('LeagueRepository enforces weekly phases, spectator/registration lock, persistent exam, dynamic bots, and adaptive bot ceiling', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settingsRepo = SettingsRepository(db, prefs);
      final inboxRepo = InboxRepository(prefs, settingsRepo);
      final leagueRepo = LeagueRepository(db, prefs, settingsRepo, inboxRepo);

      // Phase checks: Wed -> prep, Sat -> examOpen, Sun 15:20 -> examOpen,
      // Sun 15:35 -> examClosedWaiting, Sun 15:55 -> standingsBlurred, Sun 16:00 -> resultsAnnounced
      expect(
        leagueRepo.getCurrentPhase(DateTime(2026, 11, 11, 12, 0)),
        LeaguePhase.registrationAndPrep,
      );
      expect(
        leagueRepo.getCurrentPhase(DateTime(2026, 11, 14, 10, 0)),
        LeaguePhase.examOpen,
      );
      expect(
        leagueRepo.getCurrentPhase(DateTime(2026, 11, 15, 15, 20)),
        LeaguePhase.examOpen,
      );
      expect(
        leagueRepo.getCurrentPhase(DateTime(2026, 11, 15, 15, 35)),
        LeaguePhase.examClosedWaiting,
      );
      expect(
        leagueRepo.getCurrentPhase(DateTime(2026, 11, 15, 15, 55)),
        LeaguePhase.standingsBlurred,
      );
      expect(
        leagueRepo.getCurrentPhase(DateTime(2026, 11, 15, 16, 0)),
        LeaguePhase.resultsAnnounced,
      );

      // Create 5 subjects with 4 valid cards each + 1 personal card + 1 spam card
      final created = DateTime(2026, 11, 10, 8, 0);
      const deckNames = ['Bahasa', 'Coding', 'Kedokteran', 'Fisika', 'Biologi'];
      for (var d = 0; d < deckNames.length; d++) {
        final deckId = 'deck_$d';
        await db.into(db.decks).insert(
          DecksCompanion.insert(
            id: deckId,
            name: deckNames[d],
            createdAt: created,
            updatedAt: created,
          ),
        );
        for (var c = 0; c < 4; c++) {
          final repCount = (c % 3 == 0) ? 5 : (c % 3);
          await db.into(db.flashcards).insert(
            FlashcardsCompanion.insert(
              id: 'card_${d}_$c',
              deckId: deckId,
              front: 'Konsep ${deckNames[d]} nomor $c dalam materi umum',
              back: 'Penjelasan materi ${deckNames[d]} nomor $c yang lengkap',
              createdAt: created,
              updatedAt: created,
              nextReviewAt: created,
              lastReviewAt: Value(created),
              repetitionCount: Value(repCount),
            ),
          );
        }
      }
      await db.into(db.flashcards).insert(
        FlashcardsCompanion.insert(
          id: 'card_personal',
          deckId: 'deck_0',
          front: 'dimana letak kunci kamar?',
          back: 'dibawah karpet lantai',
          createdAt: created,
          updatedAt: created,
          nextReviewAt: created,
          lastReviewAt: Value(created),
          repetitionCount: const Value(2),
        ),
      );
      await db.into(db.flashcards).insert(
        FlashcardsCompanion.insert(
          id: 'card_spam',
          deckId: 'deck_1',
          front: 'yes',
          back: 'yes',
          createdAt: created,
          updatedAt: created,
          nextReviewAt: created,
          lastReviewAt: Value(created),
          repetitionCount: const Value(2),
        ),
      );
      // Unreviewed cards and cards created on Saturday must be excluded
      await db.into(db.flashcards).insert(
        FlashcardsCompanion.insert(
          id: 'card_unreviewed',
          deckId: 'deck_2',
          front: 'Definisi homeostasis cairan tubuh manusia lengkap',
          back: 'Mekanisme menjaga keseimbangan lingkungan internal tubuh',
          createdAt: created,
          updatedAt: created,
          nextReviewAt: created,
          repetitionCount: const Value(0),
        ),
      );
      final satNoon = DateTime(2026, 11, 14, 12, 0);
      await db.into(db.flashcards).insert(
        FlashcardsCompanion.insert(
          id: 'card_saturday_new',
          deckId: 'deck_3',
          front: 'Hukum kedua termodinamika entropi sistem tertutup',
          back: 'Entropi total sistem terisolasi tidak pernah berkurang',
          createdAt: satNoon,
          updatedAt: satNoon,
          nextReviewAt: satNoon,
          lastReviewAt: Value(satNoon),
          repetitionCount: const Value(3),
        ),
      );

      final candidates = await leagueRepo.getProportionalCandidateCards(
        targetCount: 20,
        now: satNoon,
      );
      expect(candidates.length, 20);
      final perDeck = <String, int>{};
      for (final item in candidates) {
        final name = item['deckName']!;
        perDeck[name] = (perDeck[name] ?? 0) + 1;
        expect(item['cardId'], isNot('card_personal'));
        expect(item['cardId'], isNot('card_spam'));
        expect(item['cardId'], isNot('card_unreviewed'));
        expect(item['cardId'], isNot('card_saturday_new'));
      }
      for (final name in deckNames) {
        expect(perDeck[name], 4);
      }

      // Online-only league exam refuses offline generation
      final offlineExam = await GroqService.generateWeeklyLeagueExam(
        candidateCards: candidates,
        forceOffline: true,
        requireOnlineApi: true,
      );
      expect(offlineExam, isEmpty);

      // Persistent questions & progress save/restore
      const sampleQuestions = [
        LeagueExamQuestion(
          number: 1,
          deckName: 'Coding',
          question: 'Jelaskan konsep state management!',
          referenceFront: 'State management',
          referenceBack: 'Mengelola state UI secara terstruktur',
        ),
      ];
      await leagueRepo.saveExamQuestions(sampleQuestions, satNoon);
      final restoredQ = leagueRepo.getSavedExamQuestions(satNoon);
      expect(restoredQ.length, 1);
      expect(restoredQ.first.question, 'Jelaskan konsep state management!');

      await leagueRepo.saveExamProgress(
        currentIndex: 0,
        secondsLeft: 42,
        answers: ['Draft jawaban'],
        now: satNoon,
      );
      final restoredProg = leagueRepo.getSavedExamProgress(satNoon);
      expect(restoredProg, isNotNull);
      expect(restoredProg!.secondsLeft, 42);
      expect(restoredProg.answers.first, 'Draft jawaban');

      // Spectator mode: currentUser is absent until registered
      final spectatorStandings = await leagueRepo.getWeeklyStandings(now: satNoon);
      expect(spectatorStandings.where((p) => p.isCurrentUser), isEmpty);

      // Registered before exam: user appears with hasCompletedExam = false and examPoints = 0
      await leagueRepo.setJoinedThisWeek(true, satNoon);
      final preExamStandings = await leagueRepo.getWeeklyStandings(now: satNoon);
      final mePreExam = preExamStandings.firstWhere((p) => p.isCurrentUser);
      expect(mePreExam.hasCompletedExam, isFalse);
      expect(mePreExam.examPoints, 0);

      // Dynamic bot slot reduction: 1 currentUser + 4 extra humans = 5 humans + 15 bots = 20
      final sunMorning = DateTime(2026, 11, 15, 10, 0);
      final extraHumans = [
        for (var i = 0; i < 4; i++)
          LeagueParticipant(
            id: 'human_$i',
            name: 'Peserta Asli $i',
            bio: 'Aktif belajar',
            avatarIndex: i % 6,
            tierName: 'Emas',
            streakDays: 5,
            masteredCards: 80,
            prepPoints: 200,
            examPoints: 300,
            isCurrentUser: false,
            isBot: false,
            hasCompletedExam: true,
          ),
      ];
      // Total score of all humans = 500 (< 1200 threshold) -> bots stay above 500
      final lowHumanStandings = await leagueRepo.getWeeklyStandings(
        now: sunMorning,
        extraHumanParticipants: extraHumans,
      );
      expect(lowHumanStandings.length, 20);
      expect(lowHumanStandings.where((p) => !p.isBot).length, 5);
      expect(lowHumanStandings.where((p) => p.isBot).length, 15);

      // Before Sunday 16:00, standings are shuffled (not sorted descending by score)
      final isSortedDescBefore16 = Iterable.generate(
        lowHumanStandings.length - 1,
        (i) =>
            lowHumanStandings[i].totalScore >=
            lowHumanStandings[i + 1].totalScore,
      ).every((ok) => ok);
      expect(isSortedDescBefore16, isFalse);

      // Adaptive Bot Ceiling: if human scores >= 1200 (e.g. 1500), top human wins #1 at 16:00
      await leagueRepo.saveExamScoreThisWeek(1500, const [], sunMorning);
      expect(leagueRepo.consumeRecentEvaluationFlag(sunMorning), isTrue);
      expect(leagueRepo.consumeRecentEvaluationFlag(sunMorning), isFalse);

      final highHumanStandingsBefore16 = await leagueRepo.getWeeklyStandings(
        now: sunMorning,
        extraHumanParticipants: extraHumans,
      );
      for (final bot in highHumanStandingsBefore16.where((p) => p.isBot)) {
        expect(bot.totalScore, lessThanOrEqualTo(1465));
      }

      // At Sunday 16:00+ (resultsAnnounced), standings are sorted by score and top human is #1
      final sunRevealed = DateTime(2026, 11, 15, 16, 5);
      final highHumanStandings = await leagueRepo.getWeeklyStandings(
        now: sunRevealed,
        extraHumanParticipants: extraHumans,
      );
      expect(highHumanStandings.first.isCurrentUser, isTrue);
      expect(highHumanStandings.first.totalScore, 1500);
      for (final bot in highHumanStandings.where((p) => p.isBot)) {
        expect(bot.totalScore, lessThanOrEqualTo(1465));
      }
    });

    test(
      'LeagueRepository isolates accounts on logout and restores joined state, scores, profile, and candidate cards after clearing app data',
      () async {
        final cloudStore = <String, Map<String, Map<String, dynamic>>>{};
        String? currentUid = 'user_A';

        Future<Map<String, dynamic>?> fetchCloud(
          String uid,
          String week,
        ) async {
          final data = cloudStore[uid]?[week];
          return data == null ? null : Map<String, dynamic>.from(data);
        }

        Future<void> saveCloud(
          String uid,
          String week,
          Map<String, dynamic> data,
        ) async {
          cloudStore.putIfAbsent(uid, () => {})[week] = Map<String, dynamic>.from(
            data,
          );
        }

        SharedPreferences.setMockInitialValues({});
        final prefs1 = await SharedPreferences.getInstance();
        final db1 = AppDatabase(NativeDatabase.memory());
        addTearDown(db1.close);

        final settings1 = SettingsRepository(
          db1,
          prefs1,
          uidProvider: () => currentUid,
        );
        final inbox1 = InboxRepository(prefs1, settings1);
        final league1 = LeagueRepository(
          db1,
          prefs1,
          settings1,
          inbox1,
          uidProvider: () => currentUid,
          requireAccount: true,
          cloudFetchLeagueDoc: fetchCloud,
          cloudSaveLeagueDoc: saveCloud,
        );

        final created = DateTime(2026, 11, 10, 8, 0);
        await db1.into(db1.decks).insert(
          DecksCompanion.insert(
            id: 'bio_deck',
            name: 'Biologi',
            createdAt: created,
            updatedAt: created,
          ),
        );
        for (var i = 0; i < 6; i++) {
          await db1.into(db1.flashcards).insert(
            FlashcardsCompanion.insert(
              id: 'bio_c_$i',
              deckId: 'bio_deck',
              front: 'Struktur sel bagian ke-$i dalam anatomi',
              back: 'Fungsi dan mekanisme bagian ke-$i secara lengkap',
              createdAt: created,
              updatedAt: created,
              nextReviewAt: created,
              lastReviewAt: Value(created),
              repetitionCount: Value((i % 3 == 0) ? 5 : (i % 3)),
            ),
          );
        }

        final satMorning = DateTime(2026, 11, 14, 9, 0);
        await settings1.setProfileDisplayName('User A Champion');
        await settings1.setProfileBio('Suka Kuis');
        await settings1.setProfileAvatarIndex(3);
        await settings1.addWeeklyPrepPoints(180, now: satMorning);
        await league1.setJoinedThisWeek(true, satMorning);
        // Allow unawaited pushLeagueStateToCloud microtask/future to settle
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(league1.isJoinedThisWeek(satMorning), isTrue);

        // Logout: immediately becomes Spectator without needing app restart
        currentUid = null;
        expect(league1.isJoinedThisWeek(satMorning), isFalse);
        final loggedOutStandings = await league1.getWeeklyStandings(
          now: satMorning,
        );
        expect(loggedOutStandings.where((p) => p.isCurrentUser), isEmpty);

        // Login as User B: isolated from User A
        currentUid = 'user_B';
        expect(league1.isJoinedThisWeek(satMorning), isFalse);

        // Simulate Clear App Data (empty SharedPreferences + empty local SQLite) and login back as User A
        SharedPreferences.setMockInitialValues({});
        final prefs2 = await SharedPreferences.getInstance();
        final db2 = AppDatabase(NativeDatabase.memory());
        addTearDown(db2.close);

        currentUid = 'user_A';
        final settings2 = SettingsRepository(
          db2,
          prefs2,
          uidProvider: () => currentUid,
        );
        final inbox2 = InboxRepository(prefs2, settings2);
        final league2 = LeagueRepository(
          db2,
          prefs2,
          settings2,
          inbox2,
          uidProvider: () => currentUid,
          requireAccount: true,
          cloudFetchLeagueDoc: fetchCloud,
          cloudSaveLeagueDoc: saveCloud,
        );

        await league2.syncLeagueStateFromCloud(satMorning);
        expect(league2.isJoinedThisWeek(satMorning), isTrue);
        expect(settings2.getWeeklyPrepPoints(satMorning), 180);
        expect(settings2.getProfileDisplayName(), 'User A Champion');
        expect(settings2.getProfileBio(), 'Suka Kuis');
        expect(settings2.getProfileAvatarIndex(), 3);

        // Even with 0 local cards in db2, candidate snapshot is restored for exam readiness
        final restoredReadiness = await league2.getMaterialReadiness(satMorning);
        expect(restoredReadiness.eligibleCardCount, 6);
        expect(restoredReadiness.deckNames, ['Biologi']);

        // Save questions & partial exam progress, then complete exam and verify temp cloud/local cleanup
        await league2.saveExamQuestions(
          const [
            LeagueExamQuestion(
              number: 1,
              deckName: 'Biologi',
              question: 'Jelaskan struktur membran sel!',
              referenceFront: 'Membran sel',
              referenceBack: 'Fosfolipid bilayer selektif permeabel',
            ),
          ],
          satMorning,
        );
        await league2.saveExamProgress(
          currentIndex: 0,
          secondsLeft: 35,
          answers: ['Draft'],
          now: satMorning,
        );
        await league2.saveExamScoreThisWeek(1420, const [], satMorning);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final weekKey = SettingsRepository.isoWeekKey(satMorning);
        final cloudDocAfterDone = cloudStore['user_A']?[weekKey];
        expect(cloudDocAfterDone, isNotNull);
        expect(cloudDocAfterDone!['examCompleted'], isTrue);
        expect(cloudDocAfterDone['examScore'], 1420);
        expect(cloudDocAfterDone['examQuestionsJson'], '');
        expect(cloudDocAfterDone['examStateJson'], '');
        expect(cloudDocAfterDone['candidateCardsJson'], '');
        expect(
          prefs2.getString('league_exam_questions_${weekKey}_user_A'),
          isNull,
        );
        expect(
          prefs2.getString('league_candidate_cards_${weekKey}_user_A'),
          isNull,
        );

        SharedPreferences.setMockInitialValues({});
        final prefs3 = await SharedPreferences.getInstance();
        final db3 = AppDatabase(NativeDatabase.memory());
        addTearDown(db3.close);
        final settings3 = SettingsRepository(
          db3,
          prefs3,
          uidProvider: () => currentUid,
        );
        final inbox3 = InboxRepository(prefs3, settings3);
        final league3 = LeagueRepository(
          db3,
          prefs3,
          settings3,
          inbox3,
          uidProvider: () => currentUid,
          requireAccount: true,
          cloudFetchLeagueDoc: fetchCloud,
          cloudSaveLeagueDoc: saveCloud,
        );

        await league3.syncLeagueStateFromCloud(satMorning);
        expect(league3.isJoinedThisWeek(satMorning), isTrue);
        expect(league3.hasCompletedExamThisWeek(satMorning), isTrue);
        expect(league3.getExamScoreThisWeek(satMorning), 1420);
      },
    );
  });
}

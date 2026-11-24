import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/auth_service.dart';
import 'package:recall/core/services/premium_service.dart';
import 'package:recall/core/services/security_integrity_service.dart';
import 'package:recall/features/dashboard/presentation/dashboard_screen.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/settings/presentation/premium_upgrade_dialog.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:recall/features/statistics/data/statistics_repository.dart';
import 'package:recall/features/statistics/domain/forgetting_curve_model.dart';
import 'package:recall/features/statistics/presentation/forgetting_curve_card.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Pro Subscription Expiry & Integrity', () {
    test('Cached Pro respects expiry timestamp and rejects tampered expiry', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final premiumService = PremiumService(prefs);

      final t0 = DateTime(2026, 11, 1, 10, 0);
      final expires = t0.add(const Duration(days: 34));

      await premiumService.setCachedPremiumStatus(
        'user_pro',
        true,
        expiresAt: expires,
      );

      // Active before expiry
      expect(
        premiumService.getCachedPremiumStatus('user_pro', now: t0),
        isTrue,
      );
      // Expired after expiry timestamp
      expect(
        premiumService.getCachedPremiumStatus(
          'user_pro',
          now: expires.add(const Duration(minutes: 1)),
        ),
        isFalse,
      );

      // Tampering with expiry ms in SharedPreferences invalidates HMAC signature
      await prefs.setInt(
        'is_premium_expires_ms',
        expires.add(const Duration(days: 365)).millisecondsSinceEpoch,
      );
      expect(
        premiumService.getCachedPremiumStatus('user_pro', now: t0),
        isFalse,
      );
      expect(prefs.getBool('is_premium_user'), isFalse);
    });

    test('Rejects expired Google Play subscription receipt based on purchaseTime', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final premiumService = PremiumService(prefs);

      final now = DateTime(2026, 11, 17, 10, 0);
      // Monthly purchase from 40 days ago (past 31d + 3d grace)
      final oldPurchaseTime = now.subtract(const Duration(days: 40));
      final oldReceiptJson = jsonEncode({
        'packageName': 'com.recall.app.recall',
        'productId': 'recall_pro_monthly',
        'purchaseState': 0,
        'purchaseToken': 'abcdefghijklmnop_valid_token_123456',
        'orderId': 'GPA.1234-5678-9012-34567',
        'purchaseTime': oldPurchaseTime.millisecondsSinceEpoch,
      });

      final activated = await premiumService.verifyAndActivatePlayPurchase(
        userId: 'user_1',
        userEmail: 'u@example.com',
        productId: 'recall_pro_monthly',
        source: 'google_play',
        serverVerificationData: 'abcdefghijklmnop_valid_token_123456',
        localVerificationData: oldReceiptJson,
        now: now,
      );
      expect(activated, isFalse);
      expect(premiumService.getCachedPremiumStatus('user_1', now: now), isFalse);
    });

    test('Backdating device clock offline cannot revive an expired subscription', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final premiumService = PremiumService(prefs);

      final t0 = DateTime(2026, 11, 1, 10, 0);
      final expires = t0.add(const Duration(days: 34));
      await premiumService.setCachedPremiumStatus(
        'user_clock',
        true,
        expiresAt: expires,
      );

      // Simulate the app having previously observed a timestamp past expiry
      final observedPastExpiryMs =
          expires.add(const Duration(days: 1)).millisecondsSinceEpoch;
      await prefs.setInt('premium_max_clock_ms', observedPastExpiryMs);
      await prefs.setString(
        'premium_max_clock_sig',
        SecurityIntegrityService.signPremiumCache(
          userId: 'clock:$observedPastExpiryMs',
          isPremium: true,
        ),
      );

      // User backdates device clock back to t0 while offline: still rejected
      expect(
        premiumService.getCachedPremiumStatus('user_clock', now: t0),
        isFalse,
      );
    });
  });

  group('Pro Unlimited Streak Freeze', () {
    test('Pro bridges multi-day gap without consuming Streak Freezes or EXP', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final settingsRepo = SettingsRepository(db, prefs);
      await settingsRepo.setStreakFreezes(1);

      final decksRepo = DecksRepository(db);
      final cardsRepo = FlashcardsRepository(db);
      final studyRepo = StudyRepository(db);

      final deck = await decksRepo.createDeck('Pro Streak Deck');
      final card = await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Q',
        back: 'A',
      );

      final fiveDaysAgo = DateTime(2026, 11, 12, 9, 0);
      final session = await studyRepo.startSession(deckId: deck.id);
      await db.into(db.reviewLogs).insert(
            ReviewLogsCompanion.insert(
              id: 'log_5d_ago',
              flashcardId: card.id,
              sessionId: Value(session.id),
              reviewedAt: fiveDaysAgo,
              rating: ReviewRating.good.index,
              previousIntervalDays: 0,
              nextIntervalDays: 3,
              previousEaseFactor: 2.5,
              nextEaseFactor: 2.5,
            ),
          );

      final now = DateTime(2026, 11, 17, 10, 0);

      // Free user with 1 freeze cannot bridge a 4-day missed gap
      final freeStatsRepo = StatisticsRepository(
        db,
        settingsRepo: settingsRepo,
        isPremium: () => false,
      );
      final freeSummary = await freeStatsRepo.getSummary(currentTime: now);
      expect(freeSummary.hasUnlimitedStreakFreeze, isFalse);
      expect(freeSummary.currentStreak, 0);

      // Pro user automatically bridges all missed days back to 5 days ago without losing freezes
      final proStatsRepo = StatisticsRepository(
        db,
        settingsRepo: settingsRepo,
        isPremium: () => true,
      );
      final proSummary = await proStatsRepo.getSummary(currentTime: now);
      expect(proSummary.hasUnlimitedStreakFreeze, isTrue);
      expect(proSummary.currentStreak, 1);
      expect(proSummary.streakFreezesAvailable, 1);
      expect(proSummary.isStreakFrozenToday, isTrue);
    });
  });

  group('Personal Forgetting Curve Analysis', () {
    test('Computes retention projection, at-risk cards, and personal calibration', () {
      final now = DateTime(2026, 11, 17, 12, 0);
      final cardHealthy = FlashcardEntry(
        id: 'c_healthy',
        deckId: 'd1',
        front: 'Healthy Card',
        back: 'A',
        createdAt: now.subtract(const Duration(days: 20)),
        updatedAt: now.subtract(const Duration(days: 1)),
        nextReviewAt: now.add(const Duration(days: 19)),
        lastReviewAt: now.subtract(const Duration(days: 1)),
        repetitionCount: 3,
        intervalDays: 20,
        easeFactor: 2.5,
        isSuspended: false,
        isArchived: false,
      );
      final cardAtRisk = FlashcardEntry(
        id: 'c_risk',
        deckId: 'd1',
        front: 'At Risk Card',
        back: 'B',
        createdAt: now.subtract(const Duration(days: 25)),
        updatedAt: now.subtract(const Duration(days: 20)),
        nextReviewAt: now.subtract(const Duration(days: 18)),
        lastReviewAt: now.subtract(const Duration(days: 20)),
        repetitionCount: 1,
        intervalDays: 2,
        easeFactor: 2.3,
        isSuspended: false,
        isArchived: false,
      );

      // 12 repeat reviews where user remembers 100% -> multiplier > 1.0
      final strongReviews = List<ReviewLogEntry>.generate(12, (i) {
        return ReviewLogEntry(
          id: 'r_strong_$i',
          flashcardId: 'c_healthy',
          sessionId: null,
          reviewedAt: now.subtract(Duration(days: 30 - i * 2)),
          rating: 2, // Good
          previousIntervalDays: 4,
          nextIntervalDays: 8,
          previousEaseFactor: 2.5,
          nextEaseFactor: 2.5,
        );
      });

      final analysis = ForgettingCurveAnalysis.analyze(
        activeCards: [cardHealthy, cardAtRisk],
        reviews: strongReviews,
        now: now,
      );

      expect(analysis.analyzedCardsCount, 2);
      expect(analysis.hasPersonalCalibration, isTrue);
      expect(analysis.personalStabilityMultiplier, greaterThan(1.0));
      expect(analysis.atRiskCount, 1);
      expect(analysis.weakestCards.first.id, 'c_risk');
      expect(analysis.projection30Days.length, 31);
      expect(
        analysis.projection30Days.first.personalRetention,
        greaterThan(analysis.projection30Days.last.personalRetention),
      );
      expect(analysis.intervalBuckets, isNotEmpty);

      // 12 repeat reviews where user frequently forgets (50% Again) -> multiplier < 1.0
      final weakReviews = List<ReviewLogEntry>.generate(12, (i) {
        return ReviewLogEntry(
          id: 'r_weak_$i',
          flashcardId: 'c_risk',
          sessionId: null,
          reviewedAt: now.subtract(Duration(days: 30 - i * 2)),
          rating: i.isEven ? 0 : 2,
          previousIntervalDays: 5,
          nextIntervalDays: i.isEven ? 1 : 8,
          previousEaseFactor: 2.5,
          nextEaseFactor: 2.3,
        );
      });

      final weakAnalysis = ForgettingCurveAnalysis.analyze(
        activeCards: [cardHealthy, cardAtRisk],
        reviews: weakReviews,
        now: now,
      );
      expect(weakAnalysis.hasPersonalCalibration, isTrue);
      expect(weakAnalysis.personalStabilityMultiplier, lessThan(1.0));
    });

    testWidgets('ForgettingCurveCard gates content for Free and displays data for Pro', (tester) async {
      final now = DateTime(2026, 11, 17, 12, 0);
      final analysis = ForgettingCurveAnalysis.analyze(
        activeCards: [
          FlashcardEntry(
            id: 'c1',
            deckId: 'd1',
            front: 'Mitosis',
            back: 'Cell division',
            createdAt: now.subtract(const Duration(days: 10)),
            updatedAt: now.subtract(const Duration(days: 5)),
            nextReviewAt: now.subtract(const Duration(days: 2)),
            lastReviewAt: now.subtract(const Duration(days: 5)),
            repetitionCount: 1,
            intervalDays: 3,
            easeFactor: 2.5,
            isSuspended: false,
            isArchived: false,
          ),
        ],
        reviews: const [],
        now: now,
      );

      // Free user sees locked prompt & upgrade CTA, not card details
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ForgettingCurveCard(
                analysis: analysis,
                isPremium: false,
                isDark: false,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Upgrade to Pro'), findsOneWidget);
      expect(find.text('Mitosis'), findsNothing);

      // Pro user sees full analysis & weakest card
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ForgettingCurveCard(
                analysis: analysis,
                isPremium: true,
                isDark: false,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Upgrade to Pro'), findsNothing);
      expect(find.text('Mitosis'), findsOneWidget);
      expect(find.text('30-Day Retention Forecast'), findsOneWidget);
    });
  });

  group('Email Verification Gate', () {
    test('AuthService.isUserVerified enforces email verification for password accounts', () {
      expect(AuthService.isUserVerified(null), isFalse);
      expect(
        AuthService.isUserVerified(
          _FakeUser(isAnonymous: true, emailVerified: true, providers: ['password']),
        ),
        isFalse,
      );
      expect(
        AuthService.isUserVerified(
          _FakeUser(isAnonymous: false, emailVerified: false, providers: ['password']),
        ),
        isFalse,
      );
      expect(
        AuthService.isUserVerified(
          _FakeUser(isAnonymous: false, emailVerified: true, providers: ['password']),
        ),
        isTrue,
      );
      expect(
        AuthService.isUserVerified(
          _FakeUser(isAnonymous: false, emailVerified: false, providers: ['google.com']),
        ),
        isTrue,
      );
    });
  });

  group('Dashboard Home Pro Badge', () {
    testWidgets('Shows premium PRO badge beside Recall only when Pro is active', (tester) async {
      final proContainer = ProviderContainer(
        overrides: [
          isPremiumProvider.overrideWith(_FixedPremiumNotifier.new),
          decksStreamProvider.overrideWith((ref) => Stream.value(<DeckWithCount>[])),
          statisticsProvider.overrideWith(
            (ref) async => const StatisticsSummary(
              totalActiveCards: 0,
              dueCardsCount: 0,
              reviewedTodayCount: 0,
              totalReviewsCount: 0,
              currentStreak: 3,
              longestStreak: 3,
              retentionRate: 90.0,
              ratingDistribution: {},
              last7Days: [],
              heatmapDays: [],
              hasUnlimitedStreakFreeze: true,
            ),
          ),
        ],
      );
      addTearDown(proContainer.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: proContainer,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Recall'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);
      expect(find.text('🧊∞'), findsOneWidget);
    });

    testWidgets('Uses 3:1 wide banner asset without cropping on wide screens and 21:9 on mobile portrait', (tester) async {
      final dummyDeck = DeckEntry(
        id: 'd1',
        name: 'Japanese',
        groupName: 'Umum',
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
        isArchived: false,
      );

      // 1. Wide landscape viewport (844 x 390) -> 3:1 wide asset
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final wideContainer = ProviderContainer(
        overrides: [
          decksStreamProvider.overrideWith(
            (ref) => Stream.value([
              DeckWithCount(deck: dummyDeck, totalCards: 10, dueCards: 5),
            ]),
          ),
          statisticsProvider.overrideWith(
            (ref) async => const StatisticsSummary(
              totalActiveCards: 10,
              dueCardsCount: 5,
              reviewedTodayCount: 2,
              totalReviewsCount: 10,
              currentStreak: 1,
              longestStreak: 1,
              retentionRate: 90.0,
              ratingDistribution: {},
              last7Days: [],
              heatmapDays: [],
            ),
          ),
        ],
      );
      addTearDown(wideContainer.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: wideContainer,
          child: MaterialApp(
            themeMode: ThemeMode.dark,
            darkTheme: ThemeData.dark(),
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      Container? findBannerContainer(String assetSuffix) {
        for (final el in tester.widgetList<Container>(find.byType(Container))) {
          final dec = el.decoration;
          if (dec is BoxDecoration && dec.image?.image is AssetImage) {
            final asset = (dec.image!.image as AssetImage).assetName;
            if (asset.endsWith(assetSuffix)) return el;
          }
        }
        return null;
      }

      final wideBanner = findBannerContainer('banner-malam-lebar.webp');
      expect(wideBanner, isNotNull);
      final wideSize = tester.getSize(find.byWidget(wideBanner!));
      expect(wideSize.width / wideSize.height, closeTo(3.0, 0.02));

      // 2. Mobile portrait viewport (390 x 844) -> 21:9 standard asset
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();

      final mobileBanner = findBannerContainer('banner-malam.webp');
      expect(mobileBanner, isNotNull);
      final mobileSize = tester.getSize(find.byWidget(mobileBanner!));
      expect(mobileSize.width / mobileSize.height, closeTo(21.0 / 9.0, 0.02));
    });

    test('Formats Pro expiry date and Lifetime label properly', () {
      final idL10n = AppLocalizations.forCode('id');
      final enL10n = AppLocalizations.forCode('en');

      expect(
        PremiumUpgradeDialog.formatExpiryLabel(null, idL10n),
        'Aktif Selamanya (Lifetime)',
      );
      expect(
        PremiumUpgradeDialog.formatExpiryLabel(null, enL10n),
        'Active Forever (Lifetime)',
      );

      final expiry = DateTime(2026, 12, 25, 12, 0);
      final formattedEn = PremiumUpgradeDialog.formatExpiryLabel(expiry, enL10n);
      expect(formattedEn, startsWith('Valid until '));
      expect(formattedEn, contains('2026'));
    });

    test('DecksRepository.renameGroup updates group names cleanly and keeps Umum protected', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final decksRepo = DecksRepository(db);

      await decksRepo.createDeck('Deck A', groupName: 'Anki Import');
      await decksRepo.createDeck('Deck B', groupName: 'Anki Import');
      await decksRepo.createDeck('Deck C', groupName: 'Umum');

      final renamed = await decksRepo.renameGroup('Anki Import', 'Japanese');
      expect(renamed, 'Japanese');

      // Default 'Umum' group cannot be renamed
      expect(await decksRepo.renameGroup('Umum', 'Custom'), isNull);

      final groups = await decksRepo.getAllGroups();
      expect(groups, containsAll(['Japanese', 'Umum']));
      expect(groups, isNot(contains('Anki Import')));
    });

    test('Import menu label uses concise Import wording across locales', () {
      expect(AppLocalizations.forCode('id').tr('lib_import_recall'), 'Impor');
      expect(AppLocalizations.forCode('en').tr('lib_import_recall'), 'Import');
    });
  });
}

class _FixedPremiumNotifier extends PremiumNotifier {
  @override
  bool build() => true;
}

class _FakeUserInfo implements UserInfo {
  @override
  final String providerId;

  _FakeUserInfo(this.providerId);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeUser implements User {
  @override
  final bool isAnonymous;

  @override
  final bool emailVerified;

  @override
  final List<UserInfo> providerData;

  _FakeUser({
    required this.isAnonymous,
    required this.emailVerified,
    required List<String> providers,
  }) : providerData = providers.map(_FakeUserInfo.new).toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

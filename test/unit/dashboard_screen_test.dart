import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/features/dashboard/presentation/dashboard_screen.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/statistics/data/statistics_repository.dart';

void main() {
  testWidgets('DashboardScreen renders with empty decks list', (
    WidgetTester tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        decksStreamProvider.overrideWith(
          (ref) => Stream.value(<DeckWithCount>[]),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Recall'), findsOneWidget);
    expect(find.text('Start building your knowledge!'), findsOneWidget);
  });

  testWidgets('DashboardScreen renders with 1 deck', (
    WidgetTester tester,
  ) async {
    final dummyDeck = DeckEntry(
      id: 'test-deck',
      name: 'Matematika',
      groupName: 'Umum',
      description: 'Deck Matematika',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isArchived: false,
    );

    final container = ProviderContainer(
      overrides: [
        decksStreamProvider.overrideWith(
          (ref) => Stream.value(<DeckWithCount>[
            DeckWithCount(deck: dummyDeck, totalCards: 5, dueCards: 2),
          ]),
        ),
        statisticsProvider.overrideWith(
          (ref) async => const StatisticsSummary(
            totalActiveCards: 5,
            dueCardsCount: 2,
            reviewedTodayCount: 0,
            totalReviewsCount: 0,
            currentStreak: 0,
            longestStreak: 0,
            retentionRate: 0.0,
            ratingDistribution: {},
            last7Days: [],
            heatmapDays: [],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Recall'), findsOneWidget);
    expect(find.text('Matematika'), findsOneWidget);
    expect(find.text('2 Kartu Tersisa'), findsOneWidget);
    expect(find.text('Total Kartu'), findsOneWidget);
    expect(find.text('Total Review'), findsNothing);
  });

  testWidgets(
    'DashboardScreen daily target adapts to 1 total card (shows 1/1 and SELESAI instead of 1/20)',
    (WidgetTester tester) async {
      final dummyDeck = DeckEntry(
        id: 'test-deck',
        name: 'HTML',
        groupName: 'Umum',
        description: 'Deck HTML',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isArchived: false,
      );

      const stats = StatisticsSummary(
        totalActiveCards: 1,
        dueCardsCount: 0,
        reviewedTodayCount: 1,
        totalReviewsCount: 1,
        currentStreak: 1,
        longestStreak: 1,
        retentionRate: 100.0,
        ratingDistribution: {2: 1},
        last7Days: [],
        heatmapDays: [],
      );

      final container = ProviderContainer(
        overrides: [
          decksStreamProvider.overrideWith(
            (ref) => Stream.value(<DeckWithCount>[
              DeckWithCount(deck: dummyDeck, totalCards: 1, dueCards: 0),
            ]),
          ),
          statisticsProvider.overrideWith((ref) => Future.value(stats)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Target tercapai: Menampilkan SELESAI dengan ikon checkmark dan 100% Dikuasai pada deck
      expect(find.text('SELESAI'), findsOneWidget);
      expect(find.text('100% Dikuasai'), findsOneWidget);
      // Must show Hari Ini: 1/1 in RichText (not 1/20)
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText && widget.text.toPlainText().contains('1/1'),
        ),
        findsOneWidget,
      );
    },
  );
}

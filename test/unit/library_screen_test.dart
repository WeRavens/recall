import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/decks/presentation/library_screen.dart';

void main() {
  testWidgets(
    'LibraryScreen toggles between 2-column Grid and 1-column List view',
    (WidgetTester tester) async {
      final dummyDeck = DeckEntry(
        id: 'deck-1',
        name: 'Bahasa Jepang N5',
        groupName: 'Umum',
        description: 'Kosakata dasar',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isArchived: false,
      );

      final container = ProviderContainer(
        overrides: [
          decksStreamProvider.overrideWith(
            (ref) => Stream.value(<DeckWithCount>[
              DeckWithCount(deck: dummyDeck, totalCards: 20, dueCards: 5),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LibraryScreen()),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Decks'), findsOneWidget);
      expect(find.text('Bahasa Jepang N5'), findsOneWidget);

      // Initial mode is Grid View
      expect(find.byType(GridView), findsOneWidget);
      expect(find.byIcon(Icons.view_agenda_outlined), findsOneWidget);
      expect(find.text('5 Due'), findsWidgets);
      expect(find.text('20 cards'), findsOneWidget);
      expect(find.text('1'), findsNothing);

      // Tap layout switcher to switch to List View
      await tester.tap(find.byIcon(Icons.view_agenda_outlined));
      await tester.pumpAndSettle();

      // Now in List View mode
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
      expect(find.text('Bahasa Jepang N5'), findsOneWidget);
      expect(find.text('20 cards • 75% Mastery'), findsOneWidget);

      // Tap layout switcher again to return to Grid View
      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pumpAndSettle();

      // Returned to Grid View
      expect(find.byType(GridView), findsOneWidget);
      expect(find.byIcon(Icons.view_agenda_outlined), findsOneWidget);
    },
  );
}

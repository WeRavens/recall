import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/decks/presentation/deck_detail_screen.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'DeckDetailScreen enables Latihan Bebas and Belajar immediately after adding a card to a new empty deck',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() => db.close());

      final decksRepo = DecksRepository(db);
      final cardsRepo = FlashcardsRepository(db);
      final studyRepo = StudyRepository(db);
      final settingsRepo = SettingsRepository(db, prefs);

      final deck = await decksRepo.createDeck(
        'Deck Baru Test',
        description: 'Uji pembaruan real-time',
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          decksRepositoryProvider.overrideWithValue(decksRepo),
          flashcardsRepositoryProvider.overrideWithValue(cardsRepo),
          studyRepositoryProvider.overrideWithValue(studyRepo),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: DeckDetailScreen(deckId: deck.id)),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('0 Total Cards  •  0 Due'), findsOneWidget);
      expect(
        tester
            .widget<TactileButton>(
              find.widgetWithText(TactileButton, 'Free Practice'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TactileButton>(
              find.widgetWithText(TactileButton, 'Study (0)'),
            )
            .onPressed,
        isNull,
      );

      await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Apa itu ATP?',
        back: 'Energi seluler',
      );
      await tester.pumpAndSettle();

      expect(find.text('1 Total Cards  •  1 Due'), findsOneWidget);
      expect(
        tester
            .widget<TactileButton>(
              find.widgetWithText(TactileButton, 'Free Practice'),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<TactileButton>(
              find.widgetWithText(TactileButton, 'Study (1)'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );
}

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/widgets/flip_card_3d.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:recall/features/study/presentation/study_session_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'StudySessionScreen supports gesture swiping right for Good rating',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() => db.close());

      final decksRepo = DecksRepository(db);
      final cardsRepo = FlashcardsRepository(db);
      final studyRepo = StudyRepository(db);
      final settingsRepo = SettingsRepository(db, prefs);

      // Create a deck with 1 flashcard
      final deck = await decksRepo.createDeck(
        'Biologi',
        description: 'Materi sel',
      );
      await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Apa fungsi mitokondria?',
        back: 'Pusat penghasil energi ATP sel.',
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
          child: MaterialApp(home: StudySessionScreen(deckId: deck.id)),
        ),
      );

      await tester.pumpAndSettle();

      // Verify card front is shown and swipe hints are hidden before flipping
      expect(find.text('FRONT'), findsOneWidget);
      expect(find.text('Apa fungsi mitokondria?'), findsOneWidget);
      expect(find.text('Swipe Right: Remembered →'), findsNothing);
      expect(find.text('← Swipe Left: Forgot'), findsNothing);

      // Tap card to reveal back -> BACK badge and directional swipe hints appear
      await tester.tap(find.byType(FlipCard3D));
      await tester.pumpAndSettle();
      expect(find.text('BACK'), findsOneWidget);
      expect(find.text('Swipe Right: Remembered →'), findsOneWidget);
      expect(find.text('← Swipe Left: Forgot'), findsOneWidget);

      // Perform swipe right gesture on the flashcard
      await tester.drag(find.byType(FlipCard3D), const Offset(200, 0));
      await tester.pumpAndSettle();

      // The card was swiped right (Good rating) and session finished
      expect(find.text('Study Session Complete!'), findsOneWidget);
      expect(find.text('Memory Rating Summary'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
    },
  );

  testWidgets(
    'StudySessionScreen supports gesture swiping left for Again rating',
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
        'Sejarah',
        description: 'Perang Dunia',
      );
      await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Kapan Perang Dunia 2 berakhir?',
        back: 'Tahun 1945.',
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
          child: MaterialApp(home: StudySessionScreen(deckId: deck.id)),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Kapan Perang Dunia 2 berakhir?'), findsOneWidget);

      // Perform swipe left gesture on the flashcard
      await tester.drag(find.byType(FlipCard3D), const Offset(-200, 0));
      await tester.pumpAndSettle();

      // Card rated Again stays queued in the same session with relearning badge
      expect(find.text('🔄 RELEARN (1x)'), findsOneWidget);
      expect(find.text('Study Session Complete!'), findsNothing);

      // Swipe right (Good) to graduate the relearning card and finish the session
      await tester.drag(find.byType(FlipCard3D), const Offset(200, 0));
      await tester.pumpAndSettle();

      expect(find.text('Study Session Complete!'), findsOneWidget);
      expect(find.text('Memory Rating Summary'), findsOneWidget);
      expect(find.text('Again'), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
    },
  );

  testWidgets('next card returns to the center after a swipe', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final decksRepo = DecksRepository(db);
    final cardsRepo = FlashcardsRepository(db);
    final deck = await decksRepo.createDeck('Fisika');
    await cardsRepo.createFlashcard(
      deckId: deck.id,
      front: 'Kartu pertama',
      back: 'Jawaban pertama',
    );
    await cardsRepo.createFlashcard(
      deckId: deck.id,
      front: 'Kartu kedua',
      back: 'Jawaban kedua',
    );
    final dueCards = await cardsRepo.getDueCards(deckId: deck.id);
    final expectedNextCard = dueCards[1];

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        decksRepositoryProvider.overrideWithValue(decksRepo),
        flashcardsRepositoryProvider.overrideWithValue(cardsRepo),
        studyRepositoryProvider.overrideWithValue(StudyRepository(db)),
        settingsRepositoryProvider.overrideWithValue(
          SettingsRepository(db, prefs),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: StudySessionScreen(deckId: deck.id)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(dueCards.first.front), findsOneWidget);

    await tester.drag(find.byType(FlipCard3D), const Offset(200, 0));
    await tester.pumpAndSettle();

    expect(find.text(expectedNextCard.front), findsOneWidget);
    final rotation = tester.widget<Transform>(
      find
          .ancestor(
            of: find.byType(FlipCard3D),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(rotation.transform.storage[1], closeTo(0, 0.0001));
  });

  testWidgets('StudySessionScreen toggles into typing mode seamlessly', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final decksRepo = DecksRepository(db);
    final cardsRepo = FlashcardsRepository(db);
    final studyRepo = StudyRepository(db);
    final settingsRepo = SettingsRepository(db, prefs);

    final deck = await decksRepo.createDeck('Kimia', description: 'Unsur');
    await cardsRepo.createFlashcard(
      deckId: deck.id,
      front: 'Lambang kimia Emas?',
      back: 'Au',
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
        child: MaterialApp(home: StudySessionScreen(deckId: deck.id)),
      ),
    );

    await tester.pumpAndSettle();

    // Toggle into Typing Mode
    await tester.tap(find.text('Flip 3D'));
    await tester.pumpAndSettle();

    // Verify typing field is displayed
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Check Answer (AI)'), findsOneWidget);
    expect(find.text('Give Up'), findsOneWidget);

    // Enter answer in typing field
    await tester.enterText(find.byType(TextField), 'Au (Aurum)');
    await tester.pump();

    // Tap surrender to reveal answer directly
    await tester.tap(find.text('Give Up'));
    await tester.pumpAndSettle();

    // Verify answer is revealed
    expect(find.text('EXACT ANSWER KEY'), findsOneWidget);
    expect(find.text('Au'), findsOneWidget);
    expect(find.text('1-Tap Confirm: Again (Forgot)'), findsOneWidget);

    // 1-Tap confirmation of Again keeps card in session for relearning
    await tester.tap(find.text('1-Tap Confirm: Again (Forgot)'));
    await tester.pumpAndSettle();
    expect(find.text('Study Session Complete!'), findsNothing);
    expect(find.text('Lambang kimia Emas?'), findsOneWidget);

    // Reveal again and choose Good to graduate the card
    await tester.tap(find.text('Give Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Good'));
    await tester.pumpAndSettle();

    expect(find.text('Study Session Complete!'), findsOneWidget);
  });

  testWidgets(
    'StudySessionScreen Cram header renders cleanly on narrow width without overlap',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() => db.close());

      final decksRepo = DecksRepository(db);
      final cardsRepo = FlashcardsRepository(db);
      final deck = await decksRepo.createDeck('Cram Test');
      await cardsRepo.createFlashcard(
        deckId: deck.id,
        front: 'Apa itu FSRS?',
        back: 'Free Spaced Repetition Scheduler',
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          decksRepositoryProvider.overrideWithValue(decksRepo),
          flashcardsRepositoryProvider.overrideWithValue(cardsRepo),
          studyRepositoryProvider.overrideWithValue(StudyRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(db, prefs),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: StudySessionScreen(deckId: deck.id, isCramMode: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cramRect = tester.getRect(find.text('Cram'));
      final drawRect = tester.getRect(find.byIcon(Icons.draw_rounded));
      expect(cramRect.right, lessThanOrEqualTo(drawRect.left));
      expect(tester.takeException(), isNull);
    },
  );
}

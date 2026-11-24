import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/app/app.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/widgets/flip_card_3d.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/onboarding/data/starter_deck_service.dart';
import 'package:recall/features/onboarding/presentation/app_tutorial_sheet.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_overlay.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Interactive Tutorial & Starter Deck', () {
    test('SettingsRepository persists interactive tutorial completion & pending flag', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = SettingsRepository(db, prefs);
      expect(repo.isInteractiveTutorialCompleted(), isFalse);
      expect(repo.isPendingInteractiveTour(), isFalse);

      await repo.setPendingInteractiveTour(true);
      expect(repo.isPendingInteractiveTour(), isTrue);

      await repo.setInteractiveTutorialCompleted(true);
      await repo.setPendingInteractiveTour(false);
      expect(repo.isInteractiveTutorialCompleted(), isTrue);
      expect(repo.isPendingInteractiveTour(), isFalse);
    });

    test('StarterDeckService creates 5 cards once and avoids duplicates', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final decksRepo = DecksRepository(db);
      final cardsRepo = FlashcardsRepository(db);
      final l10nId = AppLocalizations.forCode('id');

      final firstDeck = await StarterDeckService.ensureStarterDeck(
        decksRepo: decksRepo,
        cardsRepo: cardsRepo,
        l10n: l10nId,
      );

      final secondDeck = await StarterDeckService.ensureStarterDeck(
        decksRepo: decksRepo,
        cardsRepo: cardsRepo,
        l10n: l10nId,
      );

      expect(firstDeck.id, equals(secondDeck.id));
      final allDecks = await decksRepo.watchDecksWithCounts().first;
      expect(allDecks, hasLength(1));
      expect(allDecks.first.totalCards, equals(5));
      expect(allDecks.first.dueCards, equals(5));
    });

    testWidgets(
      'InteractiveTutorialOverlay guides through 3D flip + AI simulation + creates starter deck',
      (tester) async {
        SharedPreferences.setMockInitialValues({'language_code': 'id'});
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());

        DeckEntry? starterReadyDeck;
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            databaseProvider.overrideWithValue(db),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                home: Scaffold(
                  body: Stack(
                    children: [
                      const Center(child: Text('Shell Background')),
                      InteractiveTutorialOverlay(
                        onStarterDeckReady: (deck) => starterReadyDeck = deck,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          await tester.pump();
          expect(find.text('Selamat Datang di Tur Recall!'), findsNothing);

          // Start the tour
          container.read(interactiveTutorialProvider.notifier).startTour();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.text('Selamat Datang di Tur Recall!'), findsOneWidget);
          expect(find.text('Langkah 1/8'), findsOneWidget);

          // Jump straight to interactive simulator step (step 4)
          container
              .read(interactiveTutorialProvider.notifier)
              .startAtStep(InteractiveTutorialStepId.practiceFlip);
          await tester.pump(const Duration(milliseconds: 200));

          expect(find.text('Langkah 4/8'), findsOneWidget);
          expect(find.byType(FlipCard3D), findsOneWidget);
          expect(
            find.text('Apa tujuan utama Spaced Repetition di Recall?'),
            findsOneWidget,
          );

          // Tap card to flip 3D
          await tester.ensureVisible(find.byType(FlipCard3D));
          await tester.tap(find.byType(FlipCard3D));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            find.text(
              'Mengulang materi tepat sebelum kamu lupa agar masuk ke memori jangka panjang.',
            ),
            findsOneWidget,
          );

          // Tap Good rating button
          final goodLabel = AppLocalizations.forCode(
            'id',
          ).tr('st_rating_good');
          await tester.ensureVisible(find.text(goodLabel));
          await tester.tap(find.text(goodLabel));
          await tester.pump(const Duration(milliseconds: 200));

          expect(
            find.text('+15 XP! Jadwal review berikutnya diatur otomatis.'),
            findsOneWidget,
          );
          expect(
            find.text(
              'Mantap! Kamu sudah mencoba alur belajarnya. Tekan Lanjut.',
            ),
            findsOneWidget,
          );

          // Switch to AI Typing Mode simulator
          await tester.tap(find.text('Mode Ketik AI'));
          await tester.pump(const Duration(milliseconds: 200));

          await tester.ensureVisible(find.text('Simulasi Cek Jawaban AI ✨'));
          await tester.tap(find.text('Simulasi Cek Jawaban AI ✨'));
          await tester.pump(const Duration(milliseconds: 200));

          expect(
            find.text('Skor AI: 95% • Disarankan: Bagus ✓'),
            findsOneWidget,
          );

          // Jump to final step & test Starter Deck creation
          container
              .read(interactiveTutorialProvider.notifier)
              .startAtStep(InteractiveTutorialStepId.readyToStart);
          await tester.pump(const Duration(milliseconds: 250));

          final starterBtn = find.text('✨ Buat Deck Contoh (5 Kartu) & Belajar');
          await tester.ensureVisible(starterBtn);
          await tester.tap(starterBtn);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pumpAndSettle();

          expect(starterReadyDeck, isNotNull);
          expect(
            container
                .read(settingsRepositoryProvider)
                .isInteractiveTutorialCompleted(),
            isTrue,
          );
          expect(
            container.read(interactiveTutorialProvider).isActive,
            isFalse,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          await tester.pump(const Duration(milliseconds: 50));
          await db.close();
        }
      },
    );

    testWidgets(
      'AppTutorialSheet launches interactive simulator directly on chapter tap',
      (tester) async {
        SharedPreferences.setMockInitialValues({'language_code': 'id'});
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            databaseProvider.overrideWithValue(db),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                home: Builder(
                  builder: (ctx) => Scaffold(
                    body: ElevatedButton(
                      onPressed: () => AppTutorialSheet.show(ctx),
                      child: const Text('Open Guide'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open Guide'));
          await tester.pumpAndSettle();

          expect(
            find.text('🎯 Tur Interaktif Langsung di Layar'),
            findsOneWidget,
          );

          await tester.tap(find.text('🎯 Tur Interaktif Langsung di Layar'));
          await tester.pumpAndSettle();

          expect(container.read(interactiveTutorialProvider).isActive, isTrue);
          expect(
            container.read(interactiveTutorialProvider).currentStep,
            InteractiveTutorialStepId.welcome,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          await tester.pump(const Duration(milliseconds: 50));
          await db.close();
        }
      },
    );

    testWidgets(
      'Completing onboarding auto-launches the interactive tour in RecallApp',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'onboarding_completed': false,
          'language_code': 'id',
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase(NativeDatabase.memory());

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                databaseProvider.overrideWithValue(db),
              ],
              child: const RecallApp(),
            ),
          );

          await tester.pumpAndSettle();
          expect(
            find.text('Learn it. Remember it. Master it.'),
            findsOneWidget,
          );

          // Advance through all 4 onboarding slides -> Mulai Sekarang
          for (var i = 0; i < 3; i++) {
            await tester.tap(find.text('Lanjut'));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.text('Mulai Sekarang'));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.text('Selamat Datang di Tur Recall!'), findsOneWidget);
          expect(find.text('Langkah 1/8'), findsOneWidget);

          // Advance to Decks tab & verify tab navigation follows tour
          final startTourBtn = find.descendant(
            of: find.byType(InteractiveTutorialOverlay),
            matching: find.text('Mulai Tur Interaktif'),
          );
          await tester.tap(startTourBtn);
          await tester.pump(const Duration(milliseconds: 450));
          expect(find.text('Langkah 2/8'), findsOneWidget);

          await tester.tap(find.text('Lanjut'));
          await tester.pump(const Duration(milliseconds: 450));
          expect(find.text('Langkah 3/8'), findsOneWidget);
          expect(find.text('Decks & AI Smart Generator ✨'), findsOneWidget);

          // Skip cleanly to restore idle state before teardown
          await tester.tap(find.text('Lewati Tur'));
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.text('Selamat Datang di Tur Recall!'), findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
          await db.close();
        }
      },
    );
  });
}

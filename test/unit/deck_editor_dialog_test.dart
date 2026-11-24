import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:recall/features/decks/presentation/deck_editor_dialog.dart';

void main() {
  testWidgets('DeckEditorDialog renders in create mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () {
                  DeckEditorDialog.show(
                    context: context,
                    onSave:
                        ({
                          required name,
                          groupName,
                          description,
                          coverImagePath,
                          parentId,
                        }) async {},
                  );
                },
                child: const Text('Buka Dialog'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Create New Deck'), findsOneWidget);
    expect(find.text('Deck Name'), findsOneWidget);
    expect(find.text('DESCRIPTION (OPTIONAL)'), findsOneWidget);
    expect(find.text('DECK COVER / WALLPAPER'), findsOneWidget);
    expect(find.text('Pick from Gallery'), findsOneWidget);
    expect(find.text('URL'), findsOneWidget);
    expect(find.text('BUILT-IN WALLPAPERS'), findsOneWidget);
    expect(
      find.text(
        'If no image is chosen, a random wallpaper will be picked when the deck is created.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('DeckEditorDialog saves a selected default wallpaper', (
    WidgetTester tester,
  ) async {
    String? savedCover;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                DeckEditorDialog.show(
                  context: context,
                  onSave:
                      ({
                        required name,
                        groupName,
                        description,
                        coverImagePath,
                        parentId,
                      }) async {
                        savedCover = coverImagePath;
                      },
                );
              },
              child: const Text('Buka Dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Deck contoh');

    final wallpaperOption = find.bySemanticsLabel('Built-in wallpaper 1');
    await tester.ensureVisible(wallpaperOption);
    await tester.tap(wallpaperOption);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Deck'));
    await tester.pumpAndSettle();

    expect(savedCover, DeckWallpapers.defaults.first);
  });

  testWidgets(
    'DeckEditorDialog renders in edit mode with initial deck data and cover',
    (WidgetTester tester) async {
      final initialDeck = DeckEntry(
        id: 'deck-123',
        name: 'Bahasa Jepang',
        groupName: 'Umum',
        description: 'Kosakata JLPT N3',
        coverImagePath:
            'https://images.unsplash.com/photo-1528164344705-475426879c0d',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isArchived: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    DeckEditorDialog.show(
                      context: context,
                      initialDeck: initialDeck,
                      onSave:
                          ({
                            required name,
                            groupName,
                            description,
                            coverImagePath,
                            parentId,
                          }) async {},
                    );
                  },
                  child: const Text('Buka Edit Dialog'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Edit Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Deck'), findsOneWidget);
      expect(find.text('Bahasa Jepang'), findsOneWidget);
      expect(find.text('Kosakata JLPT N3'), findsOneWidget);
      expect(find.text('Active Cover'), findsOneWidget);
      expect(find.text('Remove Cover'), findsOneWidget);
    },
  );

  testWidgets(
    'DeckEditorDialog hides cover / wallpaper section when creating sub-deck (parentId != null)',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    DeckEditorDialog.show(
                      context: context,
                      parentId: 'parent-deck-123',
                      onSave:
                          ({
                            required name,
                            groupName,
                            description,
                            coverImagePath,
                            parentId,
                          }) async {},
                    );
                  },
                  child: const Text('Buka Sub-Deck Dialog'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Sub-Deck Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Create Sub-Deck'), findsNWidgets(3));
      // Cover image picker must NOT be displayed for subdecks
      expect(find.text('DECK COVER / WALLPAPER'), findsNothing);
      expect(find.text('Pick from Gallery'), findsNothing);
    },
  );

  testWidgets(
    'DeckEditorDialog displays inline error when name is empty or duplicate',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    DeckEditorDialog.show(
                      context: context,
                      onSave:
                          ({
                            required name,
                            groupName,
                            description,
                            coverImagePath,
                            parentId,
                          }) async {
                            if (name.toLowerCase() == 'duplikat') {
                              throw ArgumentError(
                                'Deck dengan nama "$name" sudah ada.',
                              );
                            }
                          },
                    );
                  },
                  child: const Text('Buka Dialog'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      // 1. Submit empty name -> should show inline error
      await tester.tap(find.text('Create Deck'));
      await tester.pumpAndSettle();
      expect(find.text('Deck name is required'), findsOneWidget);

      // 2. Type duplicate name -> error clears while typing, then shows duplicate error on save
      await tester.enterText(find.byType(TextField).first, 'duplikat');
      await tester.pumpAndSettle();
      expect(find.text('Deck name is required'), findsNothing);

      await tester.tap(find.text('Create Deck'));
      await tester.pumpAndSettle();
      expect(
        find.text('Deck dengan nama "duplikat" sudah ada.'),
        findsOneWidget,
      );
    },
  );
}

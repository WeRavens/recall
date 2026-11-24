import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';

void main() {
  testWidgets('CardEditorDialog opens and renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CardEditorDialog.show(
                  context: context,
                  deckId: 'test-deck',
                  onSave: ({required deckId, required front, required back, required tags}) async {},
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

    expect(find.text('Create New Card'), findsOneWidget);
    expect(find.text('FRONT SIDE'), findsOneWidget);
    expect(find.text('Answer (Back)'), findsOneWidget);
    expect(find.text('PERTANYAAN (SISI DEPAN) *'), findsNothing);
    expect(find.text('JAWABAN (SISI BELAKANG) *'), findsNothing);
  });

  testWidgets('CardEditorDialog displays inline error when fields are empty or duplicate', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CardEditorDialog.show(
                  context: context,
                  deckId: 'test-deck',
                  onSave: ({required deckId, required front, required back, required tags}) async {
                    if (front.toLowerCase() == 'duplikat') {
                      throw ArgumentError('Kartu dengan pertanyaan "$front" sudah ada.');
                    }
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

    // 1. Submit empty question -> inline error
    await tester.ensureVisible(find.text('Save Flashcard'));
    await tester.tap(find.text('Save Flashcard'));
    await tester.pumpAndSettle();
    expect(find.text('Front side requires text or media'), findsOneWidget);

    // 2. Fill question with duplicate question and answer
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'duplikat');
    await tester.pumpAndSettle();
    expect(find.text('Front side requires text or media'), findsNothing);

    // TextField 1 is hint, TextField 2 is answer
    await tester.enterText(textFields.at(2), 'Jawaban A');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Flashcard'));
    await tester.tap(find.text('Save Flashcard'));
    await tester.pumpAndSettle();
    expect(find.text('Kartu dengan pertanyaan "duplikat" sudah ada.'), findsOneWidget);
  });

  testWidgets('CardEditorDialog allows media-only Front and Back without text', (WidgetTester tester) async {
    String? savedFront;
    String? savedBack;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CardEditorDialog.show(
                  context: context,
                  deckId: 'test-deck',
                  initialFrontMedia: const [
                    CardMediaAttachment(
                      type: CardMediaType.image,
                      pathOrUrl: 'https://example.com/front.png',
                      label: 'front.png',
                    ),
                  ],
                  initialBackMedia: const [
                    CardMediaAttachment(
                      type: CardMediaType.audio,
                      pathOrUrl: 'https://example.com/back.mp3',
                      label: 'back.mp3',
                    ),
                  ],
                  onSave: ({required deckId, required front, required back, required tags}) async {
                    savedFront = front;
                    savedBack = back;
                  },
                );
              },
              child: const Text('Buka Media Only'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Media Only'));
    await tester.pumpAndSettle();

    expect(find.text('FRONT MEDIA (1)'), findsOneWidget);
    expect(find.text('BACK MEDIA (1)'), findsOneWidget);

    await tester.ensureVisible(find.text('Save Flashcard'));
    await tester.tap(find.text('Save Flashcard'));
    await tester.pumpAndSettle();

    expect(savedFront, '![Foto](https://example.com/front.png)');
    expect(savedBack, '![audio:back.mp3](https://example.com/back.mp3)');
  });

  testWidgets('CardEditorDialog preserves multiple images and audio on Front and Back when editing', (WidgetTester tester) async {
    String? savedFront;
    String? savedBack;
    final now = DateTime(2026, 1, 1);
    final existingCard = FlashcardWithTags(
      card: FlashcardEntry(
        id: 'card-multi-1',
        deckId: 'test-deck',
        front: 'Teks depan\n![](https://example.com/f1.png)\n![](https://example.com/f2.jpg)\n![audio:faudio.mp3](https://example.com/faudio.mp3)',
        back: 'Teks belakang\n![](https://example.com/b1.png)\n![audio:b1.mp3](https://example.com/b1.mp3)\n![audio:b2.m4a](https://example.com/b2.m4a)',
        createdAt: now,
        updatedAt: now,
        nextReviewAt: now,
        repetitionCount: 0,
        intervalDays: 0,
        easeFactor: 2.5,
        isSuspended: false,
        isArchived: false,
      ),
      tags: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CardEditorDialog.show(
                  context: context,
                  deckId: 'test-deck',
                  initialCard: existingCard,
                  onSave: ({required deckId, required front, required back, required tags}) async {
                    savedFront = front;
                    savedBack = back;
                  },
                );
              },
              child: const Text('Edit Multi Media'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Edit Multi Media'));
    await tester.pumpAndSettle();

    expect(find.text('FRONT MEDIA (3)'), findsOneWidget);
    expect(find.text('BACK MEDIA (3)'), findsOneWidget);

    await tester.ensureVisible(find.text('Save Flashcard'));
    await tester.tap(find.text('Save Flashcard'));
    await tester.pumpAndSettle();

    expect(savedFront, contains('Teks depan'));
    expect(savedFront, contains('![Foto](https://example.com/f1.png)'));
    expect(savedFront, contains('![Foto](https://example.com/f2.jpg)'));
    expect(savedFront, contains('![audio:faudio.mp3](https://example.com/faudio.mp3)'));

    expect(savedBack, contains('Teks belakang'));
    expect(savedBack, contains('![Foto](https://example.com/b1.png)'));
    expect(savedBack, contains('![audio:b1.mp3](https://example.com/b1.mp3)'));
    expect(savedBack, contains('![audio:b2.m4a](https://example.com/b2.m4a)'));
  });

  testWidgets('CardEditorDialog creates 2-way reverse card when toggle enabled', (WidgetTester tester) async {
    final savedCards = <Map<String, dynamic>>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CardEditorDialog.show(
                  context: context,
                  deckId: 'test-deck',
                  onSave: ({required deckId, required front, required back, required tags}) async {
                    savedCards.add({'front': front, 'back': back, 'tags': tags});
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

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'Kucing');
    await tester.enterText(textFields.at(2), 'Cat');
    await tester.pumpAndSettle();

    // Toggle 2-way card switch
    final switchFinder = find.byType(Switch);
    await tester.ensureVisible(switchFinder);
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    final saveButtonFinder = find.text('Save Flashcard');
    await tester.ensureVisible(saveButtonFinder);
    await tester.tap(saveButtonFinder);
    await tester.pumpAndSettle();

    expect(savedCards.length, 2);
    expect(savedCards[0]['front'], 'Kucing');
    expect(savedCards[0]['back'], 'Cat');
    expect(savedCards[1]['front'], 'Cat');
    expect(savedCards[1]['back'], 'Kucing');
    expect(savedCards[1]['tags'], contains('reverse'));
  });
}

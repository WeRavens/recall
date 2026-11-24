import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/services/anki_apkg_exporter.dart';
import 'package:recall/core/services/anki_apkg_importer.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';

void main() {
  late AppDatabase sourceDb;
  late AppDatabase targetDb;
  late DecksRepository sourceDecksRepo;
  late FlashcardsRepository sourceCardsRepo;

  setUp(() {
    sourceDb = AppDatabase(NativeDatabase.memory());
    targetDb = AppDatabase(NativeDatabase.memory());
    sourceDecksRepo = DecksRepository(sourceDb);
    sourceCardsRepo = FlashcardsRepository(sourceDb);
  });

  tearDown(() async {
    await sourceDb.close();
    await targetDb.close();
  });

  group('AnkiApkgExporter round-trip tests', () {
    test('encodeZipEntries produces valid ZIP readable by importer', () {
      final entries = <String, Uint8List>{
        'hello.txt': Uint8List.fromList(utf8.encode('Halo Recall Anki Export')),
        'media': Uint8List.fromList(utf8.encode('{}')),
      };

      final zipBytes = AnkiApkgExporter.encodeZipEntries(entries);
      final extracted = AnkiApkgImporter.extractZipEntries(zipBytes);

      expect(extracted.keys, containsAll(['hello.txt', 'media']));
      expect(utf8.decode(extracted['hello.txt']!), 'Halo Recall Anki Export');
      expect(utf8.decode(extracted['media']!), '{}');
    });

    test(
      'single deck .apkg export preserves subdeck hierarchy, cards, and tags',
      () async {
        final parentDeck = await sourceDecksRepo.createDeck('Bahasa Jepang');
        final childDeck = await sourceDecksRepo.createDeck(
          'Kanji N5',
          parentId: parentDeck.id,
        );
        final unrelatedDeck = await sourceDecksRepo.createDeck('Fisika');

        await sourceCardsRepo.createFlashcard(
          deckId: parentDeck.id,
          front: 'Arigatou',
          back: 'Terima kasih',
          tagNames: ['dasar', 'salam'],
        );
        await sourceCardsRepo.createFlashcard(
          deckId: childDeck.id,
          front: '日',
          back: 'Matahari / Hari',
          tagNames: ['kanji'],
        );
        await sourceCardsRepo.createFlashcard(
          deckId: unrelatedDeck.id,
          front: 'Hukum Newton II',
          back: 'F = m * a',
        );

        final apkgBytes = await AnkiApkgExporter.buildApkgBytes(
          db: sourceDb,
          deckId: parentDeck.id,
          fallbackDeckName: parentDeck.name,
        );

        final zipEntries = AnkiApkgImporter.extractZipEntries(apkgBytes);
        expect(zipEntries.containsKey('collection.anki2'), isTrue);
        expect(zipEntries.containsKey('media'), isTrue);

        final importResult = await AnkiApkgImporter.importApkgBytes(
          bytes: apkgBytes,
          db: targetDb,
          fallbackDeckName: parentDeck.name,
        );

        expect(importResult.decksImported, 2);
        expect(importResult.cardsImported, 2);

        final importedDecks = await targetDb.select(targetDb.decks).get();
        expect(importedDecks.length, 2);

        final importedParent = importedDecks.firstWhere(
          (d) => d.name == 'Bahasa Jepang',
        );
        final importedChild = importedDecks.firstWhere(
          (d) => d.name == 'Kanji N5',
        );
        expect(importedParent.parentId, isNull);
        expect(importedChild.parentId, importedParent.id);
        expect(importedDecks.any((d) => d.name == 'Fisika'), isFalse);

        final targetCardsRepo = FlashcardsRepository(targetDb);
        final parentCards = await targetCardsRepo.searchFlashcards('Arigatou');
        expect(parentCards.length, 1);
        expect(parentCards.first.card.back, 'Terima kasih');
        expect(
          parentCards.first.tags.map((t) => t.name).toSet(),
          containsAll(['dasar', 'salam']),
        );

        final childCards = await targetCardsRepo.searchFlashcards('Matahari');
        expect(childCards.length, 1);
        expect(childCards.first.card.deckId, importedChild.id);
        expect(
          childCards.first.tags.map((t) => t.name),
          contains('kanji'),
        );
      },
    );

    test(
      'full collection (.colpkg mode) exports all non-archived decks & cards',
      () async {
        final bio = await sourceDecksRepo.createDeck('Biologi');
        final kimia = await sourceDecksRepo.createDeck('Kimia');
        final archivedDeck = await sourceDecksRepo.createDeck('Arsip Lama');
        await sourceDecksRepo.setDeckActive(archivedDeck.id, false);

        await sourceCardsRepo.createFlashcard(
          deckId: bio.id,
          front: 'Mitokondria',
          back: 'Organel penghasil energi ATP',
        );
        await sourceCardsRepo.createFlashcard(
          deckId: kimia.id,
          front: 'H2O',
          back: 'Rumus kimia air',
        );
        await sourceCardsRepo.createFlashcard(
          deckId: archivedDeck.id,
          front: 'Terarsip',
          back: 'Tidak boleh ikut diekspor',
        );

        final colpkgBytes = await AnkiApkgExporter.buildApkgBytes(db: sourceDb);

        final importResult = await AnkiApkgImporter.importApkgBytes(
          bytes: colpkgBytes,
          db: targetDb,
          fallbackDeckName: 'Recall Koleksi',
        );

        expect(importResult.decksImported, 2);
        expect(importResult.cardsImported, 2);

        final importedDecks = await targetDb.select(targetDb.decks).get();
        expect(importedDecks.map((d) => d.name), containsAll(['Biologi', 'Kimia']));
        expect(importedDecks.any((d) => d.name == 'Arsip Lama'), isFalse);

        final importedCards = await targetDb.select(targetDb.flashcards).get();
        expect(importedCards.length, 2);
        expect(importedCards.any((c) => c.front == 'Terarsip'), isFalse);
      },
    );

    test(
      'flattens multi-level nested Anki subdecks into Level-1 and lists all descendants',
      () async {
        final root = await sourceDecksRepo.createDeck('Core Japanese Vocabulary');
        final n2 = await sourceDecksRepo.createDeck('JLPT N2', parentId: root.id);
        final n3 = await sourceDecksRepo.createDeck('JLPT N3', parentId: n2.id);
        final n4 = await sourceDecksRepo.createDeck('JLPT N4', parentId: n3.id);
        final n5 = await sourceDecksRepo.createDeck('JLPT N5', parentId: n4.id);

        await sourceCardsRepo.createFlashcard(
          deckId: root.id,
          front: '大空',
          back: 'wide open sky',
        );
        await sourceCardsRepo.createFlashcard(
          deckId: n2.id,
          front: '単語N2',
          back: 'vocab n2',
        );
        await sourceCardsRepo.createFlashcard(
          deckId: n3.id,
          front: '単語N3',
          back: 'vocab n3',
        );
        await sourceCardsRepo.createFlashcard(
          deckId: n4.id,
          front: '単語N4',
          back: 'vocab n4',
        );
        await sourceCardsRepo.createFlashcard(
          deckId: n5.id,
          front: '単語N5',
          back: 'vocab n5',
        );

        // Existing nested DB should still list all 4 descendant subdecks via watchSubDecksWithCounts
        final sourceSubs = await sourceDecksRepo
            .watchSubDecksWithCounts(root.id)
            .first;
        expect(
          sourceSubs.map((s) => s.deck.name),
          containsAll(['JLPT N2', 'JLPT N3', 'JLPT N4', 'JLPT N5']),
        );

        final apkgBytes = await AnkiApkgExporter.buildApkgBytes(
          db: sourceDb,
          deckId: root.id,
          fallbackDeckName: root.name,
        );

        final importResult = await AnkiApkgImporter.importApkgBytes(
          bytes: apkgBytes,
          db: targetDb,
          fallbackDeckName: root.name,
        );
        expect(importResult.decksImported, 5);
        expect(importResult.cardsImported, 5);

        final targetDecksRepo = DecksRepository(targetDb);
        final targetRoots = await targetDecksRepo
            .watchDecksWithCounts(onlyRootDecks: true)
            .first;
        expect(targetRoots.length, 1);
        expect(targetRoots.first.deck.name, 'Core Japanese Vocabulary');
        expect(targetRoots.first.totalCards, 5);

        final targetSubs = await targetDecksRepo
            .watchSubDecksWithCounts(targetRoots.first.deck.id)
            .first;
        expect(targetSubs.length, 4);
        for (final sub in targetSubs) {
          expect(sub.deck.parentId, targetRoots.first.deck.id);
          expect(sub.totalCards, 1);
        }
        expect(
          targetSubs.map((s) => s.deck.name),
          containsAll(['JLPT N2', 'JLPT N3', 'JLPT N4', 'JLPT N5']),
        );
      },
    );
  });
}

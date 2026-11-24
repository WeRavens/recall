import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/services/cloud_sync_service.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final baseNow = DateTime(2026, 11, 17, 10, 0);

  CloudBackupData buildSampleBackup({DateTime? updatedAt}) {
    final ts = (updatedAt ?? baseNow).toIso8601String();
    return CloudBackupData(
      version: 3,
      exportedAt: updatedAt ?? baseNow,
      decks: [
        {
          'id': 'deck_parent',
          'parentId': null,
          'groupName': 'Bahasa',
          'name': 'Jepang',
          'createdAt': ts,
          'updatedAt': ts,
          'isArchived': false,
        },
        {
          'id': 'deck_child',
          'parentId': 'deck_parent',
          'groupName': 'Bahasa',
          'name': 'Kanji N5',
          'createdAt': ts,
          'updatedAt': ts,
          'isArchived': false,
        },
        {
          'id': 'deck_other',
          'parentId': null,
          'groupName': 'Sains',
          'name': 'Biologi',
          'createdAt': ts,
          'updatedAt': ts,
          'isArchived': false,
        },
      ],
      flashcards: [
        {
          'id': 'card_1',
          'deckId': 'deck_parent',
          'front': 'Ohayou',
          'back': 'Selamat pagi',
          'createdAt': ts,
          'updatedAt': ts,
          'nextReviewAt': ts,
        },
        {
          'id': 'card_2',
          'deckId': 'deck_child',
          'front': '水',
          'back': 'Air',
          'createdAt': ts,
          'updatedAt': ts,
          'nextReviewAt': ts,
        },
        {
          'id': 'card_3',
          'deckId': 'deck_other',
          'front': 'Mitokondria',
          'back': 'Penghasil energi sel',
          'createdAt': ts,
          'updatedAt': ts,
          'nextReviewAt': ts,
        },
      ],
    );
  }

  test('extractSubsetForDecks includes ancestor deck when selecting a sub-deck', () {
    final backup = buildSampleBackup();

    // Select only the child sub-deck
    final subset = backup.extractSubsetForDecks({'deck_child'});

    expect(subset.decks.map((d) => d['id']).toSet(), {
      'deck_parent',
      'deck_child',
    });
    // Should include card_2 (in deck_child) without pulling parent's own card_1
    expect(subset.flashcards.map((c) => c['id']).toSet(), {'card_2'});
  });

  test('withRemovedDecks cascades sub-decks, cards, and records tombstones', () {
    final backup = buildSampleBackup();

    final updated = backup.withRemovedDecks({'deck_parent'}, now: baseNow);

    expect(updated.decks.map((d) => d['id']).toList(), ['deck_other']);
    expect(updated.flashcards.map((c) => c['id']).toList(), ['card_3']);
    expect(updated.deletedDecks.keys.toSet(), {'deck_parent', 'deck_child'});
    expect(updated.deletedFlashcards.keys.toSet(), {'card_1', 'card_2'});
  });

  test('withRemovedFlashcards removes specific cards while preserving deck and siblings', () {
    final backup = buildSampleBackup();

    final updated = backup.withRemovedFlashcards({'card_1'}, now: baseNow);

    expect(updated.decks, hasLength(3));
    expect(
      updated.flashcards.map((c) => c['id']).toSet(),
      {'card_2', 'card_3'},
    );
    expect(updated.deletedFlashcards.keys.toSet(), {'card_1'});
  });

  test('mergeWith keeps untouched cloud decks during selective upload & honors newer deletion tombstones', () {
    final cloud = buildSampleBackup(updatedAt: baseNow);

    // Local device only uploads deck_other with an extra card, plus has a tombstone for card_1
    final later = baseNow.add(const Duration(minutes: 5));
    final localSubset = CloudBackupData(
      version: 3,
      exportedAt: later,
      decks: [
        {
          'id': 'deck_other',
          'parentId': null,
          'groupName': 'Sains',
          'name': 'Biologi Updated',
          'createdAt': baseNow.toIso8601String(),
          'updatedAt': later.toIso8601String(),
          'isArchived': false,
        },
      ],
      flashcards: [
        {
          'id': 'card_3',
          'deckId': 'deck_other',
          'front': 'Mitokondria',
          'back': 'Powerhouse sel',
          'createdAt': baseNow.toIso8601String(),
          'updatedAt': later.toIso8601String(),
          'nextReviewAt': later.toIso8601String(),
        },
      ],
    );

    final merged = cloud.mergeWith(
      localSubset,
      extraDeletedCards: {'card_1': later.toIso8601String()},
      forceIncomingOverwrite: true,
      now: later,
    );

    // Untouched decks remain in cloud
    expect(merged.decks.map((d) => d['id']).toSet(), {
      'deck_parent',
      'deck_child',
      'deck_other',
    });
    expect(
      merged.decks.firstWhere((d) => d['id'] == 'deck_other')['name'],
      'Biologi Updated',
    );
    // card_1 deleted via tombstone, card_2 preserved, card_3 updated
    expect(merged.flashcards.map((c) => c['id']).toSet(), {'card_2', 'card_3'});
    expect(
      merged.flashcards.firstWhere((c) => c['id'] == 'card_3')['back'],
      'Powerhouse sel',
    );
  });

  test('SettingsRepository applies remote tombstones and collects deck subtree IDs cleanly', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final decksRepo = DecksRepository(db);
    final cardsRepo = FlashcardsRepository(db);
    final settingsRepo = SettingsRepository(db, prefs);

    final parent = await decksRepo.createDeck('Induk');
    final child = await decksRepo.createDeck('Anak', parentId: parent.id);
    final card = await cardsRepo.createFlashcard(
      deckId: child.id,
      front: 'Q1',
      back: 'A1',
    );

    final subtree = await decksRepo.collectDeckSubtreeAndCardIds(parent.id);
    expect(subtree.deckIds, {parent.id, child.id});
    expect(subtree.cardIds, {card.id});

    // Apply remote tombstone with future timestamp -> removes card locally
    final futureTs = DateTime.now().add(const Duration(minutes: 10)).toIso8601String();
    await settingsRepo.applyRemoteTombstones(
      deletedDecks: const {},
      deletedCards: {card.id: futureTs},
    );
    expect(await db.select(db.flashcards).get(), isEmpty);

    // Local tombstones persist and clear cleanly
    await settingsRepo.recordDeletedDecks([parent.id, child.id]);
    expect(settingsRepo.getDeletedDeckTombstones().keys.toSet(), {
      parent.id,
      child.id,
    });
    await settingsRepo.clearDeletedDecks([parent.id]);
    expect(settingsRepo.getDeletedDeckTombstones().keys.toSet(), {child.id});
  });
}

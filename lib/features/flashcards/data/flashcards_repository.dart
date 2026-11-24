import 'package:drift/drift.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:uuid/uuid.dart';

class FlashcardWithTags {
  final FlashcardEntry card;
  final List<TagEntry> tags;

  const FlashcardWithTags({required this.card, required this.tags});
}

class FlashcardsRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  FlashcardsRepository(this._db);

  Stream<List<FlashcardWithTags>> watchFlashcardsForDeck(String deckId) {
    final query = _db.select(_db.flashcards)
      ..where((f) => f.deckId.equals(deckId) & f.isArchived.equals(false))
      ..orderBy([(f) => OrderingTerm.desc(f.createdAt)]);

    return query.watch().asyncMap(_attachTagsBatch);
  }

  Future<List<String>> _getAllSubDeckIds(String rootDeckId) async {
    final allIds = <String>{rootDeckId};
    var currentLevel = [rootDeckId];

    while (currentLevel.isNotEmpty) {
      final children = await (_db.select(_db.decks)..where((d) => d.parentId.isIn(currentLevel))).get();
      if (children.isEmpty) break;
      final nextLevel = children.map((c) => c.id).where((id) => !allIds.contains(id)).toList();
      allIds.addAll(nextLevel);
      currentLevel = nextLevel;
    }
    return allIds.toList();
  }

  Future<List<FlashcardEntry>> getDueCards({
    String? deckId,
    List<String>? targetDeckIdsOverride,
    int limit = 50,
  }) async {
    final now = DateTime.now();
    final activeDecks = await (_db.select(
      _db.decks,
    )..where((d) => d.isArchived.equals(false))).get();
    final activeDeckIds = activeDecks.map((deck) => deck.id).toList();
    if (activeDeckIds.isEmpty) return [];

    List<String> targetDeckIds = targetDeckIdsOverride ?? activeDeckIds;
    if (targetDeckIdsOverride == null && deckId != null) {
      final familyIds = await _getAllSubDeckIds(deckId);
      targetDeckIds = familyIds.where((id) => activeDeckIds.contains(id)).toList();
      if (targetDeckIds.isEmpty) return [];
    }

    var query = _db.select(_db.flashcards)
      ..where(
        (f) =>
            f.isArchived.equals(false) &
            f.isSuspended.equals(false) &
            f.deckId.isIn(targetDeckIds) &
            (f.nextReviewAt.isSmallerOrEqualValue(now) |
                f.repetitionCount.equals(0)),
      );

    query = query
      ..orderBy([(f) => OrderingTerm.asc(f.nextReviewAt)])
      ..limit(limit);

    return query.get();
  }

  /// Retrieves all cards in a deck regardless of due date for Cram Mode / Free Review
  Future<List<FlashcardEntry>> getCardsForCramMode({
    String? deckId,
    List<String>? targetDeckIdsOverride,
    int limit = 100,
  }) async {
    final activeDecks = await (_db.select(
      _db.decks,
    )..where((d) => d.isArchived.equals(false))).get();
    final activeDeckIds = activeDecks.map((deck) => deck.id).toList();
    if (activeDeckIds.isEmpty) return [];

    List<String> targetDeckIds = targetDeckIdsOverride ?? activeDeckIds;
    if (targetDeckIdsOverride == null && deckId != null) {
      final familyIds = await _getAllSubDeckIds(deckId);
      targetDeckIds = familyIds.where((id) => activeDeckIds.contains(id)).toList();
      if (targetDeckIds.isEmpty) return [];
    }

    var query = _db.select(_db.flashcards)
      ..where(
        (f) =>
            f.isArchived.equals(false) &
            f.isSuspended.equals(false) &
            f.deckId.isIn(targetDeckIds),
      );

    query = query
      ..orderBy([(f) => OrderingTerm.asc(f.nextReviewAt)])
      ..limit(limit);

    return query.get();
  }

  Future<List<FlashcardWithTags>> searchFlashcards(String queryText) async {
    final trimmed = queryText.trim().toLowerCase();
    if (trimmed.isEmpty) return [];
    final pattern = '%$trimmed%';

    final cards =
        await (_db.select(_db.flashcards)..where(
              (f) =>
                  f.isArchived.equals(false) &
                  (f.front.lower().like(pattern) |
                      f.back.lower().like(pattern)),
            ))
            .get();

    return _attachTagsBatch(cards);
  }

  Future<FlashcardEntry> createFlashcard({
    required String deckId,
    required String front,
    required String back,
    List<String> tagNames = const [],
  }) async {
    final cleanFront = front.trim();
    final cleanBack = back.trim();

    if (cleanFront.isEmpty) {
      throw ArgumentError('Pertanyaan tidak boleh kosong');
    }
    if (cleanBack.isEmpty) {
      throw ArgumentError('Jawaban tidak boleh kosong');
    }

    // Cek duplikasi pertanyaan kartu dalam deck yang sama
    final existingQuery = _db.select(_db.flashcards)
      ..where(
        (f) =>
            f.deckId.equals(deckId) &
            f.front.lower().equals(cleanFront.toLowerCase()) &
            f.isArchived.equals(false),
      );
    final existing = await existingQuery.getSingleOrNull();
    if (existing != null) {
      throw ArgumentError('Kartu dengan pertanyaan "$cleanFront" sudah ada di deck ini');
    }

    final now = DateTime.now();
    final cardId = _uuid.v4();

    final card = FlashcardEntry(
      id: cardId,
      deckId: deckId,
      front: cleanFront,
      back: cleanBack,
      createdAt: now,
      updatedAt: now,
      nextReviewAt: now, // immediately available for first study
      lastReviewAt: null,
      repetitionCount: 0,
      intervalDays: 0,
      easeFactor: 2.5,
      isSuspended: false,
      isArchived: false,
    );

    await _db.into(_db.flashcards).insert(card);

    if (tagNames.isNotEmpty) {
      await _syncTags(cardId, tagNames);
    }

    return card;
  }

  Future<void> updateFlashcard({
    required String id,
    required String front,
    required String back,
    List<String> tagNames = const [],
  }) async {
    final cleanFront = front.trim();
    final cleanBack = back.trim();

    if (cleanFront.isEmpty) {
      throw ArgumentError('Pertanyaan tidak boleh kosong');
    }
    if (cleanBack.isEmpty) {
      throw ArgumentError('Jawaban tidak boleh kosong');
    }

    final currentCard = await (_db.select(_db.flashcards)..where((f) => f.id.equals(id))).getSingleOrNull();
    if (currentCard == null) {
      throw ArgumentError('Kartu tidak ditemukan');
    }

    // Cek duplikasi pertanyaan kartu dalam deck yang sama
    final existingQuery = _db.select(_db.flashcards)
      ..where(
        (f) =>
            f.deckId.equals(currentCard.deckId) &
            f.id.equals(id).not() &
            f.front.lower().equals(cleanFront.toLowerCase()) &
            f.isArchived.equals(false),
      );
    final existing = await existingQuery.getSingleOrNull();
    if (existing != null) {
      throw ArgumentError('Kartu dengan pertanyaan "$cleanFront" sudah ada di deck ini');
    }

    await (_db.update(_db.flashcards)..where((f) => f.id.equals(id))).write(
      FlashcardsCompanion(
        front: Value(cleanFront),
        back: Value(cleanBack),
        updatedAt: Value(DateTime.now()),
      ),
    );

    await _syncTags(id, tagNames);
  }

  Future<void> deleteFlashcard(String id) async {
    await (_db.delete(_db.flashcards)..where((f) => f.id.equals(id))).go();
  }

  /// Suspended cards remain visible and editable but are skipped while studying.
  Future<void> setFlashcardActive(String id, bool isActive) async {
    await (_db.update(_db.flashcards)..where((f) => f.id.equals(id))).write(
      FlashcardsCompanion(
        isSuspended: Value(!isActive),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Buries a flashcard until tomorrow morning (04:00) so it is skipped for the rest of today.
  Future<void> buryFlashcardUntilTomorrow(String id) async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 4);
    await (_db.update(_db.flashcards)..where((f) => f.id.equals(id))).write(
      FlashcardsCompanion(
        nextReviewAt: Value(tomorrow),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> addTagToCard(String cardId, String tagName) async {
    final cleanName = tagName.trim();
    if (cleanName.isEmpty) return;

    var tag = await (_db.select(
      _db.tags,
    )..where((t) => t.name.equals(cleanName))).getSingleOrNull();
    if (tag == null) {
      tag = TagEntry(
        id: _uuid.v4(),
        name: cleanName,
        createdAt: DateTime.now(),
      );
      await _db.into(_db.tags).insert(tag);
    }

    final existingRel = await (_db.select(_db.flashcardTags)
          ..where(
            (ft) => ft.flashcardId.equals(cardId) & ft.tagId.equals(tag!.id),
          ))
        .getSingleOrNull();
    if (existingRel == null) {
      await _db
          .into(_db.flashcardTags)
          .insert(FlashcardTagEntry(flashcardId: cardId, tagId: tag.id));
    }
  }

  Future<List<FlashcardWithTags>> queryGlobalFlashcards({
    String queryText = '',
    String statusFilter = 'all',
    String? deckId,
  }) async {
    final query = _db.select(_db.flashcards)
      ..where((f) {
        Expression<bool> condition = f.isArchived.equals(false);
        if (deckId != null && deckId.isNotEmpty) {
          condition = condition & f.deckId.equals(deckId);
        }
        return condition;
      })
      ..orderBy([(f) => OrderingTerm.desc(f.updatedAt)]);

    final cards = await query.get();
    final cardsWithTags = await _attachTagsBatch(cards);
    final now = DateTime.now();
    final normalizedQuery = queryText.trim().toLowerCase();

    final results = <FlashcardWithTags>[];
    for (final item in cardsWithTags) {
      final card = item.card;
      final tags = item.tags;

      if (normalizedQuery.isNotEmpty) {
        final inFront = card.front.toLowerCase().contains(normalizedQuery);
        final inBack = card.back.toLowerCase().contains(normalizedQuery);
        final inTags = tags.any(
          (t) => t.name.toLowerCase().contains(normalizedQuery),
        );
        if (!inFront && !inBack && !inTags) continue;
      }

      switch (statusFilter) {
        case 'due':
          final isDue =
              !card.isSuspended &&
              (card.nextReviewAt.isBefore(now) ||
                  card.nextReviewAt.isAtSameMomentAs(now) ||
                  card.repetitionCount == 0);
          if (!isDue) continue;
          break;
        case 'new':
          final isNew = card.repetitionCount == 0 && card.lastReviewAt == null;
          if (!isNew) continue;
          break;
        case 'suspended':
          if (!card.isSuspended) continue;
          break;
        case 'leech':
          final hasLeechTag = tags.any(
            (t) => t.name.trim().toLowerCase() == 'leech',
          );
          final lowEase = card.easeFactor <= 1.5;
          if (!hasLeechTag && !lowEase) continue;
          break;
        case 'all':
        default:
          break;
      }

      results.add(item);
    }

    return results;
  }

  Future<int> bulkMoveFlashcards(
    List<String> cardIds,
    String targetDeckId,
  ) async {
    if (cardIds.isEmpty) return 0;
    return (_db.update(_db.flashcards)..where((f) => f.id.isIn(cardIds))).write(
      FlashcardsCompanion(
        deckId: Value(targetDeckId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> bulkSetSuspended(List<String> cardIds, bool isSuspended) async {
    if (cardIds.isEmpty) return 0;
    return (_db.update(_db.flashcards)..where((f) => f.id.isIn(cardIds))).write(
      FlashcardsCompanion(
        isSuspended: Value(isSuspended),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> bulkAddTag(List<String> cardIds, String tagName) async {
    final cleanName = tagName.trim();
    if (cardIds.isEmpty || cleanName.isEmpty) return 0;
    await _db.transaction(() async {
      for (final cardId in cardIds) {
        await addTagToCard(cardId, cleanName);
      }
    });
    return cardIds.length;
  }

  Future<int> bulkDeleteFlashcards(List<String> cardIds) async {
    if (cardIds.isEmpty) return 0;
    return _db.transaction(() async {
      await (_db.delete(_db.flashcardTags)
            ..where((ft) => ft.flashcardId.isIn(cardIds)))
          .go();
      return (_db.delete(_db.flashcards)..where((f) => f.id.isIn(cardIds))).go();
    });
  }

  Future<int> bulkFindAndReplace({
    required String findText,
    required String replaceText,
    List<String>? cardIds,
    bool caseSensitive = false,
  }) async {
    if (findText.isEmpty) return 0;
    final pattern = RegExp(
      RegExp.escape(findText),
      caseSensitive: caseSensitive,
    );

    final query = _db.select(_db.flashcards)
      ..where((f) {
        Expression<bool> condition = f.isArchived.equals(false);
        if (cardIds != null && cardIds.isNotEmpty) {
          condition = condition & f.id.isIn(cardIds);
        }
        return condition;
      });

    final cards = await query.get();
    final now = DateTime.now();
    int updatedCount = 0;

    await _db.transaction(() async {
      for (final card in cards) {
        final newFront = card.front.replaceAll(pattern, replaceText);
        final newBack = card.back.replaceAll(pattern, replaceText);
        if (newFront != card.front || newBack != card.back) {
          await (_db.update(_db.flashcards)..where((f) => f.id.equals(card.id)))
              .write(
            FlashcardsCompanion(
              front: Value(newFront),
              back: Value(newBack),
              updatedAt: Value(now),
            ),
          );
          updatedCount++;
        }
      }
    });

    return updatedCount;
  }

  Future<List<FlashcardWithTags>> _attachTagsBatch(
    List<FlashcardEntry> cards,
  ) async {
    if (cards.isEmpty) return [];

    const chunkSize = 450;
    final cardIds = cards.map((c) => c.id).toList();
    final rels = <FlashcardTagEntry>[];
    for (var i = 0; i < cardIds.length; i += chunkSize) {
      final slice = cardIds.sublist(
        i,
        (i + chunkSize).clamp(0, cardIds.length),
      );
      final chunkRels = await (_db.select(
        _db.flashcardTags,
      )..where((ft) => ft.flashcardId.isIn(slice))).get();
      rels.addAll(chunkRels);
    }

    if (rels.isEmpty) {
      return cards
          .map((c) => FlashcardWithTags(card: c, tags: const []))
          .toList();
    }

    final uniqueTagIds = rels.map((r) => r.tagId).toSet().toList();
    final tagMap = <String, TagEntry>{};
    for (var i = 0; i < uniqueTagIds.length; i += chunkSize) {
      final slice = uniqueTagIds.sublist(
        i,
        (i + chunkSize).clamp(0, uniqueTagIds.length),
      );
      final chunkTags = await (_db.select(
        _db.tags,
      )..where((t) => t.id.isIn(slice))).get();
      for (final t in chunkTags) {
        tagMap[t.id] = t;
      }
    }

    final tagsByCard = <String, List<TagEntry>>{};
    for (final rel in rels) {
      final tag = tagMap[rel.tagId];
      if (tag != null) {
        tagsByCard.putIfAbsent(rel.flashcardId, () => []).add(tag);
      }
    }

    return cards
        .map(
          (card) => FlashcardWithTags(
            card: card,
            tags: tagsByCard[card.id] ?? const [],
          ),
        )
        .toList();
  }

  Future<void> _syncTags(String cardId, List<String> tagNames) async {
    // 1. Remove old relations
    await (_db.delete(
      _db.flashcardTags,
    )..where((ft) => ft.flashcardId.equals(cardId))).go();

    for (final rawName in tagNames) {
      final name = rawName.trim();
      if (name.isEmpty) continue;

      // Find or create tag
      var tag = await (_db.select(
        _db.tags,
      )..where((t) => t.name.equals(name))).getSingleOrNull();
      if (tag == null) {
        tag = TagEntry(id: _uuid.v4(), name: name, createdAt: DateTime.now());
        await _db.into(_db.tags).insert(tag);
      }

      await _db
          .into(_db.flashcardTags)
          .insert(FlashcardTagEntry(flashcardId: cardId, tagId: tag.id));
    }
  }
}

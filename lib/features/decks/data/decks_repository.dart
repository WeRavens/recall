import 'package:drift/drift.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:uuid/uuid.dart';

class DeckWithCount {
  final DeckEntry deck;
  final int totalCards;
  final int dueCards;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;

  const DeckWithCount({
    required this.deck,
    required this.totalCards,
    required this.dueCards,
    this.lastReviewedAt,
    this.nextReviewAt,
  });
}

class DecksRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  DecksRepository(this._db);

  DeckWithCount _buildDeckWithCount(
    DeckEntry deck,
    List<FlashcardEntry> cards,
    DateTime now,
  ) {
    final totalCards = cards.length;
    final dueCards = deck.isArchived
        ? 0
        : cards
              .where(
                (c) =>
                    !c.isSuspended &&
                    (c.nextReviewAt.isBefore(now) ||
                        c.nextReviewAt.isAtSameMomentAs(now) ||
                        c.repetitionCount == 0),
              )
              .length;

    DateTime? latestReviewed;
    DateTime? earliestNext;

    for (final c in cards) {
      if (c.lastReviewAt != null &&
          (latestReviewed == null || c.lastReviewAt!.isAfter(latestReviewed))) {
        latestReviewed = c.lastReviewAt;
      }
      if (!c.isSuspended &&
          (earliestNext == null || c.nextReviewAt.isBefore(earliestNext))) {
        earliestNext = c.nextReviewAt;
      }
    }

    return DeckWithCount(
      deck: deck,
      totalCards: totalCards,
      dueCards: dueCards,
      lastReviewedAt: latestReviewed,
      nextReviewAt: earliestNext,
    );
  }

  Stream<List<DeckWithCount>> watchDecksWithCounts({
    bool onlyRootDecks = true,
  }) {
    return _db
        .customSelect('SELECT 1', readsFrom: {_db.decks, _db.flashcards})
        .watch()
        .asyncMap((_) async {
          final now = DateTime.now();
          final query = _db.select(_db.decks);
          if (onlyRootDecks) {
            query.where((d) => d.parentId.isNull());
          }
          final decks = await query.get();

          final results = <DeckWithCount>[];
          for (final deck in decks) {
            final deckIds = await _getAllDescendantDeckIds(deck.id);
            final cards =
                await (_db.select(_db.flashcards)..where(
                      (f) => f.deckId.isIn(deckIds) & f.isArchived.equals(false),
                    ))
                    .get();
            results.add(_buildDeckWithCount(deck, cards, now));
          }
          return results;
        });
  }

  Stream<DeckWithCount?> watchDeckWithCount(String deckId) {
    return _db
        .customSelect('SELECT 1', readsFrom: {_db.decks, _db.flashcards})
        .watch()
        .asyncMap((_) async {
          final deck = await (_db.select(
            _db.decks,
          )..where((d) => d.id.equals(deckId))).getSingleOrNull();
          if (deck == null) return null;

          final now = DateTime.now();
          final deckIds = await _getAllDescendantDeckIds(deck.id);
          final cards =
              await (_db.select(_db.flashcards)..where(
                    (f) => f.deckId.isIn(deckIds) & f.isArchived.equals(false),
                  ))
                  .get();
          return _buildDeckWithCount(deck, cards, now);
        });
  }

  Future<List<String>> _getAllDescendantDeckIds(String rootDeckId) async {
    final allIds = <String>{rootDeckId};
    var currentLevel = [rootDeckId];

    while (currentLevel.isNotEmpty) {
      final children = await (_db.select(
        _db.decks,
      )..where((d) => d.parentId.isIn(currentLevel))).get();
      if (children.isEmpty) break;
      final nextLevel = children
          .map((c) => c.id)
          .where((id) => !allIds.contains(id))
          .toList();
      allIds.addAll(nextLevel);
      currentLevel = nextLevel;
    }
    return allIds.toList();
  }

  Stream<List<DeckWithCount>> watchSubDecksWithCounts(String parentDeckId) {
    return _db
        .customSelect('SELECT 1', readsFrom: {_db.decks, _db.flashcards})
        .watch()
        .asyncMap((_) async {
          final now = DateTime.now();
          final allIds = await _getAllDescendantDeckIds(parentDeckId);
          final subDeckIds = allIds.where((id) => id != parentDeckId).toList();
          if (subDeckIds.isEmpty) return <DeckWithCount>[];

          final decks = await (_db.select(
            _db.decks,
          )..where((d) => d.id.isIn(subDeckIds))).get();

          final results = <DeckWithCount>[];
          for (final deck in decks) {
            final cards =
                await (_db.select(_db.flashcards)..where(
                      (f) =>
                          f.deckId.equals(deck.id) & f.isArchived.equals(false),
                    ))
                    .get();
            results.add(_buildDeckWithCount(deck, cards, now));
          }
          return results;
        });
  }

  Future<List<DeckEntry>> getSubDecks(String parentDeckId) {
    return (_db.select(
      _db.decks,
    )..where((d) => d.parentId.equals(parentDeckId))).get();
  }

  Future<DeckEntry?> getDeckById(String id) {
    return (_db.select(
      _db.decks,
    )..where((d) => d.id.equals(id))).getSingleOrNull();
  }

  Future<DeckWithCount?> findActiveRootDeckByName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final candidates = await (_db.select(_db.decks)
          ..where(
            (d) =>
                d.parentId.isNull() &
                d.isArchived.equals(false) &
                d.name.equals(trimmed),
          ))
        .get();
    if (candidates.isEmpty) return null;
    final deck = candidates.first;
    final deckIds = await _getAllDescendantDeckIds(deck.id);
    final cards = await (_db.select(_db.flashcards)
          ..where((f) => f.deckId.isIn(deckIds) & f.isArchived.equals(false)))
        .get();
    return _buildDeckWithCount(deck, cards, DateTime.now());
  }

  Future<DeckEntry> createDeck(
    String name, {
    String? parentId,
    String groupName = 'Umum',
    String? description,
    String? coverImagePath,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama deck tidak boleh kosong');
    }

    final trimmedGroup = groupName.trim().isEmpty ? 'Umum' : groupName.trim();
    final trimmedCoverPath = coverImagePath?.trim();
    final resolvedCoverPath =
        trimmedCoverPath == null || trimmedCoverPath.isEmpty
        ? (parentId == null ? DeckWallpapers.randomDefault() : null)
        : trimmedCoverPath;

    // Cek duplikasi nama deck atau sub-deck
    final existingQuery = _db.select(_db.decks)
      ..where((d) {
        final sameParent = parentId == null
            ? d.parentId.isNull()
            : d.parentId.equals(parentId);
        return sameParent &
            d.name.lower().equals(trimmedName.toLowerCase()) &
            d.isArchived.equals(false);
      });
    final existing = await existingQuery.getSingleOrNull();
    if (existing != null) {
      final type = parentId == null ? 'Deck' : 'Sub-deck';
      throw ArgumentError('$type dengan nama "$trimmedName" sudah ada');
    }

    final now = DateTime.now();
    final deck = DeckEntry(
      id: _uuid.v4(),
      parentId: parentId,
      groupName: trimmedGroup,
      name: trimmedName,
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
      coverImagePath: resolvedCoverPath,
      createdAt: now,
      updatedAt: now,
      isArchived: false,
    );

    await _db.into(_db.decks).insert(deck);
    return deck;
  }

  Future<void> updateDeck(
    String id,
    String name, {
    String? groupName,
    String? description,
    String? coverImagePath,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama deck tidak boleh kosong');
    }

    final currentDeck = await getDeckById(id);
    if (currentDeck == null) {
      throw ArgumentError('Deck tidak ditemukan');
    }

    // Cek duplikasi nama pada deck atau sub-deck lain
    final existingQuery = _db.select(_db.decks)
      ..where((d) {
        final sameParent = currentDeck.parentId == null
            ? d.parentId.isNull()
            : d.parentId.equals(currentDeck.parentId!);
        return sameParent &
            d.id.equals(id).not() &
            d.name.lower().equals(trimmedName.toLowerCase()) &
            d.isArchived.equals(false);
      });
    final existing = await existingQuery.getSingleOrNull();
    if (existing != null) {
      final type = currentDeck.parentId == null ? 'Deck' : 'Sub-deck';
      throw ArgumentError('$type dengan nama "$trimmedName" sudah ada');
    }

    await (_db.update(_db.decks)..where((d) => d.id.equals(id))).write(
      DecksCompanion(
        name: Value(trimmedName),
        groupName: groupName != null
            ? Value(groupName.trim().isEmpty ? 'Umum' : groupName.trim())
            : const Value.absent(),
        description: Value(
          description?.trim().isEmpty == true ? null : description?.trim(),
        ),
        coverImagePath: Value(
          coverImagePath?.trim().isEmpty == true
              ? null
              : coverImagePath?.trim(),
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateDeckGroup(String id, String groupName) async {
    final trimmedGroup = groupName.trim().isEmpty ? 'Umum' : groupName.trim();
    await (_db.update(_db.decks)..where((d) => d.id.equals(id))).write(
      DecksCompanion(
        groupName: Value(trimmedGroup),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Renames all decks belonging to [oldGroupName] to [newGroupName].
  /// Returns the normalized new name, or null when invalid/unchanged.
  Future<String?> renameGroup(String oldGroupName, String newGroupName) async {
    final oldTrimmed = oldGroupName.trim();
    final newTrimmed = newGroupName.trim();
    if (oldTrimmed.isEmpty ||
        newTrimmed.isEmpty ||
        oldTrimmed == 'Umum' ||
        oldTrimmed == newTrimmed) {
      return null;
    }
    await (_db.update(_db.decks)..where((d) => d.groupName.equals(oldTrimmed)))
        .write(
          DecksCompanion(
            groupName: Value(newTrimmed),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return newTrimmed;
  }

  Future<List<String>> getAllGroups() async {
    final query = _db.selectOnly(_db.decks, distinct: true)
      ..addColumns([_db.decks.groupName])
      ..where(_db.decks.isArchived.equals(false));
    final rows = await query.get();
    final groups = rows
        .map((r) => r.read(_db.decks.groupName))
        .whereType<String>()
        .toSet();
    if (groups.isEmpty) groups.add('Umum');
    return groups.toList()..sort();
  }

  Future<({Set<String> deckIds, Set<String> cardIds})>
      collectDeckSubtreeAndCardIds(String rootDeckId) async {
    final allDecks = await _db.select(_db.decks).get();
    final childrenByParent = <String, List<String>>{};
    for (final d in allDecks) {
      if (d.parentId != null) {
        childrenByParent.putIfAbsent(d.parentId!, () => []).add(d.id);
      }
    }

    final collectedDeckIds = <String>{rootDeckId};
    final queue = <String>[rootDeckId];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      final children = childrenByParent[current] ?? const [];
      for (final childId in children) {
        if (collectedDeckIds.add(childId)) {
          queue.add(childId);
        }
      }
    }

    final cards = await (_db.select(_db.flashcards)
          ..where((c) => c.deckId.isIn(collectedDeckIds.toList())))
        .get();
    final collectedCardIds = cards.map((c) => c.id).toSet();
    return (deckIds: collectedDeckIds, cardIds: collectedCardIds);
  }

  Future<void> deleteDeck(String id) async {
    // Delete deck; foreign key cascade will delete cards and logs
    await (_db.delete(_db.decks)..where((d) => d.id.equals(id))).go();
  }

  /// Keeps the deck and its cards intact while excluding it from study queues.
  Future<void> setDeckActive(String id, bool isActive) async {
    await (_db.update(_db.decks)..where((d) => d.id.equals(id))).write(
      DecksCompanion(
        isArchived: Value(!isActive),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CloudSyncResult {
  final int mergedCards;
  final int uploadedDecks;
  final DateTime syncedAt;

  const CloudSyncResult({
    required this.mergedCards,
    this.uploadedDecks = 0,
    required this.syncedAt,
  });
}

class CloudDeckSummary {
  final String id;
  final String? parentId;
  final String name;
  final String groupName;
  final int cardCount;
  final DateTime updatedAt;

  const CloudDeckSummary({
    required this.id,
    required this.parentId,
    required this.name,
    required this.groupName,
    required this.cardCount,
    required this.updatedAt,
  });

  bool get isSubDeck => parentId != null && parentId!.isNotEmpty;
}

class CloudCardSummary {
  final String id;
  final String deckId;
  final String front;
  final String back;
  final DateTime updatedAt;

  const CloudCardSummary({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    required this.updatedAt,
  });
}

/// Immutable, unit-testable representation of a gzip-chunked Cloud Backup (v2/v3).
class CloudBackupData {
  final int version;
  final DateTime exportedAt;
  final List<Map<String, dynamic>> decks;
  final List<Map<String, dynamic>> flashcards;
  final List<Map<String, dynamic>> tags;
  final List<Map<String, dynamic>> flashcardTags;
  final List<Map<String, dynamic>> studySessions;
  final List<Map<String, dynamic>> reviewLogs;
  final Map<String, String> deletedDecks;
  final Map<String, String> deletedFlashcards;

  const CloudBackupData({
    this.version = 3,
    required this.exportedAt,
    this.decks = const [],
    this.flashcards = const [],
    this.tags = const [],
    this.flashcardTags = const [],
    this.studySessions = const [],
    this.reviewLogs = const [],
    this.deletedDecks = const {},
    this.deletedFlashcards = const {},
  });

  factory CloudBackupData.empty([DateTime? now]) => CloudBackupData(
        version: 3,
        exportedAt: now ?? DateTime.now(),
      );

  factory CloudBackupData.fromJsonString(String jsonStr) {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format JSON tidak valid');
    }

    List<Map<String, dynamic>> parseList(Object? raw) {
      if (raw is! List) return [];
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }

    Map<String, String> parseStringMap(Object? raw) {
      if (raw is! Map) return {};
      final res = <String, String>{};
      for (final entry in raw.entries) {
        if (entry.key is String && entry.value is String) {
          res[entry.key as String] = entry.value as String;
        }
      }
      return res;
    }

    return CloudBackupData(
      version: (decoded['version'] as int?) ?? 2,
      exportedAt:
          _parseDateOrNull(decoded['exported_at']) ?? DateTime.now(),
      decks: parseList(decoded['decks']),
      flashcards: parseList(decoded['flashcards']),
      tags: parseList(decoded['tags']),
      flashcardTags: parseList(decoded['flashcard_tags']),
      studySessions: parseList(decoded['study_sessions']),
      reviewLogs: parseList(decoded['review_logs']),
      deletedDecks: parseStringMap(decoded['deleted_decks']),
      deletedFlashcards: parseStringMap(decoded['deleted_flashcards']),
    );
  }

  static DateTime? _parseDateOrNull(Object? value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool get isEmpty => decks.isEmpty && flashcards.isEmpty;

  Map<String, dynamic> toMap() => {
        'version': 3,
        'exported_at': exportedAt.toIso8601String(),
        'decks': decks,
        'flashcards': flashcards,
        'tags': tags,
        'flashcard_tags': flashcardTags,
        'study_sessions': studySessions,
        'review_logs': reviewLogs,
        if (deletedDecks.isNotEmpty) 'deleted_decks': deletedDecks,
        if (deletedFlashcards.isNotEmpty)
          'deleted_flashcards': deletedFlashcards,
      };

  String toJsonString() => jsonEncode(toMap());

  List<CloudDeckSummary> summarizeDecks() {
    final counts = <String, int>{};
    for (final c in flashcards) {
      final deckId = c['deckId'] as String?;
      if (deckId != null) {
        counts[deckId] = (counts[deckId] ?? 0) + 1;
      }
    }
    final list = <CloudDeckSummary>[];
    for (final d in decks) {
      final id = d['id'] as String?;
      final name = d['name'] as String?;
      if (id == null || name == null) continue;
      list.add(
        CloudDeckSummary(
          id: id,
          parentId: d['parentId'] as String?,
          name: name,
          groupName: (d['groupName'] as String?)?.isNotEmpty == true
              ? d['groupName'] as String
              : 'Umum',
          cardCount: counts[id] ?? 0,
          updatedAt: _parseDateOrNull(d['updatedAt']) ?? exportedAt,
        ),
      );
    }
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  List<CloudCardSummary> cardsForDeck(String deckId) {
    return flashcards
        .where((c) => c['deckId'] == deckId)
        .map(
          (c) => CloudCardSummary(
            id: c['id'] as String? ?? '',
            deckId: deckId,
            front: c['front'] as String? ?? '',
            back: c['back'] as String? ?? '',
            updatedAt: _parseDateOrNull(c['updatedAt']) ?? exportedAt,
          ),
        )
        .where((c) => c.id.isNotEmpty)
        .toList();
  }

  /// Expands [seedDeckIds] with ancestor parent decks and/or descendant sub-decks.
  Set<String> expandDeckIds(
    Set<String> seedDeckIds, {
    bool includeAncestors = true,
    bool includeDescendants = false,
  }) {
    final deckById = <String, Map<String, dynamic>>{};
    final childrenByParent = <String, List<String>>{};
    for (final d in decks) {
      final id = d['id'] as String?;
      if (id == null) continue;
      deckById[id] = d;
      final parentId = d['parentId'] as String?;
      if (parentId != null && parentId.isNotEmpty) {
        childrenByParent.putIfAbsent(parentId, () => []).add(id);
      }
    }

    final expanded = <String>{...seedDeckIds.where(deckById.containsKey)};

    if (includeAncestors) {
      final queue = expanded.toList();
      while (queue.isNotEmpty) {
        final current = queue.removeLast();
        final parentId = deckById[current]?['parentId'] as String?;
        if (parentId != null &&
            parentId.isNotEmpty &&
            deckById.containsKey(parentId) &&
            expanded.add(parentId)) {
          queue.add(parentId);
        }
      }
    }

    if (includeDescendants) {
      final queue = expanded.toList();
      while (queue.isNotEmpty) {
        final current = queue.removeLast();
        for (final childId in childrenByParent[current] ?? const <String>[]) {
          if (expanded.add(childId)) {
            queue.add(childId);
          }
        }
      }
    }

    return expanded;
  }

  /// Extracts a clean subset backup containing only [selectedDeckIds] (and any required relations).
  /// Ancestor parent decks are included in `decks` for hierarchy integrity without pulling their own cards
  /// unless they were also explicitly selected.
  CloudBackupData extractSubsetForDecks(
    Set<String> selectedDeckIds, {
    bool includeAncestors = true,
    bool includeDescendants = false,
  }) {
    final contentDeckIds = expandDeckIds(
      selectedDeckIds,
      includeAncestors: false,
      includeDescendants: includeDescendants,
    );
    final tableDeckIds = includeAncestors
        ? expandDeckIds(
            contentDeckIds,
            includeAncestors: true,
            includeDescendants: false,
          )
        : contentDeckIds;

    final subsetDecks = decks
        .where((d) => tableDeckIds.contains(d['id']))
        .map((d) => Map<String, dynamic>.from(d))
        .toList();
    final subsetCards = flashcards
        .where((c) => contentDeckIds.contains(c['deckId']))
        .map((c) => Map<String, dynamic>.from(c))
        .toList();
    final cardIds = subsetCards.map((c) => c['id']).toSet();

    final subsetCardTags = flashcardTags
        .where((ct) => cardIds.contains(ct['flashcardId']))
        .map((ct) => Map<String, dynamic>.from(ct))
        .toList();
    final tagIds = subsetCardTags.map((ct) => ct['tagId']).toSet();
    final subsetTags = tags
        .where((t) => tagIds.contains(t['id']))
        .map((t) => Map<String, dynamic>.from(t))
        .toList();

    final subsetSessions = studySessions
        .where(
          (s) => s['deckId'] != null && contentDeckIds.contains(s['deckId']),
        )
        .map((s) => Map<String, dynamic>.from(s))
        .toList();
    final sessionIds = subsetSessions.map((s) => s['id']).toSet();
    final subsetLogs = reviewLogs
        .where(
          (r) =>
              cardIds.contains(r['flashcardId']) &&
              (r['sessionId'] == null || sessionIds.contains(r['sessionId'])),
        )
        .map((r) => Map<String, dynamic>.from(r))
        .toList();

    return CloudBackupData(
      version: 3,
      exportedAt: DateTime.now(),
      decks: subsetDecks,
      flashcards: subsetCards,
      tags: subsetTags,
      flashcardTags: subsetCardTags,
      studySessions: subsetSessions,
      reviewLogs: subsetLogs,
    );
  }

  /// Returns a copy with [deckIds] (plus all their descendant sub-decks & cards) removed.
  CloudBackupData withRemovedDecks(
    Set<String> deckIds, {
    bool recordTombstone = true,
    DateTime? now,
  }) {
    if (deckIds.isEmpty) return this;
    final expandedDeckIds = expandDeckIds(
      deckIds,
      includeAncestors: false,
      includeDescendants: true,
    );
    if (expandedDeckIds.isEmpty) return this;

    final removedCardIds = flashcards
        .where((c) => expandedDeckIds.contains(c['deckId']))
        .map((c) => c['id'] as String?)
        .whereType<String>()
        .toSet();

    final nextDecks = decks
        .where((d) => !expandedDeckIds.contains(d['id']))
        .toList();
    final nextCards = flashcards
        .where((c) => !expandedDeckIds.contains(c['deckId']))
        .toList();
    final remainingCardIds = nextCards.map((c) => c['id']).toSet();

    final nextSessions = studySessions
        .where(
          (s) => s['deckId'] == null || !expandedDeckIds.contains(s['deckId']),
        )
        .toList();
    final nextLogs = reviewLogs
        .where((r) => remainingCardIds.contains(r['flashcardId']))
        .toList();
    final nextCardTags = flashcardTags
        .where((ct) => remainingCardIds.contains(ct['flashcardId']))
        .toList();
    final usedTagIds = nextCardTags.map((ct) => ct['tagId']).toSet();
    final nextTags = tags.where((t) => usedTagIds.contains(t['id'])).toList();

    final nextDeletedDecks = Map<String, String>.from(deletedDecks);
    final nextDeletedCards = Map<String, String>.from(deletedFlashcards);
    if (recordTombstone) {
      final ts = (now ?? DateTime.now()).toIso8601String();
      for (final id in expandedDeckIds) {
        nextDeletedDecks[id] = ts;
      }
      for (final id in removedCardIds) {
        nextDeletedCards[id] = ts;
      }
    }

    return CloudBackupData(
      version: 3,
      exportedAt: now ?? DateTime.now(),
      decks: nextDecks,
      flashcards: nextCards,
      tags: nextTags,
      flashcardTags: nextCardTags,
      studySessions: nextSessions,
      reviewLogs: nextLogs,
      deletedDecks: nextDeletedDecks,
      deletedFlashcards: nextDeletedCards,
    );
  }

  /// Returns a copy with [cardIds] and their tag/review relations removed.
  CloudBackupData withRemovedFlashcards(
    Set<String> cardIds, {
    bool recordTombstone = true,
    DateTime? now,
  }) {
    if (cardIds.isEmpty) return this;
    final nextCards = flashcards
        .where((c) => !cardIds.contains(c['id']))
        .toList();
    final remainingCardIds = nextCards.map((c) => c['id']).toSet();
    final nextLogs = reviewLogs
        .where((r) => remainingCardIds.contains(r['flashcardId']))
        .toList();
    final nextCardTags = flashcardTags
        .where((ct) => remainingCardIds.contains(ct['flashcardId']))
        .toList();
    final usedTagIds = nextCardTags.map((ct) => ct['tagId']).toSet();
    final nextTags = tags.where((t) => usedTagIds.contains(t['id'])).toList();

    final nextDeletedCards = Map<String, String>.from(deletedFlashcards);
    if (recordTombstone) {
      final ts = (now ?? DateTime.now()).toIso8601String();
      for (final id in cardIds) {
        nextDeletedCards[id] = ts;
      }
    }

    return CloudBackupData(
      version: 3,
      exportedAt: now ?? DateTime.now(),
      decks: decks,
      flashcards: nextCards,
      tags: nextTags,
      flashcardTags: nextCardTags,
      studySessions: studySessions,
      reviewLogs: nextLogs,
      deletedDecks: deletedDecks,
      deletedFlashcards: nextDeletedCards,
    );
  }

  /// Merges [incoming] into this backup while respecting `updatedAt` timestamps
  /// and removing any deck/card whose combined tombstone is at least as new.
  ///
  /// When [forceIncomingOverwrite] is true (e.g. an explicit user upload of selected decks),
  /// matching IDs in [incoming] win and clear their tombstones if present.
  CloudBackupData mergeWith(
    CloudBackupData incoming, {
    Map<String, String> extraDeletedDecks = const {},
    Map<String, String> extraDeletedCards = const {},
    bool forceIncomingOverwrite = false,
    DateTime? now,
  }) {
    final mergedDeletedDecks = _mergeTombstones([
      deletedDecks,
      incoming.deletedDecks,
      extraDeletedDecks,
    ]);
    final mergedDeletedCards = _mergeTombstones([
      deletedFlashcards,
      incoming.deletedFlashcards,
      extraDeletedCards,
    ]);

    if (forceIncomingOverwrite) {
      for (final d in incoming.decks) {
        mergedDeletedDecks.remove(d['id']);
      }
      for (final c in incoming.flashcards) {
        mergedDeletedCards.remove(c['id']);
      }
    }

    final deckMap = <String, Map<String, dynamic>>{};
    for (final d in decks) {
      final id = d['id'] as String?;
      if (id != null) deckMap[id] = Map<String, dynamic>.from(d);
    }
    for (final d in incoming.decks) {
      final id = d['id'] as String?;
      if (id == null) continue;
      final existing = deckMap[id];
      if (existing == null || forceIncomingOverwrite) {
        deckMap[id] = Map<String, dynamic>.from(d);
      } else {
        final existingUpd = _parseDateOrNull(existing['updatedAt']);
        final incomingUpd = _parseDateOrNull(d['updatedAt']);
        if (incomingUpd != null &&
            (existingUpd == null || incomingUpd.isAfter(existingUpd))) {
          deckMap[id] = Map<String, dynamic>.from(d);
        }
      }
    }

    // Drop decks that were deleted after (or at) their last updatedAt
    deckMap.removeWhere((id, d) {
      final delStr = mergedDeletedDecks[id];
      if (delStr == null) return false;
      final delAt = DateTime.tryParse(delStr);
      final updAt = _parseDateOrNull(d['updatedAt']);
      if (delAt == null) return false;
      return updAt == null || !updAt.isAfter(delAt);
    });
    // Also drop orphaned sub-decks whose parentId disappeared
    bool removedOrphan;
    do {
      removedOrphan = false;
      final validIds = deckMap.keys.toSet();
      deckMap.removeWhere((_, d) {
        final parentId = d['parentId'] as String?;
        if (parentId != null &&
            parentId.isNotEmpty &&
            !validIds.contains(parentId)) {
          removedOrphan = true;
          return true;
        }
        return false;
      });
    } while (removedOrphan);

    final validDeckIds = deckMap.keys.toSet();

    final cardMap = <String, Map<String, dynamic>>{};
    for (final c in flashcards) {
      final id = c['id'] as String?;
      if (id != null && validDeckIds.contains(c['deckId'])) {
        cardMap[id] = Map<String, dynamic>.from(c);
      }
    }
    for (final c in incoming.flashcards) {
      final id = c['id'] as String?;
      final deckId = c['deckId'] as String?;
      if (id == null || deckId == null || !validDeckIds.contains(deckId)) {
        continue;
      }
      final existing = cardMap[id];
      if (existing == null || forceIncomingOverwrite) {
        cardMap[id] = Map<String, dynamic>.from(c);
      } else {
        final existingUpd = _parseDateOrNull(existing['updatedAt']);
        final incomingUpd = _parseDateOrNull(c['updatedAt']);
        if (incomingUpd != null &&
            (existingUpd == null || incomingUpd.isAfter(existingUpd))) {
          cardMap[id] = Map<String, dynamic>.from(c);
        }
      }
    }

    cardMap.removeWhere((id, c) {
      final delStr = mergedDeletedCards[id];
      if (delStr == null) return false;
      final delAt = DateTime.tryParse(delStr);
      final updAt = _parseDateOrNull(c['updatedAt']);
      if (delAt == null) return false;
      return updAt == null || !updAt.isAfter(delAt);
    });

    final validCardIds = cardMap.keys.toSet();

    final tagMap = <String, Map<String, dynamic>>{};
    for (final t in [...tags, ...incoming.tags]) {
      final id = t['id'] as String?;
      if (id != null) tagMap[id] = Map<String, dynamic>.from(t);
    }

    final cardTagMap = <String, Map<String, dynamic>>{};
    for (final ct in [...flashcardTags, ...incoming.flashcardTags]) {
      final cardId = ct['flashcardId'] as String?;
      final tagId = ct['tagId'] as String?;
      if (cardId != null &&
          tagId != null &&
          validCardIds.contains(cardId) &&
          tagMap.containsKey(tagId)) {
        cardTagMap['$cardId|$tagId'] = Map<String, dynamic>.from(ct);
      }
    }

    final sessionMap = <String, Map<String, dynamic>>{};
    for (final s in [...studySessions, ...incoming.studySessions]) {
      final id = s['id'] as String?;
      final deckId = s['deckId'] as String?;
      if (id == null) continue;
      if (deckId != null && !validDeckIds.contains(deckId)) continue;
      sessionMap[id] = Map<String, dynamic>.from(s);
    }

    final logMap = <String, Map<String, dynamic>>{};
    for (final r in [...reviewLogs, ...incoming.reviewLogs]) {
      final id = r['id'] as String?;
      final cardId = r['flashcardId'] as String?;
      final sessionId = r['sessionId'] as String?;
      if (id == null || cardId == null || !validCardIds.contains(cardId)) {
        continue;
      }
      if (sessionId != null && !sessionMap.containsKey(sessionId)) continue;
      logMap[id] = Map<String, dynamic>.from(r);
    }

    return CloudBackupData(
      version: 3,
      exportedAt: now ?? DateTime.now(),
      decks: deckMap.values.toList(),
      flashcards: cardMap.values.toList(),
      tags: tagMap.values.toList(),
      flashcardTags: cardTagMap.values.toList(),
      studySessions: sessionMap.values.toList(),
      reviewLogs: logMap.values.toList(),
      deletedDecks: mergedDeletedDecks,
      deletedFlashcards: mergedDeletedCards,
    );
  }

  static Map<String, String> _mergeTombstones(
    List<Map<String, String>> maps,
  ) {
    final result = <String, String>{};
    for (final m in maps) {
      for (final entry in m.entries) {
        final current = result[entry.key];
        if (current == null || entry.value.compareTo(current) > 0) {
          result[entry.key] = entry.value;
        }
      }
    }
    return result;
  }
}

class CloudSyncService {
  static const _lastSyncKey = 'last_cloud_sync_iso';
  static const int _chunkSize = 500000;

  final SharedPreferences _prefs;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CloudSyncService(this._prefs);

  String? getLastSyncTimeIso() => _prefs.getString(_lastSyncKey);

  static Future<bool> hasInternetConnection() async {
    if (kIsWeb) return true;
    try {
      final result = await InternetAddress.lookup(
        'firestore.googleapis.com',
      ).timeout(const Duration(seconds: 2));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<DocumentReference<Map<String, dynamic>>> _requirePremiumUserDoc(
    String userId,
    String languageCode,
  ) async {
    final userDoc = _firestore.collection('users').doc(userId);
    final userSnapshot = await userDoc.get();
    if (userSnapshot.data()?['is_premium'] != true) {
      throw StateError(
        AppLocalizations.forCode(languageCode).tr('sp_cloud_sync_pro_only'),
      );
    }
    return userDoc;
  }

  /// Fetches and decodes the full compressed Cloud snapshot from Firestore.
  Future<CloudBackupData> fetchCloudBackup({
    required String userId,
    String languageCode = 'id',
  }) async {
    final userDoc = await _requirePremiumUserDoc(userId, languageCode);
    final chunksRef = userDoc.collection('sync_chunks');
    final snapshot = await chunksRef.orderBy('index').get();
    if (snapshot.docs.isEmpty) {
      return CloudBackupData.empty();
    }
    final buffer = StringBuffer();
    for (final doc in snapshot.docs) {
      final chunkData = doc.data()['data'];
      if (chunkData is String) {
        buffer.write(chunkData);
      }
    }
    final combinedBase64 = buffer.toString();
    if (combinedBase64.isEmpty) {
      return CloudBackupData.empty();
    }
    final compressedBytes = base64Decode(combinedBase64);
    final cloudJson = utf8.decode(gzip.decode(compressedBytes));
    return CloudBackupData.fromJsonString(cloudJson);
  }

  Future<void> _pushCloudBackup({
    required DocumentReference<Map<String, dynamic>> userDoc,
    required CloudBackupData backup,
  }) async {
    final chunksRef = userDoc.collection('sync_chunks');
    final existingSnapshot = await chunksRef.get();

    final encoded = base64Encode(gzip.encode(utf8.encode(backup.toJsonString())));
    final chunks = <String>[];
    for (int i = 0; i < encoded.length; i += _chunkSize) {
      final end = (i + _chunkSize < encoded.length)
          ? i + _chunkSize
          : encoded.length;
      chunks.add(encoded.substring(i, end));
    }

    final batch = _firestore.batch();
    for (int i = 0; i < chunks.length; i++) {
      batch.set(chunksRef.doc('chunk_$i'), {
        'index': i,
        'data': chunks[i],
      });
    }

    for (final existing in existingSnapshot.docs) {
      final idx = existing.data()['index'];
      if (idx is int && idx >= chunks.length) {
        batch.delete(existing.reference);
      }
    }

    batch.set(userDoc, {
      'last_synced_at': FieldValue.serverTimestamp(),
      'sync_chunk_count': chunks.length,
    }, SetOptions(merge: true));

    await batch.commit();

    final now = DateTime.now();
    await _prefs.setString(_lastSyncKey, now.toIso8601String());
  }

  /// Full 2-way gzip-chunked Firestore sync that respects timestamps and deletion tombstones.
  Future<CloudSyncResult> syncWithCloud({
    required String userId,
    required SettingsRepository settingsRepo,
    String languageCode = 'id',
  }) async {
    final userDoc = await _requirePremiumUserDoc(userId, languageCode);
    final cloudBackup = await fetchCloudBackup(
      userId: userId,
      languageCode: languageCode,
    );

    final localDeckTombstones = settingsRepo.getDeletedDeckTombstones();
    final localCardTombstones = settingsRepo.getDeletedCardTombstones();

    int mergedCards = 0;
    if (!cloudBackup.isEmpty) {
      // Remove any local rows that were deleted on another device
      await settingsRepo.applyRemoteTombstones(
        deletedDecks: cloudBackup.deletedDecks,
        deletedCards: cloudBackup.deletedFlashcards,
      );

      // Filter cloud backup against combined tombstones so deleted items don't resurrect locally
      final sanitizedCloud = CloudBackupData.empty().mergeWith(
        cloudBackup,
        extraDeletedDecks: localDeckTombstones,
        extraDeletedCards: localCardTombstones,
      );

      if (!sanitizedCloud.isEmpty) {
        mergedCards = await settingsRepo.importFromJson(
          sanitizedCloud.toJsonString(),
          preferNewerUpdatedAt: true,
          clearMatchingTombstones: false,
        );
      }
    }

    final localJson = await settingsRepo.exportToJson();
    final localBackup = CloudBackupData.fromJsonString(localJson);
    final mergedCloud = cloudBackup.mergeWith(
      localBackup,
      extraDeletedDecks: localDeckTombstones,
      extraDeletedCards: localCardTombstones,
    );

    await _pushCloudBackup(userDoc: userDoc, backup: mergedCloud);

    return CloudSyncResult(
      mergedCards: mergedCards,
      uploadedDecks: mergedCloud.decks.length,
      syncedAt: DateTime.now(),
    );
  }

  /// Uploads only [selectedDeckIds] (plus required ancestors/sub-decks) into the existing cloud backup,
  /// leaving untouched cloud decks intact.
  Future<CloudSyncResult> uploadSelectedDecksToCloud({
    required String userId,
    required SettingsRepository settingsRepo,
    required Set<String> selectedDeckIds,
    bool includeDescendants = true,
    CloudBackupData? cachedCloud,
    String languageCode = 'id',
  }) async {
    if (selectedDeckIds.isEmpty) {
      return CloudSyncResult(mergedCards: 0, syncedAt: DateTime.now());
    }
    final userDoc = await _requirePremiumUserDoc(userId, languageCode);
    final cloudBackup =
        cachedCloud ??
        await fetchCloudBackup(userId: userId, languageCode: languageCode);

    final localJson = await settingsRepo.exportToJson();
    final localBackup = CloudBackupData.fromJsonString(localJson);
    final localSubset = localBackup.extractSubsetForDecks(
      selectedDeckIds,
      includeAncestors: true,
      includeDescendants: includeDescendants,
    );

    await settingsRepo.clearDeletedDecks(
      localSubset.decks.map((d) => d['id']).whereType<String>(),
    );
    await settingsRepo.clearDeletedFlashcards(
      localSubset.flashcards.map((c) => c['id']).whereType<String>(),
    );

    final nextCloud = cloudBackup.mergeWith(
      localSubset,
      forceIncomingOverwrite: true,
    );
    await _pushCloudBackup(userDoc: userDoc, backup: nextCloud);

    return CloudSyncResult(
      mergedCards: localSubset.flashcards.length,
      uploadedDecks: localSubset.decks.length,
      syncedAt: DateTime.now(),
    );
  }

  /// Downloads and imports only [selectedDeckIds] from Cloud into local SQLite.
  Future<CloudSyncResult> downloadSelectedDecksFromCloud({
    required String userId,
    required SettingsRepository settingsRepo,
    required Set<String> selectedDeckIds,
    bool includeDescendants = true,
    CloudBackupData? cachedCloud,
    String languageCode = 'id',
  }) async {
    if (selectedDeckIds.isEmpty) {
      return CloudSyncResult(mergedCards: 0, syncedAt: DateTime.now());
    }
    final cloudBackup =
        cachedCloud ??
        await fetchCloudBackup(userId: userId, languageCode: languageCode);

    final subset = cloudBackup.extractSubsetForDecks(
      selectedDeckIds,
      includeAncestors: true,
      includeDescendants: includeDescendants,
    );
    if (subset.isEmpty) {
      return CloudSyncResult(mergedCards: 0, syncedAt: DateTime.now());
    }

    final mergedCards = await settingsRepo.importFromJson(
      subset.toJsonString(),
      clearMatchingTombstones: true,
    );

    final now = DateTime.now();
    await _prefs.setString(_lastSyncKey, now.toIso8601String());

    return CloudSyncResult(
      mergedCards: mergedCards,
      syncedAt: now,
    );
  }

  /// Removes [deckIds] (and any sub-decks/cards in them) from the Cloud backup.
  Future<CloudBackupData> deleteDecksFromCloud({
    required String userId,
    required Set<String> deckIds,
    CloudBackupData? cachedCloud,
    String languageCode = 'id',
  }) async {
    final userDoc = await _requirePremiumUserDoc(userId, languageCode);
    final cloudBackup =
        cachedCloud ??
        await fetchCloudBackup(userId: userId, languageCode: languageCode);
    if (cloudBackup.isEmpty && cloudBackup.deletedDecks.isEmpty) {
      return cloudBackup;
    }
    final updated = cloudBackup.withRemovedDecks(deckIds);
    await _pushCloudBackup(userDoc: userDoc, backup: updated);
    return updated;
  }

  /// Removes specific [cardIds] from the Cloud backup.
  Future<CloudBackupData> deleteFlashcardsFromCloud({
    required String userId,
    required Set<String> cardIds,
    CloudBackupData? cachedCloud,
    String languageCode = 'id',
  }) async {
    final userDoc = await _requirePremiumUserDoc(userId, languageCode);
    final cloudBackup =
        cachedCloud ??
        await fetchCloudBackup(userId: userId, languageCode: languageCode);
    if (cloudBackup.isEmpty && cloudBackup.deletedFlashcards.isEmpty) {
      return cloudBackup;
    }
    final updated = cloudBackup.withRemovedFlashcards(cardIds);
    await _pushCloudBackup(userDoc: userDoc, backup: updated);
    return updated;
  }
}

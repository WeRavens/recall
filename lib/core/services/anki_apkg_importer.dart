import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:uuid/uuid.dart';

class AnkiImportResult {
  final int decksImported;
  final int cardsImported;

  const AnkiImportResult({
    required this.decksImported,
    required this.cardsImported,
  });
}

class _NoOpExecutorUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

class AnkiApkgImporter {
  static const _uuid = Uuid();

  /// Parses standard ZIP archives (STORED=0 and DEFLATE=8) without external dependencies.
  static Map<String, Uint8List> extractZipEntries(Uint8List bytes) {
    final entries = <String, Uint8List>{};
    if (bytes.length < 22) return entries;

    final data = ByteData.sublistView(bytes);

    // Search backwards for End of Central Directory (0x06054b50)
    int eocdOffset = -1;
    final minOffset = (bytes.length - 65557).clamp(0, bytes.length);
    for (int i = bytes.length - 22; i >= minOffset; i--) {
      if (data.getUint32(i, Endian.little) == 0x06054b50) {
        eocdOffset = i;
        break;
      }
    }

    if (eocdOffset != -1) {
      final totalEntries = data.getUint16(eocdOffset + 10, Endian.little);
      final cdOffset = data.getUint32(eocdOffset + 16, Endian.little);
      int pos = cdOffset;

      for (int i = 0; i < totalEntries && pos + 46 <= bytes.length; i++) {
        if (data.getUint32(pos, Endian.little) != 0x02014b50) break;

        final method = data.getUint16(pos + 10, Endian.little);
        final compressedSize = data.getUint32(pos + 20, Endian.little);
        final fileNameLen = data.getUint16(pos + 28, Endian.little);
        final extraLen = data.getUint16(pos + 30, Endian.little);
        final commentLen = data.getUint16(pos + 32, Endian.little);
        final localHeaderOffset = data.getUint32(pos + 42, Endian.little);

        if (pos + 46 + fileNameLen > bytes.length) break;
        final fileName = utf8.decode(
          bytes.sublist(pos + 46, pos + 46 + fileNameLen),
          allowMalformed: true,
        );

        pos += 46 + fileNameLen + extraLen + commentLen;

        if (!fileName.endsWith('/') &&
            localHeaderOffset + 30 <= bytes.length &&
            data.getUint32(localHeaderOffset, Endian.little) == 0x04034b50) {
          final lfhNameLen = data.getUint16(
            localHeaderOffset + 26,
            Endian.little,
          );
          final lfhExtraLen = data.getUint16(
            localHeaderOffset + 28,
            Endian.little,
          );
          final dataStart = localHeaderOffset + 30 + lfhNameLen + lfhExtraLen;
          final dataEnd = dataStart + compressedSize;
          if (dataEnd <= bytes.length) {
            final payload = _decompressEntry(
              bytes.sublist(dataStart, dataEnd),
              method,
            );
            if (payload != null) {
              entries[fileName] = payload;
            }
          }
        }
      }

      if (entries.isNotEmpty) return entries;
    }

    // Fallback sequential Local File Header (0x04034b50) walk
    int pos = 0;
    while (pos + 30 <= bytes.length) {
      if (data.getUint32(pos, Endian.little) != 0x04034b50) break;
      final method = data.getUint16(pos + 8, Endian.little);
      final compressedSize = data.getUint32(pos + 18, Endian.little);
      final fileNameLen = data.getUint16(pos + 26, Endian.little);
      final extraLen = data.getUint16(pos + 28, Endian.little);

      final nameStart = pos + 30;
      final dataStart = nameStart + fileNameLen + extraLen;
      final dataEnd = dataStart + compressedSize;
      if (dataEnd > bytes.length) break;

      final fileName = utf8.decode(
        bytes.sublist(nameStart, nameStart + fileNameLen),
        allowMalformed: true,
      );
      if (!fileName.endsWith('/')) {
        final payload = _decompressEntry(
          bytes.sublist(dataStart, dataEnd),
          method,
        );
        if (payload != null) {
          entries[fileName] = payload;
        }
      }
      pos = dataEnd;
    }

    return entries;
  }

  static Uint8List? _decompressEntry(Uint8List slice, int method) {
    if (method == 0) {
      return slice;
    } else if (method == 8) {
      try {
        return Uint8List.fromList(ZLibCodec(raw: true).decode(slice));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static Future<AnkiImportResult> importApkgBytes({
    required Uint8List bytes,
    required AppDatabase db,
    String fallbackDeckName = 'Anki Import',
  }) async {
    final entries = extractZipEntries(bytes);

    Uint8List? dbBytes = entries['collection.anki21'] ?? entries['collection.anki2'];
    if (dbBytes == null) {
      for (final entry in entries.entries) {
        final lower = entry.key.toLowerCase();
        if (lower.endsWith('.anki21') ||
            lower.endsWith('.anki2') ||
            lower.endsWith('.sqlite')) {
          dbBytes = entry.value;
          break;
        }
      }
    }

    if (dbBytes == null || dbBytes.isEmpty) {
      throw const FormatException(
        'Berkas .apkg tidak berisi database koleksi Anki yang valid.',
      );
    }

    // Extract bundled media files into permanent storage
    final mediaMap = <String, String>{};
    final mediaJsonBytes = entries['media'];
    if (mediaJsonBytes != null && mediaJsonBytes.isNotEmpty) {
      try {
        final decodedMedia = jsonDecode(
          utf8.decode(mediaJsonBytes, allowMalformed: true),
        );
        if (decodedMedia is Map<String, dynamic>) {
          Directory targetDir;
          try {
            final docsDir = await getApplicationDocumentsDirectory();
            targetDir = Directory(p.join(docsDir.path, 'card_images'));
          } catch (_) {
            targetDir = Directory(
              p.join(Directory.systemTemp.path, 'recall_anki_media'),
            );
          }
          if (!await targetDir.exists()) {
            await targetDir.create(recursive: true);
          }

          for (final item in decodedMedia.entries) {
            final archiveKey = item.key;
            final originalFilename = item.value?.toString() ?? '';
            final fileBytes = entries[archiveKey];
            if (originalFilename.isNotEmpty && fileBytes != null) {
              final safeFilename = originalFilename.replaceAll(
                RegExp(r'[^\w.\-]'),
                '_',
              );
              final savedFile = File(
                p.join(
                  targetDir.path,
                  'anki_${DateTime.now().millisecondsSinceEpoch}_$safeFilename',
                ),
              );
              await savedFile.writeAsBytes(fileBytes, flush: true);
              mediaMap[originalFilename] = savedFile.path;
            }
          }
        }
      } catch (_) {
        // Non-fatal: continue even if media manifest cannot be parsed
      }
    }

    final tempDbFile = File(
      p.join(
        Directory.systemTemp.path,
        'recall_apkg_${DateTime.now().millisecondsSinceEpoch}.sqlite',
      ),
    );
    await tempDbFile.writeAsBytes(dbBytes, flush: true);

    final executor = NativeDatabase(tempDbFile);
    final deckNamesByAnkiId = <String, String>{};
    final notesById = <String, _AnkiNoteData>{};
    final cardsList = <_AnkiCardRow>[];

    try {
      await executor.ensureOpen(_NoOpExecutorUser());

      // 1. Read decks from both Anki 2.1.28+ decks table and legacy col.decks JSON
      try {
        final deckRows = await executor.runSelect(
          'SELECT id, name FROM decks',
          const [],
        );
        for (final row in deckRows) {
          final idStr = row['id']?.toString();
          final nameStr = row['name']?.toString().trim();
          if (idStr != null && nameStr != null && nameStr.isNotEmpty) {
            deckNamesByAnkiId[idStr] = nameStr;
          }
        }
      } catch (_) {}

      try {
        final colRows = await executor.runSelect(
          'SELECT decks FROM col',
          const [],
        );
        if (colRows.isNotEmpty) {
          final decksJsonStr = colRows.first['decks']?.toString();
          if (decksJsonStr != null && decksJsonStr.isNotEmpty) {
            final decodedDecks = jsonDecode(decksJsonStr);
            if (decodedDecks is Map<String, dynamic>) {
              for (final entry in decodedDecks.entries) {
                if (entry.value is Map) {
                  final name = (entry.value as Map)['name']?.toString().trim();
                  if (name != null && name.isNotEmpty) {
                    deckNamesByAnkiId.putIfAbsent(entry.key, () => name);
                  }
                }
              }
            }
          }
        }
      } catch (_) {}

      // 2. Read notes
      final noteRows = await executor.runSelect(
        'SELECT id, flds, tags FROM notes',
        const [],
      );
      for (final row in noteRows) {
        final nid = row['id']?.toString();
        final rawFlds = row['flds']?.toString() ?? '';
        final rawTags = row['tags']?.toString() ?? '';
        if (nid == null) continue;

        final parts = rawFlds.split('\x1f');
        final rawFront = parts.isNotEmpty ? parts[0] : '';
        final rawBack = parts.length > 1 ? parts[1] : '';

        var front = _cleanAnkiHtml(rawFront, mediaMap);
        var back = _cleanAnkiHtml(rawBack, mediaMap);

        if (back.isEmpty && front.isNotEmpty) {
          final clozeMatches = RegExp(
            r'\{\{(?:c\d+::)?(.+?)\}\}',
          ).allMatches(front).toList();
          if (clozeMatches.isNotEmpty) {
            back = clozeMatches.map((m) => m.group(1) ?? '').join(', ');
          } else if (parts.length > 2) {
            back = _cleanAnkiHtml(parts[2], mediaMap);
          }
        }

        if (front.isEmpty) continue;
        if (back.isEmpty) back = '(Lihat bagian depan)';

        final tags = rawTags
            .split(RegExp(r'\s+'))
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList();

        notesById[nid] = _AnkiNoteData(
          front: front,
          back: back,
          tags: tags,
        );
      }

      // 3. Read cards
      final cardRows = await executor.runSelect(
        'SELECT nid, did, reps, ivl, factor FROM cards',
        const [],
      );
      for (final row in cardRows) {
        final nid = row['nid']?.toString();
        final did = row['did']?.toString() ?? '1';
        if (nid == null || !notesById.containsKey(nid)) continue;
        final reps = (row['reps'] as num?)?.toInt() ?? 0;
        final ivl = (row['ivl'] as num?)?.toInt() ?? 0;
        final rawFactor = (row['factor'] as num?)?.toInt() ?? 2500;
        final ease = (rawFactor > 0 ? rawFactor / 1000.0 : 2.5).clamp(1.3, 4.5);

        cardsList.add(
          _AnkiCardRow(
            nid: nid,
            did: did,
            reps: reps < 0 ? 0 : reps,
            intervalDays: ivl < 0 ? 0 : ivl,
            easeFactor: ease,
          ),
        );
      }
    } finally {
      try {
        await executor.close();
      } catch (_) {}
      try {
        if (await tempDbFile.exists()) {
          await tempDbFile.delete();
        }
      } catch (_) {}
    }

    if (notesById.isEmpty) {
      throw const FormatException(
        'Tidak ditemukan catatan atau kartu di dalam berkas .apkg ini.',
      );
    }

    // Fallback if cards table yielded no rows
    if (cardsList.isEmpty) {
      final firstDid = deckNamesByAnkiId.keys.isNotEmpty
          ? deckNamesByAnkiId.keys.first
          : '1';
      for (final nid in notesById.keys) {
        cardsList.add(
          _AnkiCardRow(
            nid: nid,
            did: firstDid,
            reps: 0,
            intervalDays: 0,
            easeFactor: 2.5,
          ),
        );
      }
    }

    final now = DateTime.now();
    final insertedDeckIdsByAnkiDid = <String, String>{};
    final deckIdsByPath = <String, String>{};
    final seenNoteDeckPairs = <String>{};
    int cardsInserted = 0;

    await db.transaction(() async {
      for (final cardRow in cardsList) {
        final note = notesById[cardRow.nid];
        if (note == null) {
          continue;
        }

        final pairKey = '${cardRow.nid}::${cardRow.did}';
        if (!seenNoteDeckPairs.add(pairKey)) {
          continue;
        }

        var recallDeckId = insertedDeckIdsByAnkiDid[cardRow.did];
        if (recallDeckId == null) {
          final rawDeckName =
              deckNamesByAnkiId[cardRow.did] ?? fallbackDeckName;
          final rawSegments = rawDeckName
              .split(RegExp(r'::|\x1f'))
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
          final segments = rawSegments.isEmpty
              ? [
                  fallbackDeckName.trim().isNotEmpty
                      ? fallbackDeckName.trim()
                      : 'Anki Import',
                ]
              : rawSegments;

          // Always flatten multi-level hierarchies (A::B::C::D) into 1 root deck + Level-1 sub-decks.
          final rootName = segments.first;
          final rootPathKey = rootName.toLowerCase();
          var rootDeckId = deckIdsByPath[rootPathKey];
          if (rootDeckId == null) {
            rootDeckId = _uuid.v4();
            deckIdsByPath[rootPathKey] = rootDeckId;
            await db.into(db.decks).insertOnConflictUpdate(
                  DeckEntry(
                    id: rootDeckId,
                    parentId: null,
                    groupName: 'Anki Import',
                    name: rootName,
                    description: 'Diimpor dari paket Anki (.apkg)',
                    coverImagePath: DeckWallpapers.defaultFor(rootName),
                    createdAt: now,
                    updatedAt: now,
                    isArchived: false,
                  ),
                );
          }

          if (segments.length >= 2) {
            final leafName = segments.last;
            final subPathKey =
                '${rootName.toLowerCase()}::${leafName.toLowerCase()}';
            var subDeckId = deckIdsByPath[subPathKey];
            if (subDeckId == null) {
              subDeckId = _uuid.v4();
              deckIdsByPath[subPathKey] = subDeckId;
              await db.into(db.decks).insertOnConflictUpdate(
                    DeckEntry(
                      id: subDeckId,
                      parentId: rootDeckId,
                      groupName: 'Anki Import',
                      name: leafName,
                      description: 'Diimpor dari paket Anki (.apkg)',
                      coverImagePath: DeckWallpapers.defaultFor(leafName),
                      createdAt: now,
                      updatedAt: now,
                      isArchived: false,
                    ),
                  );
            }
            recallDeckId = subDeckId;
          } else {
            recallDeckId = rootDeckId;
          }

          insertedDeckIdsByAnkiDid[cardRow.did] = recallDeckId;
        }

        final cardId = _uuid.v4();
        final nextReview = cardRow.intervalDays > 0
            ? now.add(Duration(days: cardRow.intervalDays))
            : now;

        await db.into(db.flashcards).insertOnConflictUpdate(
              FlashcardEntry(
                id: cardId,
                deckId: recallDeckId,
                front: note.front,
                back: note.back,
                createdAt: now,
                updatedAt: now,
                nextReviewAt: nextReview,
                lastReviewAt: null,
                repetitionCount: cardRow.reps,
                intervalDays: cardRow.intervalDays,
                easeFactor: cardRow.easeFactor,
                isSuspended: false,
                isArchived: false,
              ),
            );

        for (final tagName in note.tags) {
          final cleanTag = tagName.toLowerCase();
          final existingTag = await (db.select(db.tags)
                ..where((t) => t.name.equals(cleanTag)))
              .getSingleOrNull();
          final tagId = existingTag?.id ?? _uuid.v4();
          if (existingTag == null) {
            await db.into(db.tags).insert(
                  TagEntry(
                    id: tagId,
                    name: cleanTag,
                    createdAt: now,
                  ),
                );
          }
          await db.into(db.flashcardTags).insertOnConflictUpdate(
                FlashcardTagEntry(flashcardId: cardId, tagId: tagId),
              );
        }

        cardsInserted++;
      }
    });

    return AnkiImportResult(
      decksImported: deckIdsByPath.length,
      cardsImported: cardsInserted,
    );
  }

  static String _cleanAnkiHtml(String raw, Map<String, String> mediaMap) {
    var text = raw;

    // Convert <img src="..."> tags into Recall Markdown image references
    text = text.replaceAllMapped(
      RegExp(
        r'''<img[^>]+src\s*=\s*["']([^"']+)["'][^>]*>''',
        caseSensitive: false,
      ),
      (match) {
        final src = match.group(1)?.trim() ?? '';
        final localPath = mediaMap[src];
        if (localPath != null && localPath.isNotEmpty) {
          return '\n![Foto]($localPath)\n';
        }
        return '';
      },
    );

    // Convert Anki [sound:...] markers into Recall audio markdown references
    text = text.replaceAllMapped(
      RegExp(r'\[sound:([^\]]+)\]'),
      (match) {
        final src = (match.group(1) ?? '').trim();
        final localPath = mediaMap[src];
        if (localPath != null && localPath.isNotEmpty) {
          final cleanLabel = src.replaceAll(']', '').trim();
          return '\n![audio:$cleanLabel]($localPath)\n';
        }
        return '';
      },
    );

    // Convert block breaks to newlines
    text = text.replaceAll(
      RegExp(r'<br\s*/?>|</p>|</div>|</li>', caseSensitive: false),
      '\n',
    );
    text = text.replaceAll(
      RegExp(r'<p[^>]*>|<div[^>]*>|<li[^>]*>', caseSensitive: false),
      '',
    );

    // Strip remaining HTML tags
    text = text.replaceAll(RegExp(r'<[^>]+>'), '');

    // Decode common HTML entities
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'");

    // Normalize excess whitespace
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }
}

class _AnkiNoteData {
  final String front;
  final String back;
  final List<String> tags;

  const _AnkiNoteData({
    required this.front,
    required this.back,
    required this.tags,
  });
}

class _AnkiCardRow {
  final String nid;
  final String did;
  final int reps;
  final int intervalDays;
  final double easeFactor;

  const _AnkiCardRow({
    required this.nid,
    required this.did,
    required this.reps,
    required this.intervalDays,
    required this.easeFactor,
  });
}

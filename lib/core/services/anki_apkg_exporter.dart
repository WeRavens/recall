import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:recall/core/database/app_database.dart';

class _NoOpExporterExecutorUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

/// Builds standard Anki package archives (`.apkg` and `.colpkg`) containing
/// a SQLite `collection.anki2` database and optional `media` assets.
class AnkiApkgExporter {
  static final List<int> _crc32Table = _buildCrc32Table();

  static List<int> _buildCrc32Table() {
    final table = List<int>.filled(256, 0);
    for (var i = 0; i < 256; i++) {
      var c = i;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
      }
      table[i] = c & 0xFFFFFFFF;
    }
    return table;
  }

  static int _crc32(Uint8List bytes) {
    var crc = 0xFFFFFFFF;
    for (final b in bytes) {
      crc = _crc32Table[(crc ^ b) & 0xFF] ^ (crc >>> 8);
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  /// Encodes named binary payloads into a standard ZIP archive.
  static Uint8List encodeZipEntries(Map<String, Uint8List> entries) {
    final out = BytesBuilder(copy: false);
    final centralDirectory = BytesBuilder(copy: false);
    var entryCount = 0;

    for (final entry in entries.entries) {
      final nameBytes = Uint8List.fromList(utf8.encode(entry.key));
      final rawBytes = entry.value;
      final crc = _crc32(rawBytes);

      final deflated = Uint8List.fromList(ZLibCodec(raw: true).encode(rawBytes));
      final useDeflate = deflated.length < rawBytes.length;
      final payload = useDeflate ? deflated : rawBytes;
      final method = useDeflate ? 8 : 0;

      final localHeaderOffset = out.length;

      final lfh = ByteData(30);
      lfh.setUint32(0, 0x04034b50, Endian.little);
      lfh.setUint16(4, 20, Endian.little); // version needed: 2.0
      lfh.setUint16(6, 0x0800, Endian.little); // UTF-8 filename flag
      lfh.setUint16(8, method, Endian.little);
      lfh.setUint16(10, 0, Endian.little);
      lfh.setUint16(12, 0x5421, Endian.little);
      lfh.setUint32(14, crc, Endian.little);
      lfh.setUint32(18, payload.length, Endian.little);
      lfh.setUint32(22, rawBytes.length, Endian.little);
      lfh.setUint16(26, nameBytes.length, Endian.little);
      lfh.setUint16(28, 0, Endian.little);

      out.add(lfh.buffer.asUint8List());
      out.add(nameBytes);
      out.add(payload);

      final cdh = ByteData(46);
      cdh.setUint32(0, 0x02014b50, Endian.little);
      cdh.setUint16(4, 20, Endian.little);
      cdh.setUint16(6, 20, Endian.little);
      cdh.setUint16(8, 0x0800, Endian.little);
      cdh.setUint16(10, method, Endian.little);
      cdh.setUint16(12, 0, Endian.little);
      cdh.setUint16(14, 0x5421, Endian.little);
      cdh.setUint32(16, crc, Endian.little);
      cdh.setUint32(20, payload.length, Endian.little);
      cdh.setUint32(24, rawBytes.length, Endian.little);
      cdh.setUint16(28, nameBytes.length, Endian.little);
      cdh.setUint16(30, 0, Endian.little);
      cdh.setUint16(32, 0, Endian.little);
      cdh.setUint16(34, 0, Endian.little);
      cdh.setUint16(36, 0, Endian.little);
      cdh.setUint32(38, 0, Endian.little);
      cdh.setUint32(42, localHeaderOffset, Endian.little);

      centralDirectory.add(cdh.buffer.asUint8List());
      centralDirectory.add(nameBytes);
      entryCount++;
    }

    final cdOffset = out.length;
    final cdBytes = centralDirectory.toBytes();
    out.add(cdBytes);

    final eocd = ByteData(22);
    eocd.setUint32(0, 0x06054b50, Endian.little);
    eocd.setUint16(4, 0, Endian.little);
    eocd.setUint16(6, 0, Endian.little);
    eocd.setUint16(8, entryCount, Endian.little);
    eocd.setUint16(10, entryCount, Endian.little);
    eocd.setUint32(12, cdBytes.length, Endian.little);
    eocd.setUint32(16, cdOffset, Endian.little);
    eocd.setUint16(20, 0, Endian.little);
    out.add(eocd.buffer.asUint8List());

    return out.toBytes();
  }

  /// Exports a single deck (plus its descendant subdecks) when [deckId] is
  /// provided, or the full non-archived collection when [deckId] is null.
  static Future<Uint8List> buildApkgBytes({
    required AppDatabase db,
    String? deckId,
    String? fallbackDeckName,
  }) async {
    final allDecks = await db.select(db.decks).get();
    final deckById = {for (final d in allDecks) d.id: d};

    final targetDecks = <DeckEntry>[];
    if (deckId != null) {
      final root = deckById[deckId];
      if (root == null) {
        throw ArgumentError('Deck tidak ditemukan untuk diekspor.');
      }
      final collectedIds = <String>{root.id};
      var frontier = [root.id];
      while (frontier.isNotEmpty) {
        final next = allDecks
            .where(
              (d) =>
                  d.parentId != null &&
                  frontier.contains(d.parentId) &&
                  !d.isArchived &&
                  !collectedIds.contains(d.id),
            )
            .map((d) => d.id)
            .toList();
        collectedIds.addAll(next);
        frontier = next;
      }
      targetDecks.addAll(
        allDecks.where((d) => collectedIds.contains(d.id) && !d.isArchived),
      );
      if (targetDecks.isEmpty) {
        targetDecks.add(root);
      }
    } else {
      targetDecks.addAll(allDecks.where((d) => !d.isArchived));
    }

    final targetDeckIds = targetDecks.map((d) => d.id).toSet();
    final flashcards = targetDeckIds.isEmpty
        ? <FlashcardEntry>[]
        : await (db.select(db.flashcards)..where(
                (f) => f.deckId.isIn(targetDeckIds) & f.isArchived.equals(false),
              ))
              .get();

    final tagRows = await db.select(db.tags).get();
    final tagById = {for (final t in tagRows) t.id: t.name};
    final cardTags = await db.select(db.flashcardTags).get();
    final tagsByCardId = <String, List<String>>{};
    for (final rel in cardTags) {
      final name = tagById[rel.tagId];
      if (name != null && name.trim().isNotEmpty) {
        tagsByCardId.putIfAbsent(rel.flashcardId, () => []).add(name.trim());
      }
    }

    String buildAnkiDeckName(DeckEntry deck) {
      final segments = <String>[];
      final visited = <String>{};
      DeckEntry? cursor = deck;
      while (cursor != null && visited.add(cursor.id)) {
        segments.insert(0, cursor.name.trim());
        final pid = cursor.parentId;
        cursor = (pid != null && targetDeckIds.contains(pid))
            ? deckById[pid]
            : null;
      }
      final joined = segments.where((s) => s.isNotEmpty).join('::');
      return joined.isNotEmpty
          ? joined
          : (fallbackDeckName?.trim().isNotEmpty == true
                ? fallbackDeckName!.trim()
                : 'Recall Export');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final nowSec = nowMs ~/ 1000;
    const modelId = 1607392319001;

    final ankiDidByRecallId = <String, int>{};
    final decksJson = <String, dynamic>{
      '1': {
        'id': 1,
        'mod': nowSec,
        'name': 'Default',
        'usn': 0,
        'lrnToday': [0, 0],
        'revToday': [0, 0],
        'newToday': [0, 0],
        'timeToday': [0, 0],
        'collapsed': false,
        'browserCollapsed': false,
        'desc': '',
        'dyn': 0,
        'conf': 1,
        'extendNew': 0,
        'extendRev': 0,
      },
    };

    var nextAnkiDid = nowMs;
    for (final deck in targetDecks) {
      final did = nextAnkiDid++;
      ankiDidByRecallId[deck.id] = did;
      decksJson['$did'] = {
        'id': did,
        'mod': nowSec,
        'name': buildAnkiDeckName(deck),
        'usn': 0,
        'lrnToday': [0, 0],
        'revToday': [0, 0],
        'newToday': [0, 0],
        'timeToday': [0, 0],
        'collapsed': false,
        'browserCollapsed': false,
        'desc': deck.description ?? '',
        'dyn': 0,
        'conf': 1,
        'extendNew': 0,
        'extendRev': 0,
      };
    }

    final modelsJson = {
      '$modelId': {
        'id': modelId,
        'name': 'Basic (Recall)',
        'type': 0,
        'mod': nowSec,
        'usn': 0,
        'sortf': 0,
        'did': ankiDidByRecallId.values.isNotEmpty
            ? ankiDidByRecallId.values.first
            : 1,
        'tmpls': [
          {
            'name': 'Card 1',
            'ord': 0,
            'qfmt': '{{Front}}',
            'afmt': '{{FrontSide}}<hr id="answer">{{Back}}',
            'bqfmt': '',
            'bafmt': '',
            'did': null,
          },
        ],
        'flds': [
          {
            'name': 'Front',
            'ord': 0,
            'sticky': false,
            'rtl': false,
            'font': 'Arial',
            'size': 20,
          },
          {
            'name': 'Back',
            'ord': 1,
            'sticky': false,
            'rtl': false,
            'font': 'Arial',
            'size': 20,
          },
        ],
        'css':
            '.card { font-family: arial; font-size: 20px; text-align: center; color: black; background-color: white; }',
        'latexPre': '',
        'latexPost': '',
      },
    };

    final dconfJson = {
      '1': {
        'id': 1,
        'mod': 0,
        'name': 'Default',
        'usn': 0,
        'maxTaken': 60,
        'autoplay': true,
        'timer': 0,
        'replayq': true,
        'new': {
          'bury': false,
          'delays': [1, 10],
          'initialFactor': 2500,
          'ints': [1, 4, 7],
          'order': 1,
          'perDay': 20,
        },
        'rev': {
          'bury': false,
          'ease4': 1.3,
          'ivlFct': 1,
          'maxIvl': 36500,
          'perDay': 200,
          'hardFactor': 1.2,
        },
        'lapse': {
          'delays': [10],
          'leechAction': 1,
          'leechFails': 8,
          'minInt': 1,
          'mult': 0,
        },
      },
    };

    final confJson = {
      'activeDecks': [1],
      'curDeck': 1,
      'newSpread': 0,
      'collapseTime': 1200,
      'timeLim': 0,
      'estTimes': true,
      'dueCounts': true,
      'curModel': '$modelId',
      'nextPos': 1,
      'sortType': 'noteFld',
      'sortBackwards': false,
      'addToCur': true,
    };

    final mediaEntries = <String, Uint8List>{};
    final mediaManifest = <String, String>{};
    var mediaIndex = 0;

    String toAnkiHtml(String raw) {
      final withMedia = raw.replaceAllMapped(
        RegExp(r'!\[([^\]]*)\]\(([^)]+)\)'),
        (match) {
          final alt = (match.group(1) ?? '').trim();
          final target = (match.group(2) ?? '').trim();
          final isAudio =
              alt.toLowerCase().startsWith('audio') ||
              const [
                '.mp3',
                '.wav',
                '.m4a',
                '.aac',
                '.ogg',
                '.flac',
                '.opus',
              ].any(
                (ext) => target.split('?').first.toLowerCase().endsWith(ext),
              );
          if (target.startsWith('http://') || target.startsWith('https://')) {
            if (isAudio) {
              return '[sound:$target]';
            }
            final escapedUrl = const HtmlEscape().convert(target);
            return '<img src="$escapedUrl">';
          }
          final file = File(target);
          if (file.existsSync()) {
            try {
              final ext = p.extension(target);
              final archiveKey = '$mediaIndex';
              final filename =
                  'recall_media_$mediaIndex${ext.isEmpty ? (isAudio ? '.mp3' : '.jpg') : ext}';
              mediaEntries[archiveKey] = file.readAsBytesSync();
              mediaManifest[archiveKey] = filename;
              mediaIndex++;
              return isAudio ? '[sound:$filename]' : '<img src="$filename">';
            } catch (_) {
              return '';
            }
          }
          return '';
        },
      );

      final imgPlaceholders = <String>[];
      var escaped = withMedia.replaceAllMapped(RegExp(r'<img [^>]+>'), (m) {
        final token = '@@RECALL_IMG_${imgPlaceholders.length}@@';
        imgPlaceholders.add(m.group(0)!);
        return token;
      });

      escaped = const HtmlEscape(
        HtmlEscapeMode.element,
      ).convert(escaped).replaceAll('\r\n', '\n').replaceAll('\n', '<br>');

      for (var i = 0; i < imgPlaceholders.length; i++) {
        escaped = escaped.replaceAll('@@RECALL_IMG_$i@@', imgPlaceholders[i]);
      }
      return escaped.trim();
    }

    final tempDbFile = File(
      p.join(
        Directory.systemTemp.path,
        'recall_export_${DateTime.now().microsecondsSinceEpoch}.sqlite',
      ),
    );
    final executor = NativeDatabase(tempDbFile);

    try {
      await executor.ensureOpen(_NoOpExporterExecutorUser());
      await executor.runCustom('PRAGMA journal_mode = DELETE;', const []);

      await executor.runCustom('''
CREATE TABLE col (
  id integer PRIMARY KEY,
  crt integer NOT NULL,
  mod integer NOT NULL,
  scm integer NOT NULL,
  ver integer NOT NULL,
  dty integer NOT NULL,
  usn integer NOT NULL,
  ls integer NOT NULL,
  conf text NOT NULL,
  models text NOT NULL,
  decks text NOT NULL,
  dconf text NOT NULL,
  tags text NOT NULL
)''', const []);

      await executor.runCustom('''
CREATE TABLE notes (
  id integer PRIMARY KEY,
  guid text NOT NULL,
  mid integer NOT NULL,
  mod integer NOT NULL,
  usn integer NOT NULL,
  tags text NOT NULL,
  flds text NOT NULL,
  sfld text NOT NULL,
  csum integer NOT NULL,
  flags integer NOT NULL,
  data text NOT NULL
)''', const []);

      await executor.runCustom('''
CREATE TABLE cards (
  id integer PRIMARY KEY,
  nid integer NOT NULL,
  did integer NOT NULL,
  ord integer NOT NULL,
  mod integer NOT NULL,
  usn integer NOT NULL,
  type integer NOT NULL,
  queue integer NOT NULL,
  due integer NOT NULL,
  ivl integer NOT NULL,
  factor integer NOT NULL,
  reps integer NOT NULL,
  lapses integer NOT NULL,
  left integer NOT NULL,
  odue integer NOT NULL,
  odid integer NOT NULL,
  flags integer NOT NULL,
  data text NOT NULL
)''', const []);

      await executor.runCustom('''
CREATE TABLE revlog (
  id integer PRIMARY KEY,
  cid integer NOT NULL,
  usn integer NOT NULL,
  ease integer NOT NULL,
  ivl integer NOT NULL,
  lastIvl integer NOT NULL,
  factor integer NOT NULL,
  time integer NOT NULL,
  type integer NOT NULL
)''', const []);

      await executor.runCustom('''
CREATE TABLE graves (
  usn integer NOT NULL,
  oid integer NOT NULL,
  type integer NOT NULL
)''', const []);

      await executor.runInsert(
        'INSERT INTO col (id, crt, mod, scm, ver, dty, usn, ls, conf, models, decks, dconf, tags) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          1,
          nowSec,
          nowMs,
          nowMs,
          11,
          0,
          0,
          0,
          jsonEncode(confJson),
          jsonEncode(modelsJson),
          jsonEncode(decksJson),
          jsonEncode(dconfJson),
          '{}',
        ],
      );

      var nextNoteId = nowMs + 1000;
      var nextCardId = nowMs + 1000000;
      var cardPosition = 1;

      for (final card in flashcards) {
        final noteId = nextNoteId++;
        final cardId = nextCardId++;
        final ankiDid = ankiDidByRecallId[card.deckId] ?? 1;

        final frontHtml = toAnkiHtml(card.front);
        final backHtml = toAnkiHtml(card.back);
        final flds = '$frontHtml\x1f$backHtml';

        final digest = sha1.convert(utf8.encode(card.front)).bytes;
        final csum =
            ((digest[0] << 24) |
                (digest[1] << 16) |
                (digest[2] << 8) |
                digest[3]) &
            0x7FFFFFFF;

        final cardTagsList = tagsByCardId[card.id] ?? const [];
        final ankiTags = cardTagsList.isEmpty
            ? ''
            : ' ${cardTagsList.map((t) => t.replaceAll(' ', '_')).join(' ')} ';

        final rawGuid = card.id.replaceAll('-', '');
        final guid = rawGuid.length >= 10
            ? rawGuid.substring(0, 10)
            : rawGuid.padRight(10, '0');

        await executor.runInsert(
          'INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            noteId,
            guid,
            modelId,
            nowSec,
            0,
            ankiTags,
            flds,
            card.front,
            csum,
            0,
            '',
          ],
        );

        final isReview = card.repetitionCount > 0 || card.intervalDays > 0;
        final type = isReview ? 2 : 0;
        final queue = card.isSuspended ? -1 : type;
        final factor = (card.easeFactor * 1000).round().clamp(1300, 4500);

        await executor.runInsert(
          'INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            cardId,
            noteId,
            ankiDid,
            0,
            nowSec,
            0,
            type,
            queue,
            cardPosition++,
            card.intervalDays,
            factor,
            card.repetitionCount,
            0,
            0,
            0,
            0,
            0,
            '',
          ],
        );
      }

      await executor.close();
      final dbBytes = await tempDbFile.readAsBytes();

      final zipEntries = <String, Uint8List>{
        'collection.anki2': dbBytes,
        'media': Uint8List.fromList(utf8.encode(jsonEncode(mediaManifest))),
        ...mediaEntries,
      };
      return encodeZipEntries(zipEntries);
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
  }
}

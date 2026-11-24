import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/services/anki_apkg_exporter.dart';
import 'package:recall/core/services/anki_apkg_importer.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:share_plus/share_plus.dart';

/// Service untuk menangani ekspor dan impor fisik berkas (.recall dan .csv)
class DeckFileService {
  /// Ekspor deck tunggal menjadi berkas fisik `.recall` dan buka sheet berbagi
  static Future<File> exportDeckAsRecallFile({
    required String deckId,
    required String deckName,
    required SettingsRepository settingsRepo,
  }) async {
    final jsonStr = await settingsRepo.exportSingleDeck(deckId);
    final tempDir = await getTemporaryDirectory();
    final safeName = _sanitizeFileName(deckName.isEmpty ? 'Deck' : deckName);
    final file = File('${tempDir.path}/$safeName.recall');
    await file.writeAsString(jsonStr, flush: true);

    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'Recall Deck: $deckName'),
    );

    return file;
  }

  /// Ekspor deck tunggal menjadi berkas fisik `.csv` dan buka sheet berbagi
  static Future<File> exportDeckAsCsvFile({
    required String deckId,
    required String deckName,
    required AppDatabase db,
  }) async {
    final cards =
        await (db.select(db.flashcards)..where(
              (f) => f.deckId.equals(deckId) & f.isArchived.equals(false),
            ))
            .get();

    final buffer = StringBuffer();
    // Header CSV standar
    buffer.writeln(
      '"Pertanyaan / Depan","Jawaban / Belakang","Petunjuk (Hint)"',
    );

    for (final card in cards) {
      String front = card.front;
      String hint = '';
      if (front.contains('--hint--')) {
        final parts = front.split('--hint--');
        front = parts[0].trim();
        hint = parts.length > 1 ? parts[1].trim() : '';
      }

      final escapedFront = front.replaceAll('"', '""');
      final escapedBack = card.back.replaceAll('"', '""');
      final escapedHint = hint.replaceAll('"', '""');

      buffer.writeln('"$escapedFront","$escapedBack","$escapedHint"');
    }

    final tempDir = await getTemporaryDirectory();
    final safeName = _sanitizeFileName(deckName.isEmpty ? 'Deck' : deckName);
    final file = File('${tempDir.path}/$safeName.csv');
    await file.writeAsString(buffer.toString(), flush: true);

    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'Recall CSV: $deckName'),
    );

    return file;
  }

  /// Ekspor seluruh cadangan data aplikasi ke berkas `.recall`
  static Future<File> exportFullBackupFile({
    required SettingsRepository settingsRepo,
  }) async {
    final jsonStr = await settingsRepo.exportToJson();
    final tempDir = await getTemporaryDirectory();
    final dateStr = DateTime.now().toIso8601String().split('T').first;
    final file = File('${tempDir.path}/recall_backup_$dateStr.recall');
    await file.writeAsString(jsonStr, flush: true);

    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'Recall Backup $dateStr'),
    );

    return file;
  }

  /// Ekspor deck tunggal (termasuk sub-deck) ke berkas Anki `.apkg` atau `.colpkg`
  static Future<File> exportDeckAsApkgFile({
    required String deckId,
    required String deckName,
    required AppDatabase db,
    bool asColpkg = false,
    bool shareFile = true,
  }) async {
    final bytes = await AnkiApkgExporter.buildApkgBytes(
      db: db,
      deckId: deckId,
      fallbackDeckName: deckName,
    );
    final tempDir = await getTemporaryDirectory();
    final safeName = _sanitizeFileName(deckName.isEmpty ? 'Deck' : deckName);
    final ext = asColpkg ? 'colpkg' : 'apkg';
    final file = File('${tempDir.path}/$safeName.$ext');
    await file.writeAsBytes(bytes, flush: true);

    if (shareFile) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Recall ${ext.toUpperCase()}: $deckName',
        ),
      );
    }

    return file;
  }

  /// Ekspor seluruh koleksi deck & kartu ke berkas Anki `.colpkg` atau `.apkg`
  static Future<File> exportCollectionAsColpkgFile({
    required AppDatabase db,
    bool asApkg = false,
    bool shareFile = true,
  }) async {
    final bytes = await AnkiApkgExporter.buildApkgBytes(db: db);
    final tempDir = await getTemporaryDirectory();
    final dateStr = DateTime.now().toIso8601String().split('T').first;
    final ext = asApkg ? 'apkg' : 'colpkg';
    final file = File('${tempDir.path}/recall_collection_$dateStr.$ext');
    await file.writeAsBytes(bytes, flush: true);

    if (shareFile) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Recall Collection $dateStr ($ext)',
        ),
      );
    }

    return file;
  }

  /// Buka pemilih berkas untuk mengimpor berkas `.recall` atau `.json`
  static Future<String?> pickAndImportRecallFile({
    required SettingsRepository settingsRepo,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final picked = result.files.single;
    String content;
    if (picked.path != null && File(picked.path!).existsSync()) {
      content = await File(picked.path!).readAsString();
    } else if (picked.bytes != null) {
      content = utf8.decode(picked.bytes!);
    } else {
      throw const FormatException('Berkas tidak dapat diakses atau kosong.');
    }

    return await settingsRepo.importSingleDeck(content);
  }

  /// Buka pemilih berkas Anki (.apkg / .colpkg) dan impor deck beserta kartu & gambarnya
  static Future<AnkiImportResult?> pickAndImportApkgFile({
    required AppDatabase db,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final picked = result.files.single;
    Uint8List bytes;
    if (picked.path != null && File(picked.path!).existsSync()) {
      bytes = await File(picked.path!).readAsBytes();
    } else if (picked.bytes != null) {
      bytes = picked.bytes!;
    } else {
      throw const FormatException('Berkas .apkg tidak dapat diakses.');
    }

    final fallbackName = picked.name.replaceAll(
      RegExp(r'\.(apkg|colpkg)$', caseSensitive: false),
      '',
    );
    return await AnkiApkgImporter.importApkgBytes(
      bytes: bytes,
      db: db,
      fallbackDeckName: fallbackName.isEmpty ? 'Anki Import' : fallbackName,
    );
  }

  /// Buka pemilih berkas CSV/TSV/TXT dan kembalikan daftar kartu hasil parsing
  static Future<Map<String, dynamic>?> pickAndParseCsvFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'tsv', 'txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final picked = result.files.single;
    String content;
    if (picked.path != null && File(picked.path!).existsSync()) {
      content = await File(picked.path!).readAsString();
    } else if (picked.bytes != null) {
      content = utf8.decode(picked.bytes!);
    } else {
      throw const FormatException('Berkas tidak dapat diakses.');
    }

    final parsedCards = parseCsvContent(content);
    return {'fileName': picked.name, 'cards': parsedCards};
  }

  /// Parser fleksibel untuk baris CSV / TSV / Semicolon
  static List<Map<String, String>> parseCsvContent(String rawText) {
    final normalizedText = rawText.replaceFirst('\uFEFF', '');
    final delimiters = ['\t', ',', ';', '|'];
    String? separator;
    var maxColumnCount = 1;
    for (final candidate in delimiters) {
      final records = _parseDelimitedRecords(normalizedText, candidate);
      final columnCount = records
          .where((record) => record.any((cell) => cell.trim().isNotEmpty))
          .fold<int>(
            1,
            (maxCount, record) =>
                record.length > maxCount ? record.length : maxCount,
          );
      if (columnCount > maxColumnCount) {
        separator = candidate;
        maxColumnCount = columnCount;
      }
    }
    if (separator == null) return [];

    final records = _parseDelimitedRecords(normalizedText, separator);
    final result = <Map<String, String>>[];
    var firstNonEmptyRecord = true;
    for (final cells in records) {
      if (cells.every((cell) => cell.trim().isEmpty)) continue;

      if (firstNonEmptyRecord && cells.isNotEmpty) {
        final firstCell = cells.first.trim().toLowerCase();
        if (const {
          'question',
          'questions',
          'pertanyaan',
          'front',
          'depan',
          'pertanyaan / depan',
        }.contains(firstCell)) {
          firstNonEmptyRecord = false;
          continue;
        }
      }
      firstNonEmptyRecord = false;

      if (cells.length < 2) {
        continue;
      }

      final front = cells[0].trim();
      final back = cells[1].trim();
      final hint = cells.length > 2 ? cells[2].trim() : '';
      if (front.isNotEmpty && back.isNotEmpty) {
        result.add({
          'front': hint.isNotEmpty ? '$front\n--hint--\n$hint' : front,
          'back': back,
        });
      }
    }

    return result;
  }

  static List<List<String>> _parseDelimitedRecords(
    String input,
    String delimiter,
  ) {
    final records = <List<String>>[];
    final record = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    void finishField() {
      record.add(field.toString());
      field.clear();
    }

    void finishRecord() {
      finishField();
      records.add(List<String>.of(record));
      record.clear();
    }

    for (var index = 0; index < input.length; index++) {
      final character = input[index];
      if (character == '"') {
        if (inQuotes && index + 1 < input.length && input[index + 1] == '"') {
          field.write('"');
          index++;
        } else if (inQuotes) {
          inQuotes = false;
        } else if (field.isEmpty) {
          inQuotes = true;
        } else {
          field.write(character);
        }
      } else if (!inQuotes && character == delimiter) {
        finishField();
      } else if (!inQuotes && (character == '\n' || character == '\r')) {
        if (character == '\r' &&
            index + 1 < input.length &&
            input[index + 1] == '\n') {
          index++;
        }
        finishRecord();
      } else {
        field.write(character);
      }
    }

    if (field.length > 0 || record.isNotEmpty) {
      finishRecord();
    }
    if (inQuotes) {
      throw const FormatException(
        'CSV memiliki tanda kutip yang tidak lengkap.',
      );
    }
    return records;
  }

  static String _sanitizeFileName(String name) {
    return name
        .replaceAll(RegExp(r'[^\w\s\.-]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
  }
}

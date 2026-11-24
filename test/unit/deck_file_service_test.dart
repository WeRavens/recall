import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/services/anki_apkg_importer.dart';
import 'package:recall/core/services/deck_file_service.dart';
import 'package:recall/features/flashcards/presentation/image_occlusion_editor_dialog.dart';

Uint8List _buildMinimalZip({
  required String fileName,
  required Uint8List content,
  bool deflate = false,
}) {
  final payload = deflate
      ? Uint8List.fromList(ZLibCodec(raw: true).encode(content))
      : content;
  final method = deflate ? 8 : 0;
  final nameBytes = utf8.encode(fileName);

  final out = BytesBuilder();

  // Local file header (30 + nameBytes.length + payload.length)
  final lfh = ByteData(30);
  lfh.setUint32(0, 0x04034b50, Endian.little);
  lfh.setUint16(4, 20, Endian.little);
  lfh.setUint16(8, method, Endian.little);
  lfh.setUint32(18, payload.length, Endian.little);
  lfh.setUint32(22, content.length, Endian.little);
  lfh.setUint16(26, nameBytes.length, Endian.little);
  out.add(lfh.buffer.asUint8List());
  out.add(nameBytes);
  out.add(payload);

  final cdOffset = out.length;

  // Central directory header
  final cdh = ByteData(46);
  cdh.setUint32(0, 0x02014b50, Endian.little);
  cdh.setUint16(4, 20, Endian.little);
  cdh.setUint16(6, 20, Endian.little);
  cdh.setUint16(10, method, Endian.little);
  cdh.setUint32(20, payload.length, Endian.little);
  cdh.setUint32(24, content.length, Endian.little);
  cdh.setUint16(28, nameBytes.length, Endian.little);
  cdh.setUint32(42, 0, Endian.little);
  out.add(cdh.buffer.asUint8List());
  out.add(nameBytes);

  final cdSize = out.length - cdOffset;

  // EOCD
  final eocd = ByteData(22);
  eocd.setUint32(0, 0x06054b50, Endian.little);
  eocd.setUint16(8, 1, Endian.little);
  eocd.setUint16(10, 1, Endian.little);
  eocd.setUint32(12, cdSize, Endian.little);
  eocd.setUint32(16, cdOffset, Endian.little);
  out.add(eocd.buffer.asUint8List());

  return out.toBytes();
}

void main() {
  group('DeckFileService - CSV parsing tests', () {
    test('parses comma-separated values properly', () {
      const csv = '''
Pertanyaan,Jawaban
Apa itu FSRS?,Free Spaced Repetition Scheduler
Apa itu SM-2?,SuperMemo 2
''';
      final result = DeckFileService.parseCsvContent(csv);
      expect(result.length, 2);
      expect(result[0]['front'], 'Apa itu FSRS?');
      expect(result[0]['back'], 'Free Spaced Repetition Scheduler');
      expect(result[1]['front'], 'Apa itu SM-2?');
      expect(result[1]['back'], 'SuperMemo 2');
    });

    test('parses tab-separated values (TSV) with hint', () {
      const tsv = 'Question\tAnswer\tHint\nBonjour\tHalo\tBahasa Prancis';
      final result = DeckFileService.parseCsvContent(tsv);
      expect(result.length, 1);
      expect(result[0]['front'], 'Bonjour\n--hint--\nBahasa Prancis');
      expect(result[0]['back'], 'Halo');
    });

    test('parses semicolon and quotes correctly', () {
      const csv = '"Kucing";"Cat";"Hewan berbulu"\n"Anjing";"Dog";"Canine"';
      final result = DeckFileService.parseCsvContent(csv);
      expect(result.length, 2);
      expect(result[0]['front'], 'Kucing\n--hint--\nHewan berbulu');
      expect(result[0]['back'], 'Cat');
      expect(result[1]['front'], 'Anjing\n--hint--\nCanine');
      expect(result[1]['back'], 'Dog');
    });

    test('preserves commas, escaped quotes, and embedded newlines', () {
      const csv =
          '\uFEFF"Question","Answer","Hint"\r\n'
          '"Apa arti ""belajar, aktif""?","Belajar dengan mengingat, bukan membaca.",'
          '"Contoh:\nambil kartu, lalu jawab"\r\n'
          '"Baris kedua","Jawaban kedua","Petunjuk kedua"';

      final result = DeckFileService.parseCsvContent(csv);

      expect(result, hasLength(2));
      expect(
        result[0]['front'],
        'Apa arti "belajar, aktif"?\n--hint--\nContoh:\nambil kartu, lalu jawab',
      );
      expect(result[0]['back'], 'Belajar dengan mengingat, bukan membaca.');
      expect(result[1]['front'], 'Baris kedua\n--hint--\nPetunjuk kedua');
    });

    test('ignores empty lines and unparsable lines', () {
      const csv = '\n\n   \nInvalidLineWithoutDelimiter\nSatu,One\n\n';
      final result = DeckFileService.parseCsvContent(csv);
      expect(result.length, 1);
      expect(result[0]['front'], 'Satu');
      expect(result[0]['back'], 'One');
    });
  });

  group('Image Occlusion & Anki .apkg ZIP extraction tests', () {
    test('OcclusionRect serializes and parses alt strings cleanly', () {
      const rects = [
        OcclusionRect(x: 0.125, y: 0.25, w: 0.3, h: 0.15),
        OcclusionRect(x: 0.5, y: 0.6, w: 0.2, h: 0.1),
      ];
      final alt = OcclusionRect.formatAlt(rects);
      expect(alt, startsWith('occlusion:'));

      final parsed = OcclusionRect.parseAlt(alt);
      expect(parsed.length, 2);
      expect(parsed[0].x, closeTo(0.125, 0.001));
      expect(parsed[0].y, closeTo(0.25, 0.001));
      expect(parsed[1].w, closeTo(0.2, 0.001));
      expect(OcclusionRect.parseAlt('Foto'), isEmpty);
    });

    test('AnkiApkgImporter extracts STORED and DEFLATE ZIP entries', () {
      final rawBytes = Uint8List.fromList(utf8.encode('{"0":"img.png"}'));
      final storedZip = _buildMinimalZip(
        fileName: 'media',
        content: rawBytes,
        deflate: false,
      );
      final deflateZip = _buildMinimalZip(
        fileName: 'media',
        content: rawBytes,
        deflate: true,
      );

      final storedEntries = AnkiApkgImporter.extractZipEntries(storedZip);
      expect(utf8.decode(storedEntries['media']!), '{"0":"img.png"}');

      final deflateEntries = AnkiApkgImporter.extractZipEntries(deflateZip);
      expect(utf8.decode(deflateEntries['media']!), '{"0":"img.png"}');
    });
  });
}

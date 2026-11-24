import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._();
  static final instance = TtsService._();

  static const _googleTtsEngine = 'com.google.android.tts';

  static const _englishMarkers = <String>{
    'the',
    'is',
    'are',
    'was',
    'were',
    'am',
    'be',
    'been',
    'being',
    'have',
    'has',
    'had',
    'do',
    'does',
    'did',
    'will',
    'would',
    'can',
    'could',
    'should',
    'what',
    'which',
    'who',
    'whom',
    'whose',
    'where',
    'when',
    'why',
    'how',
    'this',
    'that',
    'these',
    'those',
    'with',
    'from',
    'for',
    'and',
    'or',
    'but',
    'not',
    'in',
    'on',
    'at',
    'to',
    'of',
    'by',
    'as',
    'an',
    'into',
    'between',
    'through',
    'about',
    'you',
    'your',
    'they',
    'their',
    'we',
    'our',
    'it',
    'its',
  };

  static const _indonesianMarkers = <String>{
    'yang',
    'dan',
    'di',
    'ke',
    'dari',
    'untuk',
    'adalah',
    'ini',
    'itu',
    'dengan',
    'pada',
    'atau',
    'sebagai',
    'dalam',
    'tidak',
    'bukan',
    'apa',
    'apakah',
    'siapa',
    'mengapa',
    'bagaimana',
    'kapan',
    'dimana',
    'berapa',
    'sebuah',
    'merupakan',
    'oleh',
    'karena',
    'jika',
    'agar',
    'tersebut',
    'akan',
    'dapat',
    'bisa',
    'harus',
    'kita',
    'kami',
    'mereka',
    'anda',
    'saya',
    'aku',
  };

  static const _preferredVoiceMarkers = <String, int>{
    'neural': 30,
    'wavenet': 30,
    'natural': 30,
    'x-ide': 25,
    'x-idd': 25,
    'x-dfz': 25,
    'x-iob': 25,
    'x-sfg': 25,
    'x-tpf': 25,
    'local': 15,
    'high': 10,
  };

  FlutterTts? _flutterTts;
  bool _isInitialized = false;
  String? _activeLanguage;
  List<Map<String, String>> _cachedVoices = const [];

  Future<void> _init() async {
    if (_isInitialized) return;
    try {
      final tts = FlutterTts();
      _flutterTts = tts;

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          final engines = await tts.getEngines;
          if (engines is List && engines.contains(_googleTtsEngine)) {
            await tts.setEngine(_googleTtsEngine);
          }
        } catch (e) {
          debugPrint('[TtsService] Engine selection skipped: $e');
        }
      }

      await tts.setSpeechRate(0.48);
      await tts.setVolume(1.0);
      await tts.setPitch(1.0);
      try {
        await tts.awaitSpeakCompletion(true);
      } catch (e) {
        debugPrint('[TtsService] awaitSpeakCompletion skipped: $e');
      }

      await _refreshVoices(tts);
      _isInitialized = true;
    } catch (e) {
      debugPrint('[TtsService] Init error: $e');
    }
  }

  Future<void> _refreshVoices(FlutterTts tts) async {
    try {
      final rawVoices = await tts.getVoices;
      if (rawVoices is List) {
        _cachedVoices = rawVoices
            .whereType<Map>()
            .map(
              (v) => v.map(
                (key, value) => MapEntry(key.toString(), value.toString()),
              ),
            )
            .where(
              (v) =>
                  (v['name'] ?? '').isNotEmpty &&
                  (v['locale'] ?? '').isNotEmpty,
            )
            .toList();
      }
    } catch (e) {
      debugPrint('[TtsService] Voice lookup skipped: $e');
    }
  }

  /// Cleans text from Markdown, hints, and cloze syntax before speaking.
  static String cleanTextForSpeech(String raw) {
    var text = raw;
    if (text.contains('--hint--')) {
      text = text.split('--hint--')[0];
    }
    text = text.replaceAll(RegExp(r'!\[.*?\]\(.*?\)'), '');
    text = text.replaceAllMapped(
      RegExp(r'\[(.*?)\]\(.*?\)'),
      (m) => m[1] ?? '',
    );
    text = text.replaceAllMapped(
      RegExp(r'\{\{c\d+::(.*?)(?:::.*?)?\}\}', dotAll: true),
      (m) => m[1] ?? '',
    );
    text = text.replaceAllMapped(
      RegExp(r'\{\{(.*?)\}\}', dotAll: true),
      (m) => m[1] ?? '',
    );
    text = text.replaceAll(RegExp(r'[*_#`~>]'), '');
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    return text.trim();
  }

  /// Detects a BCP-47 speech locale from script or Indonesian/English cues.
  static String detectLanguage(String text) {
    if (RegExp(r'[\u3040-\u309F\u30A0-\u30FF]').hasMatch(text)) {
      return 'ja-JP';
    }
    if (RegExp(r'[\uAC00-\uD7AF\u1100-\u11FF]').hasMatch(text)) {
      return 'ko-KR';
    }
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
      return 'ar-SA';
    }
    if (RegExp(r'[\u4E00-\u9FFF]').hasMatch(text)) {
      return 'zh-CN';
    }

    final words = RegExp(r"[a-z']+")
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();

    var enScore = 0;
    var idScore = 0;
    for (final word in words) {
      if (_englishMarkers.contains(word)) {
        enScore += 2;
      } else if ((word.endsWith('tion') ||
              word.endsWith('tions') ||
              word.endsWith('ment') ||
              word.endsWith('ness') ||
              word.endsWith('able')) &&
          word.length > 5) {
        enScore += 1;
      } else if (word.endsWith('ing') && word.length > 5) {
        enScore += 1;
      }

      if (_indonesianMarkers.contains(word)) {
        idScore += 2;
      } else if ((word.startsWith('meng') ||
              word.startsWith('meny') ||
              word.startsWith('memb') ||
              word.startsWith('mend') ||
              word.endsWith('nya') ||
              word.endsWith('kan')) &&
          word.length > 5) {
        idScore += 1;
      }
    }

    return enScore > idScore ? 'en-US' : 'id-ID';
  }

  Future<void> _applyBestVoiceForLanguage(String langCode) async {
    final tts = _flutterTts;
    if (tts == null) return;
    if (_cachedVoices.isEmpty) {
      await _refreshVoices(tts);
    }
    if (_cachedVoices.isEmpty) return;

    final targetLocale = langCode.replaceAll('_', '-').toLowerCase();
    final targetPrefix = targetLocale.split('-').first;

    Map<String, String>? bestVoice;
    var bestScore = -1;

    for (final voice in _cachedVoices) {
      final voiceLocale = (voice['locale'] ?? '')
          .replaceAll('_', '-')
          .toLowerCase();
      final voicePrefix = voiceLocale.split('-').first;
      if (voicePrefix != targetPrefix) continue;

      var score = voiceLocale == targetLocale ? 20 : 1;
      final name = (voice['name'] ?? '').toLowerCase();
      for (final entry in _preferredVoiceMarkers.entries) {
        if (name.contains(entry.key)) {
          score += entry.value;
        }
      }

      if (score > bestScore) {
        bestScore = score;
        bestVoice = voice;
      }
    }

    if (bestVoice != null) {
      try {
        await tts.setVoice({
          'name': bestVoice['name']!,
          'locale': bestVoice['locale']!,
        });
      } catch (e) {
        debugPrint('[TtsService] setVoice skipped: $e');
      }
    }
  }

  Future<void> speak(String text, {String? language}) async {
    try {
      await _init();
      final clean = cleanTextForSpeech(text);
      if (clean.isEmpty) return;

      final targetLanguage = language ?? detectLanguage(clean);
      if (targetLanguage != _activeLanguage) {
        await _flutterTts?.setLanguage(targetLanguage);
        await _applyBestVoiceForLanguage(targetLanguage);
        _activeLanguage = targetLanguage;
      }
      await _flutterTts?.stop();
      await _flutterTts?.speak(clean);
    } catch (e) {
      debugPrint('[TtsService] Speak error: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts?.stop();
    } catch (_) {}
  }
}

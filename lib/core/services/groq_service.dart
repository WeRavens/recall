import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';

class GroqEvaluationResult {
  final bool isCorrect;
  final int score; // 0 - 100
  final String feedback;
  final ReviewRating suggestedRating;

  const GroqEvaluationResult({
    required this.isCorrect,
    required this.score,
    required this.feedback,
    required this.suggestedRating,
  });
}

class LeagueExamQuestion {
  final int number;
  final String deckName;
  final String question;
  final String referenceFront;
  final String referenceBack;

  const LeagueExamQuestion({
    required this.number,
    required this.deckName,
    required this.question,
    required this.referenceFront,
    required this.referenceBack,
  });

  Map<String, dynamic> toJson() => {
        'number': number,
        'deckName': deckName,
        'question': question,
        'referenceFront': referenceFront,
        'referenceBack': referenceBack,
      };

  factory LeagueExamQuestion.fromJson(Map<String, dynamic> map) {
    return LeagueExamQuestion(
      number: (map['number'] as num?)?.toInt() ?? 1,
      deckName: (map['deckName'] ?? 'Materi').toString(),
      question: (map['question'] ?? '').toString(),
      referenceFront: (map['referenceFront'] ?? '').toString(),
      referenceBack: (map['referenceBack'] ?? '').toString(),
    );
  }
}

class LeagueExamEvaluationItem {
  final int number;
  final int score; // 0 - 100
  final String feedback;

  const LeagueExamEvaluationItem({
    required this.number,
    required this.score,
    required this.feedback,
  });
}

class GroqService {
  /// Never embed a provider secret in a mobile app. Configure this URL to a
  /// server-side proxy with `--dart-define=RECALL_AI_ENDPOINT=https://...`.
  /// The proxy owns the Groq credential and enforces authentication/rate limits.
  static const String proxyEndpoint = String.fromEnvironment(
    'RECALL_AI_ENDPOINT',
  );

  /// Local testing only. Never provide this define to a release build.
  static const String _debugApiKey = String.fromEnvironment(
    'RECALL_AI_TEST_API_KEY',
  );
  static const String apiUrl =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String modelsUrl = 'https://api.groq.com/openai/v1/models';
  static const String modelName = 'openai/gpt-oss-120b';
  static const String fastModelName = 'openai/gpt-oss-20b';
  static const String smartGeneratorModelName = 'openai/gpt-oss-120b';
  static const List<String> fallbackChatModels = [
    'openai/gpt-oss-20b',
    'openai/gpt-oss-120b',
    'qwen/qwen3.8-27b',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'qwen/qwen3-32b',
    'llama-3.3-70b-versatile',
    'llama-3.1-8b-instant',
  ];
  static String? _cachedWorkingModel;
  static http.Client _client = http.Client();

  @visibleForTesting
  static set client(http.Client client) => _client = client;

  @visibleForTesting
  static void resetClient() {
    _client.close();
    _client = http.Client();
    _cachedWorkingModel = null;
  }

  static String sanitizeApiKey(String? raw) {
    var cleaned = (raw ?? '').trim();
    cleaned = cleaned.replaceAll(RegExp(r'''^['"]+|['"]+$'''), '').trim();
    cleaned = cleaned.replaceFirst(RegExp(r'^bearer\s+', caseSensitive: false), '');
    cleaned = cleaned.replaceAll(RegExp(r'''[\s'"]'''), '');
    return cleaned;
  }

  static bool get isAiConfigured =>
      proxyEndpoint.isNotEmpty || (kDebugMode && _debugApiKey.isNotEmpty);

  static String _resolveApiKey(String? customApiKey) {
    final suppliedKey = sanitizeApiKey(customApiKey);
    if (suppliedKey.isNotEmpty) return suppliedKey;
    return kDebugMode ? sanitizeApiKey(_debugApiKey) : '';
  }

  static bool _shouldUseProxy(String? customApiKey) {
    final hasSuppliedKey = sanitizeApiKey(customApiKey).isNotEmpty;
    return !hasSuppliedKey && proxyEndpoint.isNotEmpty;
  }

  static Map<String, dynamic> _extractJsonObject(String raw) {
    var contentStr = raw.trim();
    if (contentStr.startsWith('```')) {
      contentStr = contentStr.replaceAll(
        RegExp(r'^```(json)?\s*', caseSensitive: false),
        '',
      );
      contentStr = contentStr.replaceAll(RegExp(r'\s*```$'), '');
    }
    final jsonStart = contentStr.indexOf('{');
    final jsonEnd = contentStr.lastIndexOf('}');
    if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
      contentStr = contentStr.substring(jsonStart, jsonEnd + 1);
    }
    final decoded = jsonDecode(contentStr);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('Respons AI bukan objek JSON');
  }

  static String _describeHttpError(
    int statusCode,
    String body, {
    String languageCode = 'id',
  }) {
    final l10n = AppLocalizations.forCode(languageCode);
    if (statusCode == 401) {
      return l10n.tr('sp_ai_err_401');
    }
    if (statusCode == 403) {
      return l10n.tr('sp_ai_err_403');
    }
    if (statusCode == 404) {
      return l10n.tr('sp_ai_err_404');
    }
    if (statusCode == 429) {
      return l10n.tr('sp_ai_err_429');
    }
    if (statusCode == 400) {
      return l10n.tr('sp_ai_err_400');
    }
    return l10n.tr('sp_ai_err_code', {'code': statusCode});
  }

  /// Queries Groq `/models` endpoint to discover active chat-capable models.
  static Future<List<String>> _discoverAvailableChatModels(String apiKey) async {
    try {
      final response = await _client
          .get(
            Uri.parse(modelsUrl),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json; charset=utf-8',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        return const [];
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic> || decoded['data'] is! List) {
        return const [];
      }
      const excluded = [
        'whisper',
        'tts',
        'orpheus',
        'guard',
        'safeguard',
        'embed',
      ];
      final models = <String>[];
      for (final item in decoded['data'] as List<dynamic>) {
        if (item is Map && item['id'] is String) {
          final id = (item['id'] as String).trim();
          final lower = id.toLowerCase();
          if (id.isNotEmpty && !excluded.any(lower.contains)) {
            models.add(id);
          }
        }
      }
      return models;
    } catch (e) {
      debugPrint('[GroqService] Model discovery failed: $e');
      return const [];
    }
  }

  /// Sends a chat completion request, retrying across fallback/discovered models on 404 or 400.
  static Future<({http.Response response, String modelUsed})>
  _postChatCompletion({
    required Uri uri,
    required Map<String, String> headers,
    required String preferredModel,
    required List<Map<String, String>> messages,
    double? temperature,
    int? maxTokens,
    Duration timeout = const Duration(seconds: 14),
    required String apiKey,
    required bool useProxy,
  }) async {
    Future<http.Response> sendWithModel(String model) {
      return _client
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'model': model,
              'messages': messages,
              'temperature': ?temperature,
              'max_tokens': ?maxTokens,
            }),
          )
          .timeout(timeout);
    }

    final seen = <String>{};
    final candidates = <String>[
      preferredModel,
      ?_cachedWorkingModel,
      ...fallbackChatModels,
    ].where((m) => m.isNotEmpty && seen.add(m)).toList();

    final attempted = <String>{};
    ({http.Response response, String modelUsed})? lastResult;

    for (final model in candidates) {
      attempted.add(model);
      final response = await sendWithModel(model);
      lastResult = (response: response, modelUsed: model);
      debugPrint('[GroqService] ($model) Status Code: ${response.statusCode}');
      if (response.statusCode == 200) {
        _cachedWorkingModel = model;
        return lastResult;
      }
      debugPrint('[GroqService] HTTP Error Body: ${response.body}');
      if (response.statusCode != 404 &&
          response.statusCode != 400 &&
          response.statusCode != 429) {
        return lastResult;
      }
    }

    if (!useProxy && apiKey.isNotEmpty) {
      final discovered = await _discoverAvailableChatModels(apiKey);
      for (final model
          in discovered.where((m) => !attempted.contains(m)).take(2)) {
        attempted.add(model);
        final response = await sendWithModel(model);
        lastResult = (response: response, modelUsed: model);
        debugPrint(
          '[GroqService] (discovered $model) Status Code: ${response.statusCode}',
        );
        if (response.statusCode == 200) {
          _cachedWorkingModel = model;
          return lastResult;
        }
        debugPrint('[GroqService] HTTP Error Body: ${response.body}');
        if (response.statusCode != 404 && response.statusCode != 400) {
          return lastResult;
        }
      }
    }

    return lastResult!;
  }

  /// Tests a user-supplied Groq API key directly against Groq chat completions.
  static Future<({bool ok, String message})> testApiKey(
    String rawApiKey, {
    String languageCode = 'id',
  }) async {
    final l10n = AppLocalizations.forCode(languageCode);
    final key = sanitizeApiKey(rawApiKey);
    if (key.isEmpty) {
      return (ok: false, message: l10n.tr('sp_ai_test_empty'));
    }
    if (!key.startsWith('gsk_')) {
      return (
        ok: false,
        message: l10n.tr('sp_ai_test_invalid'),
      );
    }
    try {
      final result = await _postChatCompletion(
        uri: Uri.parse(apiUrl),
        headers: _requestHeaders(apiKey: key, useProxy: false),
        preferredModel: fastModelName,
        messages: const [
          {'role': 'user', 'content': 'Balas singkat: OK'},
        ],
        maxTokens: 5,
        timeout: const Duration(seconds: 12),
        apiKey: key,
        useProxy: false,
      );

      if (result.response.statusCode == 200) {
        return (
          ok: true,
          message: l10n.tr('sp_ai_test_ok'),
        );
      }
      return (
        ok: false,
        message: _describeHttpError(
          result.response.statusCode,
          result.response.body,
          languageCode: languageCode,
        ),
      );
    } catch (e) {
      return (
        ok: false,
        message: l10n.tr('sp_ai_test_fail', {'err': '$e'}),
      );
    }
  }

  static Map<String, String> _requestHeaders({
    required String apiKey,
    required bool useProxy,
    String? authToken,
  }) {
    final trimmedToken = authToken?.trim() ?? '';
    return {
      'Content-Type': 'application/json; charset=utf-8',
      if (!useProxy && apiKey.isNotEmpty) 'Authorization': 'Bearer $apiKey',
      if (useProxy && trimmedToken.isNotEmpty)
        'Authorization': 'Bearer $trimmedToken',
    };
  }

  /// Cleans markdown images and hints from text before AI evaluation
  static String _cleanText(String text) {
    String cleaned = text;
    if (cleaned.contains('--hint--')) {
      cleaned = cleaned.split('--hint--')[0];
    }
    // Remove markdown images: ![...](...)
    cleaned = cleaned.replaceAll(RegExp(r'!\[.*?\]\(.*?\)'), '');
    return cleaned.trim();
  }

  static String _languageDisplayName(String code) {
    return switch (code.trim().toLowerCase()) {
      'en' => 'English',
      'ja' => 'Japanese (日本語)',
      'ko' => 'Korean (한국어)',
      'ar' => 'Arabic (العربية)',
      'zh' => 'Simplified Chinese (中文)',
      'es' => 'Spanish (Español)',
      'de' => 'German (Deutsch)',
      _ => 'Indonesian (Bahasa Indonesia)',
    };
  }

  /// Generates creative mnemonics / memory hooks in the user's selected language.
  static Future<String> generateMnemonic({
    required String question,
    required String answer,
    String? customApiKey,
    String? authToken,
    bool forceOffline = false,
    String languageCode = 'id',
    void Function()? onRemoteSuccess,
  }) async {
    final key = _resolveApiKey(customApiKey);
    final useProxy = _shouldUseProxy(customApiKey);
    final cleanQ = _cleanText(question);
    final cleanA = _cleanText(answer);
    final targetLang = _languageDisplayName(languageCode);

    final prompt =
        '''
Anda adalah pakar teknik memori (Memory Grandmaster) dan jembatan keledai kreatif.
Tugas Anda: Buat trik mengingat (Mnemonic / memory hook) yang cerdas, visual, atau berupa analogi/asosiasi bunyi yang sangat mudah diingat dalam bahasa $targetLang untuk menghubungkan Pertanyaan dan Jawaban berikut:

Pertanyaan: "$cleanQ"
Jawaban: "$cleanA"

Format respon:
Tuliskan langsung 2-4 kalimat trik mengingat dalam bahasa $targetLang yang ringkas, kreatif, dan membekas di ingatan. Hindari basa-basi pembuka/penutup.
''';

    if (!forceOffline && (useProxy || key.isNotEmpty)) {
      try {
        final uri = Uri.parse(useProxy ? proxyEndpoint : apiUrl);
        final headers = _requestHeaders(
          apiKey: key,
          useProxy: useProxy,
          authToken: authToken,
        );

        final completion = await _postChatCompletion(
          uri: uri,
          headers: headers,
          preferredModel: fastModelName,
          messages: [
            {
              'role': 'system',
              'content':
                  'You are a creative educational mnemonic expert. Always respond in $targetLang.',
            },
            {'role': 'user', 'content': prompt},
          ],
          temperature: 0.7,
          maxTokens: 300,
          timeout: const Duration(seconds: 12),
          apiKey: key,
          useProxy: useProxy,
        );
        if (completion.response.statusCode == 200) {
          final decoded =
              jsonDecode(utf8.decode(completion.response.bodyBytes))
                  as Map<String, dynamic>;
          final content =
              decoded['choices']?[0]?['message']?['content'] as String?;
          if (content != null && content.trim().isNotEmpty) {
            onRemoteSuccess?.call();
            return content.trim();
          }
        }
      } catch (e) {
        debugPrint('[GroqService] Mnemonic error: $e');
      }
    }

    return AppLocalizations.forCode(languageCode).tr(
      'sp_ai_mnemonic_fallback',
      {'answer': cleanA, 'question': cleanQ},
    );
  }

  static GroqEvaluationResult _parseEvaluationResponse(
    http.Response response, {
    String languageCode = 'id',
  }) {
    final l10n = AppLocalizations.forCode(languageCode);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final contentStr =
        decoded['choices']?[0]?['message']?['content']?.toString() ?? '{}';
    final parsed = _extractJsonObject(contentStr);

    final isCorrect = parsed['is_correct'] as bool? ?? false;
    final score = (parsed['score'] as num?)?.toInt() ?? (isCorrect ? 80 : 30);
    final feedback =
        parsed['feedback'] as String? ??
        (isCorrect
            ? l10n.tr('sp_ai_parse_ok')
            : l10n.tr('sp_ai_parse_wrong'));
    final ratingStr = (parsed['suggested_rating'] as String? ?? '')
        .toLowerCase();

    final ReviewRating rating;
    if (ratingStr == 'easy') {
      rating = ReviewRating.easy;
    } else if (ratingStr == 'good') {
      rating = ReviewRating.good;
    } else if (ratingStr == 'hard') {
      rating = ReviewRating.hard;
    } else {
      rating = isCorrect ? ReviewRating.good : ReviewRating.again;
    }

    return GroqEvaluationResult(
      isCorrect: isCorrect,
      score: score,
      feedback: feedback,
      suggestedRating: rating,
    );
  }

  /// Evaluates user's answer semantically against the expected answer
  static Future<GroqEvaluationResult> evaluateAnswer({
    required String question,
    required String expectedAnswer,
    required String userAnswer,
    String? customApiKey,
    String? authToken,
    bool forceOffline = false,
    String languageCode = 'id',
    void Function()? onRemoteSuccess,
  }) async {
    // `customApiKey` supports BYOK (Bring Your Own Key) and local tests.
    // Public calls without BYOK use the proxy endpoint and daily user quota.
    final key = _resolveApiKey(customApiKey);
    final useProxy = _shouldUseProxy(customApiKey);

    final cleanQ = _cleanText(question);
    final cleanExpected = _cleanText(expectedAnswer);
    final cleanUser = userAnswer.trim();
    final targetLang = _languageDisplayName(languageCode);

    final prompt =
        '''
Anda adalah asisten penilai ujian pintar (AI Educational Examiner) untuk aplikasi flashcard Active Recall.
Tugas Anda: Bandingkan "Jawaban Pengguna" dengan "Kunci Jawaban Asli" berdasarkan konteks "Pertanyaan".

ATURAN PENILAIAN SEMANTIK:
1. SIFAT PENILAIAN FLEKSIBEL & SUBSTANSIAL:
   - Jawaban TIDAK harus persis kata demi kata.
   - Jika maksud inti, konsep esensial, atau logikanya benar, nyatakan BENAR (is_correct: true).
2. SINONIM & TERJEMAHAN DUA BAHASA (INDONESIA - INGGRIS):
   - Terima sinonim dan padanan bahasa (contoh: "green" = "hijau", "red" = "merah", "blue" = "biru", "computer" = "komputer", "database" = "basis data", "true" = "benar", "false" = "salah").
3. EKUIVALENSI TEKNIS & KONTEKS NYATA:
   - Pahami padanan teknis (contoh: untuk pertanyaan "ping google" dengan kunci "ping www.google.com" atau "ping google.com", jawaban "ping 8.8.8.8" adalah BENAR karena 8.8.8.8 adalah alamat IP publik Google DNS).
   - Singkatan umum, alias, atau format setara harus dihitung benar.
4. FORMAT PENULISAN:
   - Jangan hukum perbedaan huruf kapital/kecil, spasi ekstra, tanda baca, atau imbuhan kata kerja yang bermakna setara.

Pertanyaan: "$cleanQ"
Kunci Jawaban Asli: "$cleanExpected"
Jawaban Pengguna: "$cleanUser"

Keluarkan output HANYA dalam format JSON valid murni tanpa markdown/backticks:
{
  "is_correct": true,
  "score": 85,
  "feedback": "Short 1-2 sentence explanation in $targetLang explaining why the answer is correct or what is missing",
  "suggested_rating": "good"
}

Kriteria suggested_rating:
- "easy": jawaban sangat tepat, akurat, atau lengkap (score 90-100)
- "good": jawaban benar secara substansi meskipun redaksinya berbeda (score 70-89)
- "hard": jawaban mendekati tapi ada bagian penting yang kurang (score 50-69)
- "again": jawaban salah atau jauh dari konsep (score 0-49)
''';

    final l10n = AppLocalizations.forCode(languageCode);
    String? apiErrorReason;

    if (!forceOffline) {
      try {
        debugPrint('[GroqService] Sending evaluation to Groq API...');
        if (!useProxy && key.isEmpty) {
          throw StateError(l10n.tr('sp_ai_eval_unconfigured'));
        }

        final uri = Uri.parse(useProxy ? proxyEndpoint : apiUrl);
        final headers = _requestHeaders(
          apiKey: key,
          useProxy: useProxy,
          authToken: authToken,
        );

        final messages = [
          {
            'role': 'system',
            'content':
                'You are a precise educational grading assistant that outputs JSON only.',
          },
          {'role': 'user', 'content': prompt},
        ];

        var completion = await _postChatCompletion(
          uri: uri,
          headers: headers,
          preferredModel: fastModelName,
          messages: messages,
          temperature: 0.1,
          timeout: const Duration(seconds: 14),
          apiKey: key,
          useProxy: useProxy,
        );

        for (var attempt = 0; attempt < 2; attempt++) {
          if (completion.response.statusCode != 200) {
            apiErrorReason = _describeHttpError(
              completion.response.statusCode,
              completion.response.body,
              languageCode: languageCode,
            );
            break;
          }
          try {
            final evaluated = _parseEvaluationResponse(
              completion.response,
              languageCode: languageCode,
            );
            debugPrint(
              '[GroqService] Result: isCorrect=${evaluated.isCorrect}, score=${evaluated.score}, rating=${evaluated.suggestedRating}',
            );
            onRemoteSuccess?.call();
            return evaluated;
          } catch (parseError) {
            debugPrint(
              '[GroqService] JSON parse error (${completion.modelUsed}): $parseError',
            );
            apiErrorReason = l10n.tr('sp_ai_parse_err_fmt', {
              'model': completion.modelUsed,
            });
            if (attempt == 0 &&
                completion.modelUsed != smartGeneratorModelName) {
              completion = await _postChatCompletion(
                uri: uri,
                headers: headers,
                preferredModel: smartGeneratorModelName,
                messages: messages,
                temperature: 0.1,
                timeout: const Duration(seconds: 14),
                apiKey: key,
                useProxy: useProxy,
              );
              continue;
            }
            break;
          }
        }
      } catch (e, stack) {
        debugPrint('[GroqService] Exception occurred: $e\n$stack');
      }
    }

    // Heuristic fallback if network fails or quota exhausted
    final isRoughMatch = _heuristicMatch(cleanExpected, cleanUser);
    final String fallbackFeedback;
    if (forceOffline) {
      fallbackFeedback = isRoughMatch
          ? l10n.tr('sp_ai_fb_quota_match')
          : l10n.tr('sp_ai_fb_quota_miss');
    } else if (!useProxy && key.isEmpty) {
      fallbackFeedback = isRoughMatch
          ? l10n.tr('sp_ai_fb_unconf_match')
          : l10n.tr('sp_ai_fb_unconf_miss');
    } else if (apiErrorReason != null) {
      fallbackFeedback = isRoughMatch
          ? l10n.tr('sp_ai_fb_err_match', {'reason': apiErrorReason})
          : l10n.tr('sp_ai_fb_err_miss', {'reason': apiErrorReason});
    } else {
      fallbackFeedback = isRoughMatch
          ? l10n.tr('sp_ai_fb_offline_match')
          : l10n.tr('sp_ai_fb_offline_miss');
    }

    return GroqEvaluationResult(
      isCorrect: isRoughMatch,
      score: isRoughMatch ? 75 : 30,
      feedback: fallbackFeedback,
      suggestedRating: isRoughMatch ? ReviewRating.good : ReviewRating.again,
    );
  }

  static bool _heuristicMatch(String expected, String user) {
    final expLower = expected.trim().toLowerCase();
    final userLower = user.trim().toLowerCase();
    if (expLower.isEmpty || userLower.isEmpty) return false;

    if (expLower == userLower) {
      return true;
    }

    // Common bilingual dictionary pairs
    final Map<String, String> translations = {
      'green': 'hijau',
      'hijau': 'green',
      'red': 'merah',
      'merah': 'red',
      'blue': 'biru',
      'biru': 'blue',
      'black': 'hitam',
      'hitam': 'black',
      'white': 'putih',
      'putih': 'white',
      'yellow': 'kuning',
      'kuning': 'yellow',
      'computer': 'komputer',
      'komputer': 'computer',
      '8.8.8.8': 'google',
      'google': '8.8.8.8',
    };

    if (translations[userLower] == expLower ||
        translations[expLower] == userLower) {
      return true;
    }

    Set<String> normalizedWords(String text) {
      return text
          .split(RegExp(r'\s+'))
          .map(
            (word) => word
                .toLowerCase()
                .replaceFirst(RegExp(r'^www\.'), '')
                .replaceFirst(RegExp(r'\.(com|org|net)$'), '')
                .replaceAll(RegExp(r'^[^\w]+|[^\w]+$'), ''),
          )
          .where((word) => word.length > 2)
          .toSet();
    }

    Set<String> expandTranslations(Set<String> words) {
      final expanded = <String>{...words};
      for (final word in words) {
        final translation = translations[word];
        if (translation != null) expanded.add(translation);
      }
      return expanded;
    }

    final expectedWords = expandTranslations(normalizedWords(expLower));
    final userWords = expandTranslations(normalizedWords(userLower));
    if (expectedWords.isEmpty || userWords.isEmpty) return false;

    final overlap = expectedWords.intersection(userWords).length;
    return overlap / expectedWords.length >= 0.6 &&
        overlap / userWords.length >= 0.5;
  }

  /// AI Flashcard Extraction from Raw Text/Notes
  static Future<List<Map<String, String>>> extractFlashcardsFromText({
    required String text,
    String mode = 'definition', // 'definition' or 'cloze'
    int cardCount = 0, // 0 = automatic
    String? customApiKey,
    String? authToken,
    bool forceOffline = false,
    String languageCode = 'id',
    void Function()? onRemoteSuccess,
  }) async {
    final l10n = AppLocalizations.forCode(languageCode);
    final targetLang = _languageDisplayName(languageCode);
    final key = _resolveApiKey(customApiKey);
    final useProxy = _shouldUseProxy(customApiKey);
    final countInstruction = cardCount > 0
        ? 'Create exactly $cardCount flashcard pairs.'
        : 'Extract as many key concepts as appropriate (between 3 and 10 flashcard pairs based on the material).';

    final modeInstruction = mode == 'cloze'
        ? '''Card format is CLOZE DELETION:
- In "front": write a complete sentence in $targetLang and hide the key term using double curly braces, e.g. "The capital of Japan is {{Tokyo}}".
- In "back": write only the hidden key term, e.g. "Tokyo".'''
        : '''Card format is DEFINITION & CONCEPT (Q&A):
- In "front": write a clear, focused question in $targetLang (e.g. "What is the primary function of mitochondria?").
- In "back": write a concise, accurate answer in $targetLang based strictly on the material.''';

    final systemPrompt =
        '''You are an educational flashcard extraction assistant. Read the user's study material and extract the most important points into Question ("front") and Answer ("back") pairs.
IMPORTANT LANGUAGE RULE:
- Write all questions ("front") and answers ("back") in $targetLang (unless the source text is explicitly teaching foreign-language vocabulary, in which case keep the target foreign word intact and write the prompt/explanation in $targetLang).
- Ignore URLs, citation numbers, or irrelevant filler text.
$modeInstruction
$countInstruction
Reply ONLY with a valid JSON array (no markdown or extra text):
[
  {"front": "...", "back": "..."},
  {"front": "...", "back": "..."}
]''';

    if (forceOffline) {
      return _fallbackExtract(text, mode: mode, countLimit: cardCount);
    }

    if (!useProxy && key.isEmpty) {
      throw StateError(l10n.tr('sp_ai_err_not_configured'));
    }

    try {
      final uri = Uri.parse(useProxy ? proxyEndpoint : apiUrl);
      final headers = _requestHeaders(
        apiKey: key,
        useProxy: useProxy,
        authToken: authToken,
      );

      final completion = await _postChatCompletion(
        uri: uri,
        headers: headers,
        preferredModel: smartGeneratorModelName,
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': text},
        ],
        temperature: 0.3,
        timeout: const Duration(seconds: 35),
        apiKey: key,
        useProxy: useProxy,
      );

      if (completion.response.statusCode != 200) {
        throw StateError(
          _describeHttpError(
            completion.response.statusCode,
            completion.response.body,
            languageCode: languageCode,
          ),
        );
      }

      final decoded =
          jsonDecode(utf8.decode(completion.response.bodyBytes))
              as Map<String, dynamic>;
      String contentStr =
          decoded['choices']?[0]?['message']?['content']
              ?.toString()
              .trim() ??
          '[]';

      // Bersihkan jika ada format ```json ... ```
      if (contentStr.startsWith('```')) {
        contentStr = contentStr.replaceAll(
          RegExp(r'^```(json)?\s*', caseSensitive: false),
          '',
        );
        contentStr = contentStr.replaceAll(RegExp(r'\s*```$'), '');
      }

      final jsonStart = contentStr.indexOf('[');
      final jsonEnd = contentStr.lastIndexOf(']');
      if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
        contentStr = contentStr.substring(jsonStart, jsonEnd + 1);
      }

      final parsedList = jsonDecode(contentStr) as List<dynamic>;
      final results = <Map<String, String>>[];

      for (final item in parsedList) {
        if (item is Map) {
          final q =
              (item['pertanyaan'] ??
                      item['front'] ??
                      item['question'] ??
                      '')
                  .toString()
                  .trim();
          final a =
              (item['jawaban'] ?? item['back'] ?? item['answer'] ?? '')
                  .toString()
                  .trim();
          if (q.isNotEmpty && a.isNotEmpty) {
            results.add({'front': q, 'back': a});
          }
        }
      }

      if (results.isEmpty) {
        throw StateError(l10n.tr('sp_ai_err_empty_extract'));
      }

      onRemoteSuccess?.call();
      return results;
    } on StateError {
      rethrow;
    } catch (e) {
      debugPrint('[GroqService] Error in extractFlashcardsFromText: $e');
      throw StateError(l10n.tr('sp_ai_err_connect', {'err': '$e'}));
    }
  }

  static List<Map<String, String>> _fallbackExtract(
    String text, {
    required String mode,
    int countLimit = 0,
  }) {
    final drafts = <Map<String, String>>[];
    // Bersihkan link URL
    final cleaned = text.replaceAll(RegExp(r'https?:\/\/\S+'), '');
    final lines = cleaned
        .split(RegExp(r'\r?\n|\.\s+'))
        .map((l) => l.trim())
        .where((l) => l.length >= 8);

    for (final line in lines) {
      if (mode == 'cloze') {
        final colonIdx = line.indexOf(':');
        if (colonIdx > 0 && colonIdx < line.length - 1) {
          final title = line.substring(0, colonIdx).trim();
          final body = line.substring(colonIdx + 1).trim();
          drafts.add({'front': '$title: {{$body}}', 'back': body});
        } else {
          drafts.add({'front': 'Lengkapi: {{$line}}', 'back': line});
        }
      } else {
        final patterns = [
          RegExp(r'^(.+?)\s+adalah\s+(.+)$', caseSensitive: false),
          RegExp(r'^(.+?)\s+merupakan\s+(.+)$', caseSensitive: false),
          RegExp(r'^(.+?)\s*:\s*(.+)$'),
        ];
        bool matched = false;
        for (final p in patterns) {
          final m = p.firstMatch(line);
          if (m != null && m.groupCount >= 2) {
            final term = m.group(1)?.trim() ?? '';
            final def = m.group(2)?.trim() ?? '';
            if (term.isNotEmpty && def.isNotEmpty && term.length < 50) {
              drafts.add({
                'front': 'Apa yang dimaksud dengan $term?',
                'back': def.endsWith('.') ? def : '$def.',
              });
              matched = true;
              break;
            }
          }
        }
        if (!matched && line.contains('?')) {
          final parts = line.split('?');
          if (parts.length >= 2 && parts[1].trim().isNotEmpty) {
            drafts.add({
              'front': '${parts[0].trim()}?',
              'back': parts.sublist(1).join('?').trim(),
            });
          }
        }
      }

      if (countLimit > 0 && drafts.length >= countLimit) {
        break;
      }
    }

    return drafts;
  }

  /// Generates [questionCount] cross-deck comprehension questions in a single batch AI call.
  static Future<List<LeagueExamQuestion>> generateWeeklyLeagueExam({
    required List<Map<String, String>> candidateCards,
    int questionCount = 20,
    String? customApiKey,
    String? authToken,
    bool forceOffline = false,
    bool requireOnlineApi = false,
    String languageCode = 'id',
    VoidCallback? onRemoteSuccess,
  }) async {
    if (candidateCards.isEmpty) return [];

    final key = _resolveApiKey(customApiKey);
    final useProxy = _shouldUseProxy(customApiKey);
    final targetLang = _languageDisplayName(languageCode);
    if (!forceOffline && (useProxy || key.isNotEmpty)) {
      try {
        final cardsJson = jsonEncode(
          candidateCards
              .take(40)
              .map(
                (c) => {
                  'deck': c['deckName'] ?? 'Umum',
                  'front': c['front'] ?? '',
                  'back': c['back'] ?? '',
                },
              )
              .toList(),
        );

        final prompt = '''
Kamu adalah penguji ahli untuk Ujian Liga Mingguan aplikasi flashcard Recall.
Berikut adalah daftar materi kartu pengguna lintas beberapa deck:
$cardsJson

Tugasmu:
1. ABAIKAN catatan pribadi/rumah tangga yang tidak bersifat ilmu pengetahuan (misalnya lokasi kunci kamar, barang rumah, password pribadi) atau isi yang asal-asalan.
2. Buat tepat $questionCount soal uji pemahaman yang dibagi SEMERATA mungkin antar semua deck ilmu pengetahuan yang valid di atas.
3. Jangan menyalin mentah teks "front". Ubah menjadi pertanyaan aktif atau tantangan penerapan konsep dalam bahasa $targetLang yang jelas! Contoh: jika materinya "(bahasa jepang: pengenalan diri)", buat soal seperti "Coba perkenalkan dirimu dalam bahasa Jepang lengkap dengan sapaan dan penyebutan nama!" (ditulis dalam $targetLang).
4. Format wajib HANYA JSON valid seperti ini tanpa teks tambahan:
{"questions":[{"number":1,"deckName":"...","question":"...","referenceFront":"...","referenceBack":"..."}]}
''';

        final uri = Uri.parse(useProxy ? proxyEndpoint : apiUrl);
        final headers = _requestHeaders(
          apiKey: key,
          useProxy: useProxy,
          authToken: authToken,
        );
        final completion = await _postChatCompletion(
          uri: uri,
          headers: headers,
          preferredModel: smartGeneratorModelName,
          messages: [
            {
              'role': 'system',
              'content':
                  'You generate structured JSON comprehension exams in $targetLang.',
            },
            {'role': 'user', 'content': prompt},
          ],
          temperature: 0.35,
          maxTokens: 2800,
          timeout: const Duration(seconds: 28),
          apiKey: key,
          useProxy: useProxy,
        );

        if (completion.response.statusCode == 200) {
          final bodyMap = jsonDecode(completion.response.body);
          final rawContent =
              bodyMap['choices'][0]['message']['content'] as String;
          final parsed = _extractJsonObject(rawContent);
          final listRaw = parsed['questions'];
          if (listRaw is List) {
            final parsedQuestions = <LeagueExamQuestion>[];
            for (var i = 0; i < listRaw.length; i++) {
              final item = listRaw[i];
              if (item is Map) {
                final qText = (item['question'] ?? '').toString().trim();
                final dName = (item['deckName'] ?? 'Materi').toString().trim();
                final rFront = (item['referenceFront'] ?? '').toString().trim();
                final rBack = (item['referenceBack'] ?? '').toString().trim();
                if (qText.isNotEmpty) {
                  parsedQuestions.add(
                    LeagueExamQuestion(
                      number: parsedQuestions.length + 1,
                      deckName: dName.isEmpty ? 'Materi' : dName,
                      question: qText,
                      referenceFront: rFront,
                      referenceBack: rBack,
                    ),
                  );
                }
              }
            }
            if (parsedQuestions.isNotEmpty) {
              onRemoteSuccess?.call();
              return parsedQuestions.take(questionCount).toList();
            }
          }
        }
      } catch (e) {
        debugPrint('[GroqService] Error in generateWeeklyLeagueExam: $e');
      }
    }

    return [];
  }

  /// Evaluates submitted exam answers in a single batch AI call, returning 0-100 scores + praise/motivation.
  static Future<List<LeagueExamEvaluationItem>> evaluateWeeklyLeagueExamBatch({
    required List<Map<String, String>> submissions,
    String? customApiKey,
    String? authToken,
    bool forceOffline = false,
    bool requireOnlineApi = false,
    String languageCode = 'id',
    VoidCallback? onRemoteSuccess,
  }) async {
    if (submissions.isEmpty) return [];

    final key = _resolveApiKey(customApiKey);
    final useProxy = _shouldUseProxy(customApiKey);
    final targetLang = _languageDisplayName(languageCode);
    if (!forceOffline && (useProxy || key.isNotEmpty)) {
      try {
        final payloadJson = jsonEncode(submissions);
        final prompt = '''
Kamu adalah mentor belajar yang adil dan menyemangati di aplikasi Recall.
Evaluasi seluruh jawaban Ujian Liga Mingguan berikut dalam satu batch.
Untuk setiap nomor:
- Nilai akurasi pemahaman user antara 0 hingga 100 (jawaban kosong atau asal-asalan = 0).
- Berikan masukan singkat dalam bahasa $targetLang yang berisi pujian atas bagian yang benar, koreksi bila perlu, dan kalimat motivasi yang hangat.

Data jawaban:
$payloadJson

Format wajib HANYA JSON valid:
{"evaluations":[{"number":1,"score":85,"feedback":"..."}]}
''';

        final uri = Uri.parse(useProxy ? proxyEndpoint : apiUrl);
        final headers = _requestHeaders(
          apiKey: key,
          useProxy: useProxy,
          authToken: authToken,
        );
        final completion = await _postChatCompletion(
          uri: uri,
          headers: headers,
          preferredModel: fastModelName,
          messages: [
            {
              'role': 'system',
              'content':
                  'You grade student answers accurately and output JSON only.',
            },
            {'role': 'user', 'content': prompt},
          ],
          temperature: 0.2,
          maxTokens: 2800,
          timeout: const Duration(seconds: 28),
          apiKey: key,
          useProxy: useProxy,
        );

        if (completion.response.statusCode == 200) {
          final bodyMap = jsonDecode(completion.response.body);
          final rawContent =
              bodyMap['choices'][0]['message']['content'] as String;
          final parsed = _extractJsonObject(rawContent);
          final listRaw = parsed['evaluations'];
          if (listRaw is List && listRaw.isNotEmpty) {
            final results = <LeagueExamEvaluationItem>[];
            for (var i = 0; i < submissions.length; i++) {
              final expectedNum =
                  int.tryParse(submissions[i]['number'] ?? '') ?? (i + 1);
              final matched = listRaw.whereType<Map>().firstWhere(
                (m) => (m['number'] as num?)?.toInt() == expectedNum,
                orElse: () => i < listRaw.length && listRaw[i] is Map
                    ? listRaw[i] as Map
                    : <String, dynamic>{},
              );
              final score = ((matched['score'] as num?)?.toInt() ?? -1);
              final feedback = (matched['feedback'] ?? '').toString().trim();
              if (score >= 0 && feedback.isNotEmpty) {
                results.add(
                  LeagueExamEvaluationItem(
                    number: expectedNum,
                    score: score.clamp(0, 100),
                    feedback: feedback,
                  ),
                );
              } else {
                results.add(
                  _fallbackEvaluateSingle(
                    submissions[i],
                    expectedNum,
                    languageCode: languageCode,
                  ),
                );
              }
            }
            onRemoteSuccess?.call();
            return results;
          }
        }
      } catch (e) {
        debugPrint('[GroqService] Error in evaluateWeeklyLeagueExamBatch: $e');
      }
    }

    if (requireOnlineApi) return [];

    return _fallbackEvaluateLeagueExam(submissions, languageCode: languageCode);
  }

  /// Generates [count] diverse weekly league bot profiles whose names match
  /// their assigned country codes and whose professions/bios are fresh each week.
  static Future<List<Map<String, dynamic>>> generateWeeklyLeagueBots({
    required String weekKey,
    required List<String> allowedCountryCodes,
    int count = 20,
    String languageCode = 'id',
    String? customApiKey,
    String? authToken,
  }) async {
    final key = _resolveApiKey(customApiKey);
    final useProxy = _shouldUseProxy(customApiKey);
    if (!useProxy && key.isEmpty) return [];

    final targetLang = _languageDisplayName(languageCode);
    final countriesStr = allowedCountryCodes.join(', ');
    final prompt = '''
Generate $count fictional, realistic participants for the Recall flashcard weekly league ($weekKey).
Allowed country codes: $countriesStr

STRICT RULES:
1. Choose diverse country codes from the allowed list.
2. Each participant's "name" MUST be culturally authentic for their "countryCode" (e.g. SG -> Wei Ming Tan / Nurul Huda / Kavitha Nair; JP -> Haruto Sato; KR -> Minjun Kim; DE -> Lukas Weber; ID -> Raka Pratama; US -> Liam Carter; SA -> Omar Al-Qahtani). NEVER assign an Indonesian name to SG, JP, DE, US, etc.
3. Each participant's "profession" MUST be a unique, creative profession or study field in $targetLang (2-4 words, e.g. Marine Biologist, Data Analyst, Architecture Student, Pastry Chef, Polyglot, Quantum Physics, etc.)—avoid repeating the same professions.
4. Each participant's "bio" MUST be a short 1-sentence study motivation in $targetLang (max 85 characters).
5. "avatarIndex" MUST be an integer 0..11 matching the closest icon theme (0=school, 1=medical, 2=tech, 3=university, 4=language, 5=science, 6=engineering, 7=law, 8=business, 9=art/design, 10=educator, 11=competitive exam).

Return ONLY valid JSON:
{"bots":[{"name":"...","countryCode":"SG","profession":"...","bio":"...","avatarIndex":2}]}
''';

    try {
      final uri = Uri.parse(useProxy ? proxyEndpoint : apiUrl);
      final headers = _requestHeaders(
        apiKey: key,
        useProxy: useProxy,
        authToken: authToken,
      );
      final completion = await _postChatCompletion(
        uri: uri,
        headers: headers,
        preferredModel: fastModelName,
        messages: [
          {
            'role': 'system',
            'content':
                'You generate diverse, culturally accurate JSON character rosters. Output JSON only.',
          },
          {'role': 'user', 'content': prompt},
        ],
        temperature: 0.85,
        maxTokens: 2400,
        timeout: const Duration(seconds: 20),
        apiKey: key,
        useProxy: useProxy,
      );

      if (completion.response.statusCode == 200) {
        final bodyMap =
            jsonDecode(utf8.decode(completion.response.bodyBytes))
                as Map<String, dynamic>;
        final rawContent =
            bodyMap['choices']?[0]?['message']?['content']?.toString() ?? '{}';
        final parsed = _extractJsonObject(rawContent);
        final listRaw = parsed['bots'];
        if (listRaw is List) {
          final allowed = allowedCountryCodes.map((c) => c.toUpperCase()).toSet();
          final results = <Map<String, dynamic>>[];
          for (final item in listRaw) {
            if (item is! Map) continue;
            final name = (item['name'] ?? '').toString().trim();
            final code =
                (item['countryCode'] ?? '').toString().trim().toUpperCase();
            final profession = (item['profession'] ?? '').toString().trim();
            final bio = (item['bio'] ?? '').toString().trim();
            final avatarIdx =
                ((item['avatarIndex'] as num?)?.toInt() ?? 0).clamp(0, 11);
            if (name.isEmpty ||
                profession.isEmpty ||
                bio.isEmpty ||
                !allowed.contains(code)) {
              continue;
            }
            results.add({
              'name': name,
              'countryCode': code,
              'profession': profession,
              'bio': bio,
              'avatarIndex': avatarIdx,
            });
          }
          return results.take(count).toList();
        }
      }
    } catch (e) {
      debugPrint('[GroqService] Error in generateWeeklyLeagueBots: $e');
    }

    return [];
  }

  static List<LeagueExamEvaluationItem> _fallbackEvaluateLeagueExam(
    List<Map<String, String>> submissions, {
    String languageCode = 'id',
  }) {
    return [
      for (var i = 0; i < submissions.length; i++)
        _fallbackEvaluateSingle(
          submissions[i],
          int.tryParse(submissions[i]['number'] ?? '') ?? (i + 1),
          languageCode: languageCode,
        ),
    ];
  }

  static LeagueExamEvaluationItem _fallbackEvaluateSingle(
    Map<String, String> item,
    int number, {
    String languageCode = 'id',
  }) {
    final l10n = AppLocalizations.forCode(languageCode);
    final userAns = (item['userAnswer'] ?? '').trim();
    final refBack = (item['referenceBack'] ?? '').trim();

    if (userAns.isEmpty) {
      return LeagueExamEvaluationItem(
        number: number,
        score: 0,
        feedback: l10n.tr('sp_ai_exam_fb_empty'),
      );
    }

    if (_heuristicMatch(refBack, userAns)) {
      return LeagueExamEvaluationItem(
        number: number,
        score: 90,
        feedback: l10n.tr('sp_ai_exam_fb_great'),
      );
    }

    final expectedWords = refBack
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((w) => w.replaceAll(RegExp(r'[^\w]'), ''))
        .where((w) => w.length > 2)
        .toSet();
    final userWords = userAns
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((w) => w.replaceAll(RegExp(r'[^\w]'), ''))
        .where((w) => w.length > 2)
        .toSet();

    final overlap = expectedWords.intersection(userWords).length;
    if (expectedWords.isNotEmpty && overlap > 0) {
      final ratio = overlap / expectedWords.length;
      final score = (45 + (ratio * 45)).round().clamp(45, 85);
      return LeagueExamEvaluationItem(
        number: number,
        score: score,
        feedback: l10n.tr('sp_ai_exam_fb_good'),
      );
    }

    if (userAns.length >= 15) {
      return LeagueExamEvaluationItem(
        number: number,
        score: 40,
        feedback: l10n.tr('sp_ai_exam_fb_effort'),
      );
    }

    return LeagueExamEvaluationItem(
      number: number,
      score: 15,
      feedback: l10n.tr('sp_ai_exam_fb_short'),
    );
  }
}

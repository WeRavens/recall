import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:recall/core/services/groq_service.dart';

void main() {
  group('GroqService Offline Fallback & Heuristic Matching', () {
    tearDown(GroqService.resetClient);

    test('direct API requests include the supplied bearer token', () async {
      GroqService.client = MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer local-test-key');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'is_correct': true,
                    'score': 95,
                    'feedback': 'Jawaban tepat.',
                    'suggested_rating': 'easy',
                  }),
                },
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final result = await GroqService.evaluateAnswer(
        question: 'Apa ibu kota Indonesia?',
        expectedAnswer: 'Jakarta',
        userAnswer: 'Jakarta',
        customApiKey: 'local-test-key',
      );

      expect(result.isCorrect, isTrue);
      expect(result.score, 95);
    });

    test('Heuristic matching handles bilingual color green/hijau', () async {
      // Testing the offline fallback when network is absent or mocked
      final result = await GroqService.evaluateAnswer(
        question: 'apa warna G pada RGB',
        expectedAnswer: 'green',
        userAnswer: 'hijau',
      );

      expect(result.isCorrect, isTrue);
    });

    test('Heuristic matching handles ping google with 8.8.8.8', () async {
      final result = await GroqService.evaluateAnswer(
        question: 'ping google',
        expectedAnswer: 'ping www.google.com',
        userAnswer: 'ping 8.8.8.8',
      );

      expect(result.isCorrect, isTrue);
    });

    test('Heuristic matching detects completely wrong answer', () async {
      final result = await GroqService.evaluateAnswer(
        question: 'apa ibukota Indonesia?',
        expectedAnswer: 'Jakarta',
        userAnswer: 'Tokyo',
      );

      expect(result.isCorrect, isFalse);
    });

    test(
      'Heuristic fallback does not accept a tiny substring as correct',
      () async {
        final result = await GroqService.evaluateAnswer(
          question: 'Apa fungsi mitokondria?',
          expectedAnswer: 'Mitokondria menghasilkan energi untuk sel.',
          userAnswer: 'mit',
        );

        expect(result.isCorrect, isFalse);
      },
    );

    test('generateMnemonic returns valid memory trick', () async {
      final mnemonic = await GroqService.generateMnemonic(
        question: 'mitokondria',
        answer: 'powerhouse of the cell',
      );

      expect(mnemonic.isNotEmpty, isTrue);
      expect(mnemonic.length, greaterThan(10));
    });

    test(
      'evaluateAnswer uses fastModelName and triggers onRemoteSuccess on HTTP 200',
      () async {
        String? capturedModel;
        bool callbackCalled = false;

        GroqService.client = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          capturedModel = body['model'] as String?;
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content': jsonEncode({
                      'is_correct': true,
                      'score': 92,
                      'feedback': 'Bagus.',
                      'suggested_rating': 'easy',
                    }),
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final result = await GroqService.evaluateAnswer(
          question: 'Simbol air?',
          expectedAnswer: 'H2O',
          userAnswer: 'H2O',
          customApiKey: 'gsk_test_123',
          onRemoteSuccess: () => callbackCalled = true,
        );

        expect(capturedModel, GroqService.fastModelName);
        expect(callbackCalled, isTrue);
        expect(result.isCorrect, isTrue);
      },
    );

    test(
      'extractFlashcardsFromText uses smartGeneratorModelName and triggers onRemoteSuccess',
      () async {
        String? capturedModel;
        bool callbackCalled = false;

        GroqService.client = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          capturedModel = body['model'] as String?;
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content': jsonEncode([
                      {
                        'pertanyaan': 'Apa ibu kota Jepang?',
                        'jawaban': 'Tokyo',
                      },
                    ]),
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final drafts = await GroqService.extractFlashcardsFromText(
          text: 'Ibu kota negara Jepang adalah Tokyo.',
          customApiKey: 'gsk_test_123',
          onRemoteSuccess: () => callbackCalled = true,
        );

        expect(capturedModel, GroqService.smartGeneratorModelName);
        expect(callbackCalled, isTrue);
        expect(drafts.length, 1);
        expect(drafts.first['back'], 'Tokyo');
      },
    );

    test(
      'forceOffline skips HTTP request and does not invoke onRemoteSuccess',
      () async {
        bool httpCalled = false;
        bool callbackCalled = false;

        GroqService.client = MockClient((request) async {
          httpCalled = true;
          return http.Response('error', 500);
        });

        final result = await GroqService.evaluateAnswer(
          question: 'Ibu kota Indonesia?',
          expectedAnswer: 'Jakarta',
          userAnswer: 'Jakarta',
          customApiKey: 'gsk_test_123',
          forceOffline: true,
          onRemoteSuccess: () => callbackCalled = true,
        );

        expect(httpCalled, isFalse);
        expect(callbackCalled, isFalse);
        expect(result.isCorrect, isTrue);
      },
    );

    test(
      'sanitizes Bearer-prefixed API key and extracts JSON wrapped in markdown fences',
      () async {
        GroqService.client = MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer gsk_clean_key_789');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body.containsKey('response_format'), isFalse);
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content':
                        '```json\n{"is_correct": true, "score": 90, "feedback": "Mantap!", "suggested_rating": "easy"}\n```',
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final result = await GroqService.evaluateAnswer(
          question: 'Lambang Au?',
          expectedAnswer: 'Emas',
          userAnswer: 'Emas',
          customApiKey: '  "Bearer gsk_clean_key_789\n"  ',
        );

        expect(result.isCorrect, isTrue);
        expect(result.score, 90);
        expect(result.feedback, 'Mantap!');
      },
    );

    test(
      'surfaces explicit HTTP 401 reason instead of generic connection error',
      () async {
        GroqService.client = MockClient((request) async {
          return http.Response(
            '{"error":{"message":"Invalid API Key"}}',
            401,
          );
        });

        final result = await GroqService.evaluateAnswer(
          question: 'Ibu kota Perancis?',
          expectedAnswer: 'Paris',
          userAnswer: 'London',
          customApiKey: 'gsk_invalid',
        );

        expect(result.feedback, contains('401'));
      },
    );

    test(
      'automatically falls back to next model when primary model returns 404 (Enterprise-only)',
      () async {
        final evalAttemptedModels = <String>[];
        GroqService.client = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final model = body['model'] as String;
          evalAttemptedModels.add(model);
          if (evalAttemptedModels.length == 1) {
            return http.Response(
              '{"error":{"message":"The model does not exist","code":"model_not_found"}}',
              404,
            );
          }
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content': jsonEncode({
                      'is_correct': true,
                      'score': 94,
                      'feedback': 'Benar melalui model fallback.',
                      'suggested_rating': 'easy',
                    }),
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final evalResult = await GroqService.evaluateAnswer(
          question: 'Lambang kimia emas?',
          expectedAnswer: 'Au',
          userAnswer: 'Au',
          customApiKey: 'gsk_valid_key',
        );

        expect(evalAttemptedModels.length, 2);
        expect(evalAttemptedModels.first, GroqService.fastModelName);
        expect(evalAttemptedModels[1], isNot(GroqService.fastModelName));
        expect(evalResult.isCorrect, isTrue);
        expect(evalResult.feedback, 'Benar melalui model fallback.');

        GroqService.resetClient();
        final testAttemptedModels = <String>[];
        GroqService.client = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final model = body['model'] as String;
          testAttemptedModels.add(model);
          if (testAttemptedModels.length == 1) {
            return http.Response(
              '{"error":{"message":"model_not_found"}}',
              404,
            );
          }
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': 'OK'},
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final pingResult = await GroqService.testApiKey('gsk_valid_key');
        expect(testAttemptedModels.length, 2);
        expect(pingResult.ok, isTrue);
        expect(pingResult.message, contains('Terhubung ke layanan AI'));
      },
    );

    test(
      'discovers active model from /openai/v1/models when all static models return 404',
      () async {
        final chatModelsTried = <String>[];
        bool modelsEndpointCalled = false;

        GroqService.client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.toString() == GroqService.modelsUrl) {
            modelsEndpointCalled = true;
            return http.Response(
              jsonEncode({
                'data': [
                  {'id': 'whisper-large-v3'},
                  {'id': 'playai-tts'},
                  {'id': 'meta-llama/llama-guard-4-12b'},
                  {'id': 'active-chat-fallback-v1'},
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final model = body['model'] as String;
          chatModelsTried.add(model);

          if (model == 'active-chat-fallback-v1') {
            return http.Response(
              jsonEncode({
                'choices': [
                  {
                    'message': {
                      'content': jsonEncode({
                        'is_correct': true,
                        'score': 91,
                        'feedback': 'Berhasil lewat discovery.',
                        'suggested_rating': 'easy',
                      }),
                    },
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }

          return http.Response('{"error":{"code":"model_not_found"}}', 404);
        });

        final result = await GroqService.evaluateAnswer(
          question: 'Ibu kota Jepang?',
          expectedAnswer: 'Tokyo',
          userAnswer: 'Tokyo',
          customApiKey: 'gsk_valid_key',
        );

        expect(modelsEndpointCalled, isTrue);
        expect(chatModelsTried, isNot(contains('whisper-large-v3')));
        expect(chatModelsTried, contains('active-chat-fallback-v1'));
        expect(result.isCorrect, isTrue);
        expect(result.feedback, 'Berhasil lewat discovery.');
      },
    );

    test(
      'extractFlashcardsFromText throws when AI is requested without configuration instead of falling back',
      () async {
        await expectLater(
          GroqService.extractFlashcardsFromText(
            text: 'Fotosintesis adalah proses tumbuhan membuat makanan.',
            forceOffline: false,
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('belum dikonfigurasi'),
            ),
          ),
        );

        final offlineDrafts = await GroqService.extractFlashcardsFromText(
          text: 'Fotosintesis adalah proses tumbuhan membuat makanan.',
          forceOffline: true,
        );
        expect(offlineDrafts, isNotEmpty);
      },
    );

    // Network calls belong in a separately configured integration test. Unit
    // tests must never use a real provider key or make paid external requests.
  });
}

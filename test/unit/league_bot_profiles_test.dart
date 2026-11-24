import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:recall/core/services/groq_service.dart';
import 'package:recall/features/league/data/league_bot_profiles.dart';

void main() {
  group('LeagueBotFallbackPool & AI Weekly Bot Generation', () {
    tearDown(GroqService.resetClient);

    test('fallback pool matches bot names strictly to their countryCode', () {
      final bots = LeagueBotFallbackPool.generate(
        count: 20,
        rng: Random(20261116),
      );

      expect(bots.length, 20);
      const indonesianOnly = {
        'Raka Pratama',
        'Nadia Putri',
        'Dimas Wijaya',
        'Aulia Rahman',
        'Larasati Dewi',
        'Fajar Nugroho',
      };
      for (final bot in bots) {
        expect(bot.name.isNotEmpty, isTrue);
        if (bot.countryCode != 'ID') {
          expect(indonesianOnly.contains(bot.name), isFalse);
        }
      }
    });

    test('GroqService.generateWeeklyLeagueBots parses valid bots and filters invalid country codes', () async {
      GroqService.client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'bots': [
                      {
                        'name': 'Wei Ming Tan',
                        'countryCode': 'SG',
                        'profession': 'Marine Biologist',
                        'bio': 'Reviewing oceanography cards daily.',
                        'avatarIndex': 5,
                      },
                      {
                        'name': 'Invalid Country Bot',
                        'countryCode': 'ZZ',
                        'profession': 'Astronaut',
                        'bio': 'Testing filter.',
                        'avatarIndex': 2,
                      },
                    ],
                  }),
                },
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final result = await GroqService.generateWeeklyLeagueBots(
        weekKey: '2026-W47',
        allowedCountryCodes: const ['ID', 'SG', 'JP'],
        languageCode: 'en',
        customApiKey: 'gsk_test_key',
      );

      expect(result.length, 1);
      expect(result.first['name'], 'Wei Ming Tan');
      expect(result.first['countryCode'], 'SG');
      expect(result.first['profession'], 'Marine Biologist');
      expect(result.first['avatarIndex'], 5);
    });
  });
}

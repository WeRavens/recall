import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:recall/core/services/feedback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('FeedbackService', () {
    tearDown(FeedbackService.resetClient);

    test('rejects messages shorter than 10 characters', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final res = await FeedbackService.submitFeedback(
        prefs: prefs,
        category: 'bug',
        message: 'short',
        languageCode: 'en',
      );

      expect(res.ok, isFalse);
      expect(res.message, contains('10'));
    });

    test('posts feedback JSON and enforces anti-spam cooldown', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      Map<String, dynamic>? capturedBody;
      FeedbackService.client = MockClient((request) async {
        expect(request.url.path, '/feedback');
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{"ok":true}', 200);
      });

      final first = await FeedbackService.submitFeedback(
        prefs: prefs,
        category: 'feature',
        message: 'Please add dark mode widgets for home screen!',
        contactEmail: 'tester@example.com',
        languageCode: 'en',
      );

      expect(first.ok, isTrue);
      expect(capturedBody?['category'], 'feature');
      expect(capturedBody?['contactEmail'], 'tester@example.com');

      final second = await FeedbackService.submitFeedback(
        prefs: prefs,
        category: 'feature',
        message: 'Sending another message immediately should hit cooldown.',
        languageCode: 'en',
      );

      expect(second.ok, isFalse);
      expect(second.message, contains('wait'));
    });
  });
}

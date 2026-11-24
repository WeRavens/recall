import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:recall/core/localization/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sends user feedback & optional screenshots to the WeRavens Cloudflare Worker
/// (which forwards them directly to the developer's Telegram Bot).
class FeedbackService {
  FeedbackService._();

  static const String developerName = 'WeRavens';
  static const String supportEmail = 'dev.weravens@gmail.com';
  static const String feedbackEndpoint = String.fromEnvironment(
    'RECALL_FEEDBACK_ENDPOINT',
    defaultValue: 'https://recall-ai-proxy.dev-weravens.workers.dev/feedback',
  );

  static const String _lastSentMsKey = 'last_feedback_sent_ms';
  static const int _cooldownSeconds = 180;
  static const int _maxImageBytes = 3500000; // ~3.5 MB safety cap

  static http.Client _client = http.Client();

  @visibleForTesting
  static set client(http.Client mockClient) => _client = mockClient;

  @visibleForTesting
  static void resetClient() => _client = http.Client();

  static Future<({bool ok, String message})> submitFeedback({
    required SharedPreferences prefs,
    required String category,
    required String message,
    String? contactEmail,
    String? imagePath,
    String? userId,
    String? authToken,
    String languageCode = 'id',
  }) async {
    final l10n = AppLocalizations.forCode(languageCode);
    final trimmedMsg = message.trim();
    if (trimmedMsg.length < 10) {
      return (ok: false, message: l10n.tr('sp_fb_msg_short'));
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastSentMs = prefs.getInt(_lastSentMsKey) ?? 0;
    final elapsedSec = ((nowMs - lastSentMs) / 1000).floor();
    if (lastSentMs > 0 && elapsedSec < _cooldownSeconds) {
      final remaining = _cooldownSeconds - elapsedSec;
      return (
        ok: false,
        message: l10n.tr('sp_fb_cooldown', {'sec': remaining}),
      );
    }

    String? imageBase64;
    String? imageFileName;
    if (imagePath != null && imagePath.trim().isNotEmpty) {
      try {
        final file = File(imagePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          if (bytes.isNotEmpty && bytes.length <= _maxImageBytes) {
            imageBase64 = base64Encode(bytes);
            imageFileName = file.uri.pathSegments.isNotEmpty
                ? file.uri.pathSegments.last
                : 'screenshot.jpg';
          }
        }
      } catch (e) {
        debugPrint('[FeedbackService] Failed to read attachment: $e');
      }
    }

    try {
      final uri = Uri.parse(feedbackEndpoint);
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              if (authToken != null && authToken.trim().isNotEmpty)
                'Authorization': 'Bearer ${authToken.trim()}',
            },
            body: jsonEncode({
              'category': category,
              'message': trimmedMsg,
              if (contactEmail != null && contactEmail.trim().isNotEmpty)
                'contactEmail': contactEmail.trim(),
              if (userId != null && userId.trim().isNotEmpty) 'userId': userId,
              'languageCode': languageCode,
              'platform': kIsWeb ? 'web' : Platform.operatingSystem,
              'appVersion': '1.0.0',
              'imageBase64': ?imageBase64,
              'imageFileName': ?imageFileName,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        await prefs.setInt(_lastSentMsKey, nowMs);
        return (ok: true, message: l10n.tr('sp_fb_sent_ok'));
      }

      if (response.statusCode == 503) {
        return (ok: false, message: l10n.tr('sp_fb_not_configured'));
      }

      return (
        ok: false,
        message: l10n.tr('sp_fb_send_failed', {
          'err': 'HTTP ${response.statusCode}',
        }),
      );
    } catch (e) {
      return (
        ok: false,
        message: l10n.tr('sp_fb_send_failed', {'err': '$e'}),
      );
    }
  }
}

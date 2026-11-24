import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Provides local state integrity verification (HMAC-SHA256) and
/// Google Play receipt validation to defend against root XML tampering,
/// Lucky Patcher, and forged billing responses.
class SecurityIntegrityService {
  SecurityIntegrityService._();

  static const String expectedPackageName = 'com.recall.app.recall';
  static const Set<String> validProductIds = {
    'recall_pro_monthly',
    'recall_pro_yearly',
  };

  /// Can be overridden via `--dart-define=RECALL_INTEGRITY_PEPPER=...` in CI/release builds.
  static const String _buildPepper = String.fromEnvironment(
    'RECALL_INTEGRITY_PEPPER',
    defaultValue: 'recall_v1_7f8b3c21_guard_salt_2026',
  );

  /// Optional server endpoint for Google Play Developer API receipt verification.
  static const String iapVerifyEndpoint = String.fromEnvironment(
    'RECALL_IAP_VERIFY_ENDPOINT',
  );

  static String _hmac(String payload) {
    final hmac = Hmac(sha256, utf8.encode(_buildPepper));
    return hmac.convert(utf8.encode(payload)).toString();
  }

  /// Computes a SHA-256 hash of a string (e.g., to audit purchase tokens safely).
  static String sha256Hex(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  /// Signs the daily AI quota count bound to the date string.
  static String signQuota({required String date, required int used}) {
    return _hmac('quota:$date:$used');
  }

  /// Verifies that the stored daily AI quota has not been manually altered.
  static bool verifyQuota({
    required String date,
    required int used,
    required String? signature,
  }) {
    if (signature == null || signature.isEmpty) return false;
    return signature == signQuota(date: date, used: used);
  }

  /// Signs cached Pro status bound to the authenticated Firebase UID.
  static String signPremiumCache({
    required String userId,
    required bool isPremium,
  }) {
    return _hmac('pro:$userId:$isPremium');
  }

  /// Verifies cached Pro status bound to [userId].
  static bool verifyPremiumCache({
    required String userId,
    required bool isPremium,
    required String? signature,
  }) {
    if (userId.isEmpty || signature == null || signature.isEmpty) return false;
    return signature == signPremiumCache(userId: userId, isPremium: isPremium);
  }

  /// Signs the daily rewarded-ad AI quota bonus bound to the date string.
  static String signRewardedAiBonus({
    required String date,
    required int bonus,
  }) {
    return _hmac('ai_reward_bonus:$date:$bonus');
  }

  /// Verifies that the daily rewarded-ad AI quota bonus has not been tampered with.
  static bool verifyRewardedAiBonus({
    required String date,
    required int bonus,
    required String? signature,
  }) {
    if (signature == null || signature.isEmpty) return false;
    return signature == signRewardedAiBonus(date: date, bonus: bonus);
  }

  /// Signs EXP wallet and Streak Freeze inventory together to prevent XML tampering.
  static String signWalletState({
    required int bonusXp,
    required int spentXp,
    required int freezes,
  }) {
    return _hmac('wallet:$bonusXp:$spentXp:$freezes');
  }

  /// Verifies stored EXP wallet and Streak Freeze inventory against its HMAC signature.
  static bool verifyWalletState({
    required int bonusXp,
    required int spentXp,
    required int freezes,
    required String? signature,
  }) {
    if (signature == null || signature.isEmpty) return false;
    return signature ==
        signWalletState(
          bonusXp: bonusXp,
          spentXp: spentXp,
          freezes: freezes,
        );
  }

  /// Validates a Google Play purchase receipt structure against known
  /// Lucky Patcher, Freedom, and billing-emulator forgery patterns.
  static bool isPurchaseReceiptAuthentic({
    required String productId,
    required String source,
    required String serverVerificationData,
    required String localVerificationData,
  }) {
    if (!validProductIds.contains(productId)) {
      return false;
    }

    // Must come from Google Play on Android (or App Store on iOS).
    final normalizedSource = source.trim().toLowerCase();
    if (normalizedSource != 'google_play' && normalizedSource != 'app_store') {
      return false;
    }

    final token = serverVerificationData.trim();
    if (token.length < 24 || token.contains(' ') || token.startsWith('inapp:')) {
      return false;
    }

    if (normalizedSource == 'google_play') {
      try {
        final decoded = jsonDecode(localVerificationData);
        if (decoded is! Map<String, dynamic>) {
          return false;
        }

        final pkg = decoded['packageName'] as String?;
        if (pkg != expectedPackageName) {
          return false;
        }

        final receiptProductId = decoded['productId'] as String?;
        if (receiptProductId != productId) {
          return false;
        }

        // purchaseState 0 == Purchased in Google Play Billing Library
        final purchaseState = decoded['purchaseState'];
        if (purchaseState != null && purchaseState != 0) {
          return false;
        }

        final receiptToken = (decoded['purchaseToken'] as String?)?.trim() ?? '';
        if (receiptToken.isNotEmpty && receiptToken != token) {
          return false;
        }

        // Reject common Lucky Patcher / Freedom forged orderId patterns.
        final orderId = (decoded['orderId'] as String?)?.trim() ?? '';
        if (orderId.isEmpty ||
            orderId.startsWith('12999763169054705758.') ||
            orderId.startsWith('inapp:') ||
            !orderId.startsWith('GPA.')) {
          return false;
        }
      } catch (_) {
        return false;
      }
    }

    return true;
  }
}

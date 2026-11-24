import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:recall/core/services/security_integrity_service.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PremiumService {
  static const String _keyPremiumCache = 'is_premium_user';
  static const String _keyPremiumSig = 'is_premium_sig';
  static const String _keyPremiumExpiry = 'is_premium_expires_ms';
  static const String _keyMaxClockMs = 'premium_max_clock_ms';
  static const String _keyMaxClockSig = 'premium_max_clock_sig';

  static const String monthlyProductId = 'recall_pro_monthly';
  static const String yearlyProductId = 'recall_pro_yearly';

  /// Extra days after the paid period before Pro is considered expired, giving
  /// Google Play time to renew and the app time to re-verify the subscription.
  static const int renewalGraceDays = 3;

  final SharedPreferences _prefs;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  PremiumService(this._prefs);

  /// True when the most recent [checkUserPremiumStatus] call found a Pro
  /// entitlement whose `premium_expires_at` has passed (e.g. a lapsed or
  /// not-yet-reverified subscription).
  bool lastCheckFoundExpiredSubscription = false;

  /// Paid period for a Play subscription product, including the grace window.
  static Duration subscriptionPeriodFor(String productId) {
    final days = productId == yearlyProductId ? 366 : 31;
    return Duration(days: days + renewalGraceDays);
  }

  static String _sigSubject(String userId, int? expiresMs) =>
      expiresMs == null ? userId : '$userId|exp:$expiresMs';

  /// Expiry of the cached Pro entitlement, or null for lifetime entitlements.
  DateTime? getCachedPremiumExpiry() {
    final ms = _prefs.getInt(_keyPremiumExpiry);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Debug-only license codes for local development & testing.
  /// Production builds verify codes exclusively against Cloud Firestore (`license_codes`).
  static const Set<String> _debugRedeemCodes = {
    'RECALLPRO2026',
    'RECALLVIP',
    'EARLYBIRD',
  };

  /// Returns a monotonic wall-clock timestamp so setting the device clock
  /// backwards offline cannot revive an expired subscription cache.
  int _monotonicNowMs(DateTime? now) {
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final storedMs = _prefs.getInt(_keyMaxClockMs);
    final storedSig = _prefs.getString(_keyMaxClockSig);
    var effectiveMs = currentMs;
    if (storedMs != null &&
        SecurityIntegrityService.verifyPremiumCache(
          userId: 'clock:$storedMs',
          isPremium: true,
          signature: storedSig,
        ) &&
        storedMs > effectiveMs) {
      effectiveMs = storedMs;
    }
    if (now == null && (storedMs == null || effectiveMs > storedMs)) {
      _prefs.setInt(_keyMaxClockMs, effectiveMs);
      _prefs.setString(
        _keyMaxClockSig,
        SecurityIntegrityService.signPremiumCache(
          userId: 'clock:$effectiveMs',
          isPremium: true,
        ),
      );
    }
    return effectiveMs;
  }

  /// Reads the locally cached Pro status, rejecting any manually edited XML
  /// flag that lacks a valid HMAC signature bound to [userId].
  bool getCachedPremiumStatus(String? userId, {DateTime? now}) {
    if (userId == null || userId.isEmpty) {
      return false;
    }
    final cached = _prefs.getBool(_keyPremiumCache) ?? false;
    if (!cached) return false;

    final expiresMs = _prefs.getInt(_keyPremiumExpiry);
    final sig = _prefs.getString(_keyPremiumSig);
    final valid = SecurityIntegrityService.verifyPremiumCache(
      userId: _sigSubject(userId, expiresMs),
      isPremium: true,
      signature: sig,
    );
    if (!valid) {
      // Tampered local preference detected: clear forged flag.
      _clearCache();
      return false;
    }
    if (expiresMs != null && _monotonicNowMs(now) > expiresMs) {
      // Offline fallback must not keep a lapsed subscription alive.
      return false;
    }
    return true;
  }

  void _clearCache() {
    _prefs.setBool(_keyPremiumCache, false);
    _prefs.remove(_keyPremiumSig);
    _prefs.remove(_keyPremiumExpiry);
  }

  /// Stores the cached Pro status along with its HMAC integrity signature.
  /// [expiresAt] is null for lifetime entitlements (e.g. lifetime license codes).
  Future<void> setCachedPremiumStatus(
    String? userId,
    bool isPremium, {
    DateTime? expiresAt,
  }) async {
    if (!isPremium || userId == null || userId.isEmpty) {
      await _prefs.setBool(_keyPremiumCache, false);
      await _prefs.remove(_keyPremiumSig);
      await _prefs.remove(_keyPremiumExpiry);
      return;
    }
    final expiresMs = expiresAt?.millisecondsSinceEpoch;
    await _prefs.setBool(_keyPremiumCache, true);
    if (expiresMs == null) {
      await _prefs.remove(_keyPremiumExpiry);
    } else {
      await _prefs.setInt(_keyPremiumExpiry, expiresMs);
    }
    await _prefs.setString(
      _keyPremiumSig,
      SecurityIntegrityService.signPremiumCache(
        userId: _sigSubject(userId, expiresMs),
        isPremium: true,
      ),
    );
  }

  static DateTime? _readExpiry(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    return null;
  }

  /// Check if user has Pro active (and not expired)
  Future<bool> checkUserPremiumStatus(String? userId, {DateTime? now}) async {
    lastCheckFoundExpiredSubscription = false;
    if (userId == null) {
      // Guest users cannot be Pro
      await setCachedPremiumStatus(null, false);
      return false;
    }

    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      final data = doc.data();
      if (doc.exists && data?['is_premium'] == true) {
        final expiresAt = _readExpiry(data?['premium_expires_at']);
        if (expiresAt != null && (now ?? DateTime.now()).isAfter(expiresAt)) {
          lastCheckFoundExpiredSubscription = true;
          await setCachedPremiumStatus(userId, false);
          return false;
        }
        await setCachedPremiumStatus(userId, true, expiresAt: expiresAt);
        return true;
      }
      if (doc.exists && data?['is_premium'] == false) {
        await setCachedPremiumStatus(userId, false);
        return false;
      }
      if (!doc.exists) {
        await setCachedPremiumStatus(userId, false);
        return false;
      }
    } catch (e) {
      debugPrint('[PremiumService] Error checking Firestore: $e');
    }

    // Fallback to integrity-verified local cache if offline
    return getCachedPremiumStatus(userId, now: now);
  }

  /// Delete user's cloud profile document and clear local premium flag
  Future<void> deleteUserCloudData(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).delete();
    } catch (e) {
      debugPrint('[PremiumService] Error deleting Firestore profile: $e');
    }
    await setCachedPremiumStatus(userId, false);
  }

  /// Marks an expired Pro document as `is_premium = false` in Firestore so
  /// cloud state stays consistent once the subscription lapses and cannot be restored.
  Future<void> deactivateExpiredPremium(String userId) async {
    if (userId.isEmpty) return;
    await setCachedPremiumStatus(userId, false);
    try {
      await _firestore.collection('users').doc(userId).set({
        'is_premium': false,
        'expired_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[PremiumService] Error clearing expired Pro in Firestore: $e');
    }
  }

  /// Extracts the authoritative purchase/renewal timestamp from Google Play's
  /// `localVerificationData` JSON (or `transactionDate` fallback).
  static DateTime? extractPurchaseTime({
    required String localVerificationData,
    String? transactionDate,
  }) {
    try {
      final decoded = jsonDecode(localVerificationData);
      if (decoded is Map<String, dynamic>) {
        final rawTime = decoded['purchaseTime'];
        if (rawTime is int && rawTime > 0) {
          return DateTime.fromMillisecondsSinceEpoch(rawTime);
        }
        if (rawTime is String) {
          final parsed = int.tryParse(rawTime);
          if (parsed != null && parsed > 0) {
            return DateTime.fromMillisecondsSinceEpoch(parsed);
          }
        }
      }
    } catch (_) {}

    if (transactionDate != null && transactionDate.trim().isNotEmpty) {
      final ms = int.tryParse(transactionDate.trim());
      if (ms != null && ms > 0) {
        return DateTime.fromMillisecondsSinceEpoch(ms);
      }
      final iso = DateTime.tryParse(transactionDate.trim());
      if (iso != null) return iso;
    }
    return null;
  }

  /// Verifies a Google Play / App Store receipt against forgery patterns and
  /// (when configured) the server verification endpoint before activating Pro.
  ///
  /// Computes subscription expiry from the receipt's own `purchaseTime` (or
  /// server `expiryTimeMillis`), rejecting already-expired receipts so a past
  /// purchase can never grant unlimited or renewed Pro after lapsing.
  Future<bool> verifyAndActivatePlayPurchase({
    required String userId,
    required String userEmail,
    required String productId,
    required String source,
    required String serverVerificationData,
    required String localVerificationData,
    String? transactionDate,
    String? idToken,
    DateTime? now,
  }) async {
    final isAuthentic = SecurityIntegrityService.isPurchaseReceiptAuthentic(
      productId: productId,
      source: source,
      serverVerificationData: serverVerificationData,
      localVerificationData: localVerificationData,
    );
    if (!isAuthentic) {
      debugPrint('[PremiumService] Rejected forged or invalid IAP receipt.');
      return false;
    }

    final currentTime = now ?? DateTime.now();
    DateTime? serverExpiresAt;

    if (SecurityIntegrityService.iapVerifyEndpoint.isNotEmpty) {
      try {
        final response = await http
            .post(
              Uri.parse(SecurityIntegrityService.iapVerifyEndpoint),
              headers: {
                'Content-Type': 'application/json',
                if (idToken != null && idToken.isNotEmpty)
                  'Authorization': 'Bearer $idToken',
              },
              body: jsonEncode({
                'productId': productId,
                'source': source,
                'purchaseToken': serverVerificationData,
                'receiptData': localVerificationData,
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          debugPrint(
            '[PremiumService] Server IAP verification failed: ${response.statusCode}',
          );
          return false;
        }
        try {
          final body = jsonDecode(response.body);
          if (body is Map<String, dynamic>) {
            final expiryMs = body['expiryTimeMillis'];
            final parsedMs = expiryMs is int
                ? expiryMs
                : int.tryParse('${expiryMs ?? ''}');
            if (parsedMs != null && parsedMs > 0) {
              serverExpiresAt = DateTime.fromMillisecondsSinceEpoch(parsedMs);
            }
          }
        } catch (_) {}
      } catch (e) {
        debugPrint('[PremiumService] Server IAP verification error: $e');
        return false;
      }
    }

    final purchaseTime = extractPurchaseTime(
      localVerificationData: localVerificationData,
      transactionDate: transactionDate,
    );
    final computedExpiresAt =
        serverExpiresAt ??
        (purchaseTime ?? currentTime).add(subscriptionPeriodFor(productId));

    if (!computedExpiresAt.isAfter(currentTime)) {
      debugPrint(
        '[PremiumService] Rejected expired subscription receipt ($computedExpiresAt).',
      );
      return false;
    }

    final tokenHash = SecurityIntegrityService.sha256Hex(
      serverVerificationData.trim(),
    );
    return activatePremiumForUser(
      userId: userId,
      userEmail: userEmail,
      method: 'google_play:$productId',
      purchaseTokenHash: tokenHash,
      expiresAt: computedExpiresAt,
    );
  }

  /// Silently re-verifies an active Google Play subscription (auto-renewal)
  /// after the stored entitlement expired. Returns true when Pro was renewed.
  Future<bool> tryRestoreActiveSubscription({
    required String userId,
    required String userEmail,
    String? idToken,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    StreamSubscription<List<PurchaseDetails>>? sub;
    try {
      final iap = InAppPurchase.instance;
      if (!await iap.isAvailable()) return false;

      final completer = Completer<bool>();
      sub = iap.purchaseStream.listen((purchases) async {
        for (final purchase in purchases) {
          if (purchase.status != PurchaseStatus.restored &&
              purchase.status != PurchaseStatus.purchased) {
            continue;
          }
          if (purchase.productID != monthlyProductId &&
              purchase.productID != yearlyProductId) {
            continue;
          }
          final ok = await verifyAndActivatePlayPurchase(
            userId: userId,
            userEmail: userEmail,
            productId: purchase.productID,
            source: purchase.verificationData.source,
            serverVerificationData:
                purchase.verificationData.serverVerificationData,
            localVerificationData:
                purchase.verificationData.localVerificationData,
            transactionDate: purchase.transactionDate,
            idToken: idToken,
          );
          if (purchase.pendingCompletePurchase) {
            try {
              await iap.completePurchase(purchase);
            } catch (_) {}
          }
          if (ok && !completer.isCompleted) completer.complete(true);
        }
      }, onError: (_) {});

      await iap.restorePurchases();
      return await completer.future.timeout(timeout, onTimeout: () => false);
    } catch (e) {
      debugPrint('[PremiumService] Subscription restore failed: $e');
      return false;
    } finally {
      await sub?.cancel();
    }
  }

  /// Activate Pro for a registered user in Cloud Firestore.
  /// [expiresAt] null means a lifetime entitlement.
  Future<bool> activatePremiumForUser({
    required String userId,
    required String userEmail,
    required String method, // 'redeem_code' or 'google_play'
    String? purchaseTokenHash,
    String? licenseCode,
    DateTime? expiresAt,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).set({
        'is_premium': true,
        'email': userEmail,
        'premium_method': method,
        'purchase_token_hash': ?purchaseTokenHash,
        'license_code': ?licenseCode,
        'premium_expires_at':
            expiresAt == null ? null : Timestamp.fromDate(expiresAt),
        'upgraded_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await setCachedPremiumStatus(userId, true, expiresAt: expiresAt);
      return true;
    } catch (e) {
      debugPrint('[PremiumService] Error activating Pro in Firestore: $e');
      rethrow;
    }
  }

  /// Redeem license code via Cloud Firestore verification first (debug fallback only in kDebugMode).
  ///
  /// License documents (`license_codes/{CODE}`) support:
  /// - `active` (bool, default true)
  /// - `single_use` (bool, default false)
  /// - `duration_days` (int, optional; omitted = lifetime Pro)
  Future<bool> redeemCode({
    required String code,
    required String userId,
    required String userEmail,
  }) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) return false;

    try {
      final codeRef = _firestore.collection('license_codes').doc(cleanCode);
      final codeDoc = await codeRef.get();
      if (codeDoc.exists) {
        final data = codeDoc.data();
        final isActive = data?['active'] != false;
        final redeemedBy = data?['redeemed_by'] as String?;
        final isSingleUse = data?['single_use'] == true;
        if (!isActive || (isSingleUse && redeemedBy != null && redeemedBy != userId)) {
          return false;
        }
        // Claim single-use codes BEFORE granting Pro so two accounts cannot
        // race on the same code (Firestore rules only allow claiming when
        // `redeemed_by` is still empty).
        if (isSingleUse && redeemedBy == null) {
          await codeRef.set({
            'redeemed_by': userId,
            'redeemed_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        final durationDays = (data?['duration_days'] as num?)?.toInt();
        await activatePremiumForUser(
          userId: userId,
          userEmail: userEmail,
          method: 'redeem_code:$cleanCode',
          licenseCode: cleanCode,
          expiresAt: (durationDays != null && durationDays > 0)
              ? DateTime.now().add(Duration(days: durationDays))
              : null,
        );
        return true;
      }
    } catch (e) {
      debugPrint('[PremiumService] Error verifying license code in Firestore: $e');
    }

    if (kDebugMode && _debugRedeemCodes.contains(cleanCode)) {
      return await activatePremiumForUser(
        userId: userId,
        userEmail: userEmail,
        method: 'redeem_code:$cleanCode',
      );
    }

    return false;
  }

  /// Persists today's AI usage and rewarded ad bonus to the user's Firestore doc
  /// so clearing app data or switching devices does not reset or bypass quota.
  Future<void> syncAiQuotaToCloud({
    required String userId,
    required String date,
    required int used,
    required int bonus,
  }) async {
    if (userId.isEmpty) return;
    try {
      await _firestore.collection('users').doc(userId).set({
        'ai_quota_date': date,
        'ai_quota_used': used.clamp(0, 999999),
        'ai_bonus_date': date,
        'ai_bonus_amount': bonus.clamp(
          0,
          SettingsRepository.maxRewardedAiBonusPerDay,
        ),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[PremiumService] Error syncing AI quota to Firestore: $e');
    }
  }

  /// Restores today's AI usage and rewarded ad bonus from Firestore and merges
  /// with local state for [userId].
  Future<void> restoreAndSyncAiQuota({
    required String userId,
    required SettingsRepository settingsRepo,
    DateTime? now,
  }) async {
    if (userId.isEmpty) return;
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      final data = doc.data();
      final quotaDate = (data?['ai_quota_date'] as String?) ?? '';
      final cloudUsed = (data?['ai_quota_used'] as num?)?.toInt() ?? 0;
      final bonusDate = (data?['ai_bonus_date'] as String?) ?? '';
      final cloudBonus = (data?['ai_bonus_amount'] as num?)?.toInt() ?? 0;

      final merged = await settingsRepo.mergeCloudAiQuota(
        quotaDate: quotaDate,
        cloudUsed: cloudUsed,
        bonusDate: bonusDate,
        cloudBonus: cloudBonus,
        now: now,
      );

      if (merged.needsCloudPush) {
        await syncAiQuotaToCloud(
          userId: userId,
          date: merged.date,
          used: merged.used,
          bonus: merged.bonus,
        );
      }
    } catch (e) {
      debugPrint('[PremiumService] Error restoring AI quota from Firestore: $e');
    }
  }
}

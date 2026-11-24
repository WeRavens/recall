import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/theme/app_colors.dart';

/// Rewarded ad handler: loads a real AdMob RewardedAd on mobile when configured,
/// and falls back cleanly to the built-in non-skippable modal when offline,
/// on desktop/tests, or if no production ad fills.
class RewardedAdDialog extends StatefulWidget {
  final int durationSeconds;
  final int rewardQuotaAmount;

  static const String _configuredAdUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_AD_UNIT_ID',
  );
  static const String _androidProdRewardedUnitId =
      'ca-app-pub-6926643035666549/5276606233';
  static const String _androidTestRewardedUnitId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _iosTestRewardedUnitId =
      'ca-app-pub-3940256099942544/1712485313';

  const RewardedAdDialog({
    super.key,
    this.durationSeconds = 15,
    this.rewardQuotaAmount = 5,
  });

  static String? _resolveAdUnitId() {
    if (_configuredAdUnitId.trim().isNotEmpty) {
      return _configuredAdUnitId.trim();
    }
    if (kReleaseMode) {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return _androidProdRewardedUnitId;
      }
      return null;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _androidTestRewardedUnitId;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosTestRewardedUnitId;
    }
    return null;
  }

  static Future<bool?> _tryShowAdMobRewarded(BuildContext context) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return null;
    }
    final adUnitId = _resolveAdUnitId();
    if (adUnitId == null) return null;

    final loadCompleter = Completer<RewardedAd?>();
    if (context.mounted) {
      final l10n = AppLocalizations.of(context);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: 14),
                Expanded(child: Text(l10n.tr('sp_ad_loading'))),
              ],
            ),
          ),
        ),
      );
    }

    try {
      await RewardedAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (!loadCompleter.isCompleted) loadCompleter.complete(ad);
          },
          onAdFailedToLoad: (error) {
            debugPrint('[AdMob] Failed to load rewarded ad: $error');
            if (!loadCompleter.isCompleted) loadCompleter.complete(null);
          },
        ),
      );
    } catch (e) {
      debugPrint('[AdMob] RewardedAd.load exception: $e');
      if (!loadCompleter.isCompleted) loadCompleter.complete(null);
    }

    final ad = await loadCompleter.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => null,
    );

    if (context.mounted && Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (ad == null) return null;

    final showCompleter = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!showCompleter.isCompleted) showCompleter.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('[AdMob] Failed to show rewarded ad: $error');
        ad.dispose();
        if (!showCompleter.isCompleted) showCompleter.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (_, _) {
        earned = true;
      },
    );
    return showCompleter.future;
  }

  static Future<bool> show(
    BuildContext context, {
    int durationSeconds = 15,
    int rewardQuotaAmount = 5,
  }) async {
    final adMobResult = await _tryShowAdMobRewarded(context);
    if (adMobResult != null) {
      return adMobResult;
    }
    if (!context.mounted) return false;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RewardedAdDialog(
        durationSeconds: durationSeconds,
        rewardQuotaAmount: rewardQuotaAmount,
      ),
    );
    return result ?? false;
  }

  @override
  State<RewardedAdDialog> createState() => _RewardedAdDialogState();
}

class _RewardedAdDialogState extends State<RewardedAdDialog> {
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationSeconds.clamp(1, 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final total = widget.durationSeconds.clamp(1, 60);
    final progress = (total - _remainingSeconds) / total;
    final canFinish = _remainingSeconds <= 0;

    return PopScope(
      canPop: canFinish,
      child: AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurfaceElevated : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.tactileOrange.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.play_circle_fill_rounded,
                color: AppColors.tactileOrange,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.tr('sp_ad_dialog_title', {
                  'n': widget.rewardQuotaAmount,
                }),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.accent.withValues(alpha: 0.14),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('💎', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.tr('sp_ad_promo_title'),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('sp_ad_promo_body'),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: isDark
                    ? AppColors.darkBorder
                    : AppColors.lightBorder,
                valueColor: AlwaysStoppedAnimation<Color>(
                  canFinish ? AppColors.primary : AppColors.tactileOrange,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              canFinish
                  ? l10n.tr('sp_ad_done_hint', {
                      'n': widget.rewardQuotaAmount,
                    })
                  : l10n.tr('sp_ad_wait_hint', {
                      'sec': _remainingSeconds,
                      'n': widget.rewardQuotaAmount,
                    }),
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canFinish ? () => Navigator.pop(context, true) : null,
              icon: Icon(
                canFinish
                    ? Icons.lock_open_rounded
                    : Icons.hourglass_bottom_rounded,
                size: 18,
              ),
              label: Text(
                canFinish
                    ? l10n.tr('sp_ad_claim_btn', {
                        'n': widget.rewardQuotaAmount,
                      })
                    : l10n.tr('sp_ad_running_btn', {
                        'sec': _remainingSeconds,
                      }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

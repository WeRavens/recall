import 'dart:async';
import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/settings/data/settings_repository.dart';

/// Reusable card displaying current Streak Freezes, available EXP, and 500 XP exchange button.
class StreakFreezeBannerCard extends ConsumerStatefulWidget {
  final VoidCallback? onUpdated;

  const StreakFreezeBannerCard({super.key, this.onUpdated});

  @override
  ConsumerState<StreakFreezeBannerCard> createState() =>
      _StreakFreezeBannerCardState();
}

class _StreakFreezeBannerCardState
    extends ConsumerState<StreakFreezeBannerCard> {
  int? _localFreezes;
  int? _localXp;
  bool _isBuying = false;
  String? _standbyNoticeMessage;
  bool _standbyNoticeOk = false;
  Timer? _standbyNoticeTimer;

  @override
  void initState() {
    super.initState();
    _syncFromRepo();
  }

  @override
  void dispose() {
    _standbyNoticeTimer?.cancel();
    super.dispose();
  }

  void _showStandbyNotice(String message, {required bool ok}) {
    _standbyNoticeTimer?.cancel();
    setState(() {
      _standbyNoticeMessage = message;
      _standbyNoticeOk = ok;
    });
    _standbyNoticeTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _standbyNoticeMessage = null);
      }
    });
  }

  Future<void> _syncFromRepo() async {
    final repo = ref.read(settingsRepositoryProvider);
    final xp = await repo.getAvailableXp();
    if (!mounted) return;
    setState(() {
      _localFreezes = repo.getStreakFreezes();
      _localXp = xp;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final statsData = ref.watch(statisticsProvider).asData?.value;
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );

    final streakFreezes =
        _localFreezes ??
        statsData?.streakFreezesAvailable ??
        settingsRepo.getStreakFreezes();
    final liveXp = statsData?.availableXp ?? _localXp ?? 0;
    final frozenDatesCount = settingsRepo.getFrozenDates().length;
    final isFull = streakFreezes >= SettingsRepository.maxStreakFreezes;

    return TactileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1CB0F6).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF1CB0F6).withValues(alpha: 0.4),
                  ),
                ),
                child: const Text('🧊', style: TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isPremium
                              ? l10n.tr('pro_sf_unlimited_title')
                              : l10n.tr('sf_ready', {
                                  'avail': streakFreezes,
                                  'max': SettingsRepository.maxStreakFreezes,
                                }),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1CB0F6),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tactileYellow.withValues(
                              alpha: 0.18,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.tactileYellow.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          child: Text(
                            '⭐ $liveXp XP',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.tactileOrange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isPremium
                          ? l10n.tr('pro_sf_unlimited_desc')
                          : (frozenDatesCount > 0
                                ? l10n.tr('sf_desc_saved', {
                                    'n': frozenDatesCount,
                                  })
                                : l10n.tr('sf_desc_default')),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!isPremium) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: TactileButton.blue(
                height: 42,
                isCompact: true,
                icon: Icons.ac_unit_rounded,
                text: isFull
                    ? l10n.tr('sf_full_btn', {
                        'max': SettingsRepository.maxStreakFreezes,
                      })
                    : l10n.tr('sf_buy_btn', {
                        'cost': SettingsRepository.streakFreezeXpCost,
                      }),
                onPressed: (isFull || _isBuying)
                    ? null
                    : () async {
                        setState(() => _isBuying = true);
                        HapticFeedback.mediumImpact();
                        final res = await settingsRepo.buyStreakFreezeWithXp();
                        await OsIntegrationService.instance.playSoundEffect(
                          res.ok ? 'correct' : 'wrong',
                        );
                        ref.invalidate(statisticsProvider);
                        if (!mounted) return;
                        setState(() {
                          _isBuying = false;
                          _localFreezes = res.freezes;
                          _localXp = res.remainingXp;
                        });
                        widget.onUpdated?.call();
                        final buyL10n = AppLocalizations.forCode(
                          ref.read(appLocaleProvider).languageCode,
                        );
                        final String noticeMsg;
                        if (res.ok) {
                          noticeMsg = buyL10n.tr('sp_sf_buy_success', {
                            'cost': SettingsRepository.streakFreezeXpCost,
                          });
                        } else if (res.freezes >=
                            SettingsRepository.maxStreakFreezes) {
                          noticeMsg = buyL10n.tr('sp_sf_buy_full', {
                            'max': SettingsRepository.maxStreakFreezes,
                          });
                        } else {
                          noticeMsg = buyL10n.tr('sp_sf_buy_not_enough_xp', {
                            'cost': SettingsRepository.streakFreezeXpCost,
                            'xp': res.remainingXp,
                          });
                        }
                        _showStandbyNotice(noticeMsg, ok: res.ok);
                      },
              ),
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _standbyNoticeMessage == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: (_standbyNoticeOk
                                ? AppColors.primary
                                : AppColors.tactileOrange)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (_standbyNoticeOk
                                  ? AppColors.primary
                                  : AppColors.tactileOrange)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _standbyNoticeOk
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            size: 16,
                            color: _standbyNoticeOk
                                ? AppColors.primary
                                : AppColors.tactileOrange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _standbyNoticeMessage!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _standbyNoticeOk
                                    ? AppColors.primary
                                    : AppColors.tactileOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet presenting Streak Freeze management outside of System Settings.
class StreakFreezeSheet {
  static Future<void> show(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final l10n = AppLocalizations.forCode(
            ref.watch(appLocaleProvider).languageCode,
          );
          final isPremium = ref.watch(isPremiumProvider);
          final frozenDates =
              ref.watch(settingsRepositoryProvider).getFrozenDates().toList()
                ..sort((a, b) => b.compareTo(a));
          final recentFrozen = frozenDates.take(6).toList();

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('🧊', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('profile_streak_wallet_section'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              l10n.tr('sp_sf_sheet_sub'),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const StreakFreezeBannerCard(),
                  if (!isPremium) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.lightSurfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('sp_sf_how_it_works_title'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.tr('sp_sf_how_it_works_body', {
                              'max': SettingsRepository.maxStreakFreezes,
                            }),
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.45,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (recentFrozen.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.tr('sp_sf_history_title'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: recentFrozen
                          .map(
                            (date) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF1CB0F6,
                                ).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(
                                    0xFF1CB0F6,
                                  ).withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                '❄️ $date',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1CB0F6),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

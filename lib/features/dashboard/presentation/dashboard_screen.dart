import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/core/widgets/rewarded_ad_dialog.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:recall/features/decks/presentation/deck_editor_dialog.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';
import 'package:recall/features/onboarding/data/starter_deck_service.dart';
import 'package:recall/features/onboarding/presentation/app_tutorial_sheet.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/settings/presentation/premium_upgrade_dialog.dart';
import 'package:recall/features/settings/presentation/streak_freeze_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decksAsync = ref.watch(decksStreamProvider);
    final statsAsync = ref.watch(statisticsProvider);
    final dailyGoal = ref.watch(dailyGoalProvider);
    final isPremium = ref.watch(isPremiumProvider);
    ref.watch(visualThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTwilight = isDark && AppColors.isTwilight;
    final isCompact = ResponsiveLayout.isCompactPhone(context);
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );

    String dateFormatted;
    try {
      dateFormatted = DateFormat(
        'EEE, d MMM',
        l10n.languageCode == 'id' ? 'id_ID' : l10n.languageCode,
      ).format(DateTime.now());
    } catch (_) {
      dateFormatted = DateFormat('EEE, d MMM').format(DateTime.now());
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: isCompact ? 12 : 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Recall',
                    style: TextStyle(
                      fontSize: isCompact ? 22 : 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                      color: isDark ? Colors.white : const Color(0xFF132A1E),
                    ),
                  ),
                  if (isPremium) ...[
                    SizedBox(width: isCompact ? 6 : 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        PremiumUpgradeDialog.show(context);
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompact ? 7 : 8.5,
                          vertical: isCompact ? 2.5 : 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF00F5A0),
                              Color(0xFF00D9F5),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(
                              alpha: isDark ? 0.55 : 0.75,
                            ),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(
                                alpha: isDark ? 0.45 : 0.32,
                              ),
                              blurRadius: 10,
                              spreadRadius: 0.5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              size: isCompact ? 11.5 : 13,
                              color: const Color(0xFF041E15),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              l10n.tr('common_pro'),
                              style: TextStyle(
                                fontSize: isCompact ? 9.5 : 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.9,
                                color: const Color(0xFF041E15),
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                AppColors.activePalette == 'nature'
                    ? l10n.tr('dash_tagline')
                    : dateFormatted,
                maxLines: 1,
                style: TextStyle(
                  fontSize: isCompact ? 11 : 12,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Streak pill with flame glow (Bahasa Indonesia: Hari)
          statsAsync.when(
            data: (stats) => GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                StreakFreezeSheet.show(context);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 11),
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 8 : 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.tactileOrange.withValues(alpha: 0.15),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 4),
                    Text(
                      l10n.tr('common_days_count', {'n': stats.currentStreak}),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: isCompact ? 11 : 12,
                        color: isDark
                            ? Colors.white
                            : const Color(0xFF132A1E),
                      ),
                    ),
                    if (stats.hasUnlimitedStreakFreeze) ...[
                      const SizedBox(width: 5),
                      const Text('🧊∞', style: TextStyle(fontSize: 11)),
                    ] else if (stats.streakFreezesAvailable > 0) ...[
                      const SizedBox(width: 5),
                      Text(
                        '🧊${stats.streakFreezesAvailable}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(width: 2),

          Builder(
            builder: (ctx) {
              final targetKeys = ref.watch(tutorialTargetKeysProvider);
              final tutActive = ref.watch(interactiveTutorialProvider).isActive;
              var showDot = false;
              try {
                showDot =
                    !tutActive &&
                    !ref
                        .read(settingsRepositoryProvider)
                        .isInteractiveTutorialCompleted();
              } catch (_) {}
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    key: targetKeys.dashboardHelpKey,
                    tooltip: l10n.tutorialTitle,
                    visualDensity: isCompact
                        ? VisualDensity.compact
                        : VisualDensity.standard,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      AppTutorialSheet.show(context);
                    },
                    icon: const Icon(Icons.help_outline_rounded, size: 22),
                  ),
                  if (showDot)
                    Positioned(
                      right: 10,
                      top: 12,
                      child: IgnorePointer(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // Kotak Masuk (Inbox) shortcut
          Consumer(
            builder: (ctx, ref, _) {
              final unread = ref.watch(inboxUnreadCountProvider);
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    tooltip: l10n.inboxTooltip,
                    visualDensity: isCompact
                        ? VisualDensity.compact
                        : VisualDensity.standard,
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await context.push('/inbox');
                      ref.read(inboxUnreadCountProvider.notifier).refresh();
                    },
                    icon: const Icon(Icons.mail_outline_rounded, size: 22),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 10,
                      top: 12,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // User Profile Avatar shortcut (navigasi ke tab Profil)
          Builder(
            builder: (ctx) {
              final authUser = ref.watch(authStateProvider).asData?.value;
              final avatarIdx = ref.watch(profileAvatarIndexProvider);
              final persona = ProfilePersonas.byIndex(avatarIdx);

              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.go('/profile');
                },
                child: Container(
                  margin: EdgeInsets.only(right: isCompact ? 12 : 18),
                  padding: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: authUser != null
                          ? AppColors.primary
                          : persona.primaryColor.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                  ),
                  child: ProfilePersonaAvatar(
                    avatarIndex: avatarIdx,
                    radius: isCompact ? 15.5 : 17,
                    showEmojiBadge: false,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: AppColors.activePalette == 'nature'
          ? null
          : decksAsync.maybeWhen(
              data: (deckList) =>
                  _buildSpeedDialFab(context, ref, deckList, isDark),
              orElse: () => null,
            ),
      body: decksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(l10n.tr('common_error_with_msg', {'err': '$err'})),
        ),
        data: (deckList) {
          final activeDecks = deckList
              .where((item) => !item.deck.isArchived)
              .toList();
          activeDecks.sort((a, b) {
            final dueComp = b.dueCards.compareTo(a.dueCards);
            if (dueComp != 0) return dueComp;
            return b.deck.updatedAt.compareTo(a.deck.updatedAt);
          });
          final totalDue = activeDecks.fold<int>(
            0,
            (sum, item) => sum + item.dueCards,
          );

          if (activeDecks.isEmpty) {
            return _buildEmptyState(context, ref);
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(decksStreamProvider);
              ref.invalidate(statisticsProvider);
            },
            child: ResponsiveCenter(
              child: ListView(
                padding: ResponsiveLayout.pagePadding(
                  context,
                  top: 8,
                  bottom: 8,
                ),
                children: [
                // 1. Greeting Header Banner (21:9 mobile, 3:1 wide landscape/tablet)
                LayoutBuilder(
                  builder: (context, outerConstraints) {
                    final useWideBanner = outerConstraints.maxWidth >= 500;
                    final bannerHeight = useWideBanner
                        ? (outerConstraints.maxWidth / 3.0)
                        : (outerConstraints.maxWidth * (9 / 21)).clamp(
                            125.0,
                            215.0,
                          );
                    final bannerAsset = useWideBanner
                        ? (isTwilight
                              ? 'image/banner/banner-sore-lebar.webp'
                              : (isDark
                                    ? 'image/banner/banner-malam-lebar.webp'
                                    : 'image/banner/banner-pagi-lebar.webp'))
                        : (isTwilight
                              ? 'image/banner/banner-sore.webp'
                              : (isDark
                                    ? 'image/banner/banner-malam.webp'
                                    : 'image/banner/banner-terang.webp'));
                    return SizedBox(
                      width: double.infinity,
                      height: bannerHeight,
                      child: Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage(bannerAsset),
                        fit: BoxFit.cover,
                      ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : (AppColors.activePalette == 'nature'
                                ? const Color(0xFFD4EBE1)
                                : AppColors.lightBorder),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: isDark
                              ? 0.12
                              : (AppColors.activePalette == 'nature'
                                    ? 0.08
                                    : 0.05),
                        ),
                        offset: const Offset(0, 4),
                        blurRadius: 18,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.25 : 0.03,
                        ),
                        offset: const Offset(0, 4),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              stops: const [0, 0.58, 1],
                              colors: isTwilight
                                  ? [
                                      const Color(
                                        0xFF1E142D,
                                      ).withValues(alpha: 0.52),
                                      const Color(
                                        0xFF1E142D,
                                      ).withValues(alpha: 0.22),
                                      Colors.transparent,
                                    ]
                                  : (isDark
                                        ? [
                                            Colors.black.withValues(
                                              alpha: 0.42,
                                            ),
                                            Colors.black.withValues(
                                              alpha: 0.18,
                                            ),
                                            Colors.transparent,
                                          ]
                                        : [
                                            const Color(
                                              0xFF0A3A6E,
                                            ).withValues(alpha: 0.38),
                                            const Color(
                                              0xFF0A3A6E,
                                            ).withValues(alpha: 0.14),
                                            Colors.transparent,
                                          ]),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompact ? 14 : 18,
                            vertical: isCompact ? 8 : 12,
                          ),
                          child: LayoutBuilder(
                              builder: (bannerContext, bannerConstraints) {
                              final rightSpacer = useWideBanner
                                  ? (bannerConstraints.maxWidth * 0.34).clamp(
                                      150.0,
                                      250.0,
                                    )
                                  : (bannerConstraints.maxWidth * 0.42).clamp(
                                      118.0,
                                      195.0,
                                    );
                              return Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                l10n.greetingTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: isCompact
                                                      ? 15.5
                                                      : 18,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                  letterSpacing: -0.3,
                                                  shadows: isDark
                                                      ? null
                                                      : const [
                                                          Shadow(
                                                            color: Color(
                                                              0x6B062448,
                                                            ),
                                                            offset: Offset(
                                                              0,
                                                              1.5,
                                                            ),
                                                            blurRadius: 6,
                                                          ),
                                                        ],
                                                ),
                                              ),
                                            ),
                                            if (AppColors.activePalette ==
                                                'nature') ...[
                                              const SizedBox(width: 4),
                                              const Text(
                                                '👋',
                                                style: TextStyle(fontSize: 15),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          l10n.greetingSubtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: isCompact ? 11 : 12,
                                            height: 1.3,
                                            color: isDark
                                                ? AppColors.darkTextSecondary
                                                : Colors.white.withValues(
                                                    alpha: 0.94,
                                                  ),
                                            fontWeight: isDark
                                                ? FontWeight.w500
                                                : FontWeight.w600,
                                            shadows: isDark
                                                ? null
                                                : const [
                                                    Shadow(
                                                      color: Color(0x66062448),
                                                      offset: Offset(0, 1),
                                                      blurRadius: 5,
                                                    ),
                                                  ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: rightSpacer),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // 2. TARGET HARI INI Hero Bento Card (Logika Progres Target Harian Murni)
                Builder(
                  builder: (context) {
                    final stats = statsAsync.value;
                    final totalCards = stats?.totalActiveCards ?? 0;
                    final effectiveGoal =
                        (totalCards > 0 && totalCards < dailyGoal)
                        ? totalCards
                        : dailyGoal;
                    final reviewedCount = stats?.reviewedTodayCount ?? 0;

                    // Progress lingkaran MURNI untuk Pencapaian Target Harian
                    final double progress;
                    if (effectiveGoal > 0) {
                      progress = (reviewedCount / effectiveGoal).clamp(
                        0.0,
                        1.0,
                      );
                    } else if (totalCards == 0) {
                      progress = 1.0;
                    } else {
                      progress = 0.0;
                    }

                    final isTargetAchieved =
                        progress >= 1.0 &&
                        (reviewedCount >= effectiveGoal || effectiveGoal == 0);

                    final ringSize = isCompact ? 80.0 : 96.0;

                    return Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isDark
                              ? AppColors.primary.withValues(alpha: 0.35)
                              : (AppColors.activePalette == 'nature'
                                    ? const Color(0xFFE2F0EA)
                                    : AppColors.primary.withValues(alpha: 0.4)),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(
                              alpha: isDark
                                  ? 0.12
                                  : (AppColors.activePalette == 'nature'
                                        ? 0.05
                                        : 0.08),
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 10 : 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          // Left: Circular Progress Ring (Murni Progres Target Harian)
                          SizedBox(
                            width: isCompact ? 96 : 116,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                              SizedBox(
                                width: ringSize,
                                height: ringSize,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Custom Neon Glow Painted Ring dengan animasi smooth sweep
                                    SizedBox(
                                      width: ringSize,
                                      height: ringSize,
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween<double>(
                                          begin: 0.0,
                                          end: progress,
                                        ),
                                        duration: const Duration(
                                          milliseconds: 1000,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        builder: (context, animatedProgress, _) {
                                          return CustomPaint(
                                            painter: _GlowingProgressPainter(
                                              progress: animatedProgress,
                                              trackColor: isDark
                                                  ? AppColors
                                                        .darkSurfaceElevated
                                                  : (AppColors.activePalette ==
                                                            'nature'
                                                        ? const Color(
                                                            0xFFE8F4EE,
                                                          )
                                                        : const Color(
                                                            0xFFE2EDF4,
                                                          )),
                                              startColor: const Color(
                                                0xFF22C55E,
                                              ),
                                              endColor: const Color(0xFF10B981),
                                              strokeWidth: 8.5,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isTargetAchieved) ...[
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 34,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            l10n.doneBadge,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: isDark
                                                  ? const Color(0xFF8E9BAE)
                                                  : AppColors
                                                        .lightTextSecondary,
                                              letterSpacing: 1.2,
                                            ),
                                          ),
                                        ] else ...[
                                          Text(
                                            '${(progress * 100).toInt()}%',
                                            style: TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w900,
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF132A1E),
                                              height: 1.0,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            AppColors.activePalette == 'nature'
                                                ? l10n.tr('dash_daily_target')
                                                : l10n.tr('dash_target_upper'),
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                              color: isDark
                                                  ? const Color(0xFF8E9BAE)
                                                  : (AppColors.activePalette ==
                                                            'nature'
                                                        ? const Color(
                                                            0xFF527564,
                                                          )
                                                        : AppColors
                                                              .lightTextSecondary),
                                              letterSpacing:
                                                  AppColors.activePalette ==
                                                      'nature'
                                                  ? 0.3
                                                  : 1.2,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Keterangan kartu jatuh tempo tersisa / status kartu
                              Container(
                                padding: AppColors.activePalette == 'nature'
                                    ? const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      )
                                    : EdgeInsets.zero,
                                decoration: AppColors.activePalette == 'nature'
                                    ? BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkSurfaceElevated
                                            : const Color(0xFFE8F8F0),
                                        borderRadius: BorderRadius.circular(12),
                                      )
                                    : null,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (AppColors.activePalette ==
                                        'nature') ...[
                                      Icon(
                                        Icons.track_changes_rounded,
                                        size: 13,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Flexible(
                                      child: Text(
                                        totalCards == 0
                                            ? l10n.tr('dash_no_cards_yet')
                                            : (totalDue > 0
                                                  ? '$totalDue ${l10n.cardsDueSuffix}'
                                                  : l10n.tr(
                                                      'dash_all_reviews_done',
                                                    )),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? const Color(0xFF8E9BAE)
                                              : (AppColors.activePalette ==
                                                        'nature'
                                                    ? const Color(0xFF16A34A)
                                                    : AppColors
                                                          .lightTextSecondary),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          ),

                          SizedBox(width: isCompact ? 10 : 14),

                          // Right: TARGET HARI INI Header + horizontal line + 3-column stats
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (AppColors.activePalette ==
                                        'nature') ...[
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Expanded(
                                      child: Text(
                                        AppColors.activePalette == 'nature'
                                            ? l10n.tr('dash_daily_target')
                                            : l10n.tr(
                                                'dash_target_today_upper',
                                              ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing:
                                              AppColors.activePalette ==
                                                  'nature'
                                              ? 0.2
                                              : 1.3,
                                          color: isDark
                                              ? const Color(0xFF8E9BAE)
                                              : (AppColors.activePalette ==
                                                        'nature'
                                                    ? const Color(0xFF132A1E)
                                                    : AppColors
                                                          .lightTextSecondary),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Consumer(
                                      builder: (ctx, ref, _) {
                                        ref.watch(aiQuotaRevisionProvider);
                                        final int remaining;
                                        final int total;
                                        try {
                                          final isPro = ref.watch(
                                            isPremiumProvider,
                                          );
                                          final settingsRepo = ref.read(
                                            settingsRepositoryProvider,
                                          );
                                          remaining = settingsRepo
                                              .getRemainingAiQuota(
                                                isPremium: isPro,
                                              );
                                          total = settingsRepo
                                              .getEffectiveDailyAiLimit(
                                                isPremium: isPro,
                                              );
                                        } catch (_) {
                                          return const SizedBox.shrink();
                                        }
                                        final hasQuota = remaining > 0;
                                        final pillColor = hasQuota
                                            ? AppColors.primary
                                            : AppColors.tactileOrange;
                                        return GestureDetector(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            _showAiQuotaPromoDialog(ctx, ref);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: pillColor.withValues(
                                                alpha: 0.13,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: pillColor.withValues(
                                                  alpha: 0.35,
                                                ),
                                                width: 0.9,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: 11.5,
                                                  color: pillColor,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  'AI $remaining/$total',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: pillColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  height: 1,
                                  color: isDark
                                      ? const Color(0xFF1E2E36)
                                      : (AppColors.activePalette == 'nature'
                                            ? const Color(0xFFEAF4EE)
                                            : const Color(0xFFE2E8F0)),
                                ),
                                const SizedBox(height: 8),
                                IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _buildBentoStatColumn(
                                          l10n.todayLabel,
                                          '$reviewedCount',
                                          '/$effectiveGoal',
                                          isDark,
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        color: isDark
                                            ? const Color(0xFF1E2E36)
                                            : (AppColors.activePalette ==
                                                      'nature'
                                                  ? const Color(0xFFEAF4EE)
                                                  : const Color(0xFFE2E8F0)),
                                      ),
                                      Expanded(
                                        child: _buildBentoStatColumn(
                                          l10n.totalCardsLabel,
                                          '${stats?.totalActiveCards ?? 0}',
                                          null,
                                          isDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Tombol aksi utama: Mulai Review / Latihan Bebas / Buat Kartu Pertama
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: isDark ? 0.32 : 0.24,
                                        ),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: TactileButton.emeraldNeon(
                                      height:
                                          AppColors.activePalette == 'nature'
                                          ? 40
                                          : 38,
                                      isCompact:
                                          AppColors.activePalette != 'nature',
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        if (totalCards == 0) {
                                          if (activeDecks.isNotEmpty) {
                                            context.push(
                                              '/deck/${activeDecks.first.deck.id}',
                                            );
                                          } else {
                                            context.push('/library');
                                          }
                                        } else {
                                          context.push(
                                            totalDue > 0
                                                ? '/study'
                                                : '/study?cram=true',
                                          );
                                        }
                                      },
                                      icon: totalCards == 0
                                          ? Icons.add_circle_outline_rounded
                                          : Icons.play_arrow_rounded,
                                      text: totalCards == 0
                                          ? l10n.tr('dash_create_first_card')
                                          : (totalDue > 0
                                                ? (AppColors.activePalette ==
                                                          'nature'
                                                      ? l10n.tr(
                                                          'dash_start_review',
                                                        )
                                                      : l10n.tr(
                                                          'dash_start_review_count',
                                                          {'n': totalDue},
                                                        ))
                                                : l10n.tr(
                                                    'dash_free_practice',
                                                  )),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Shortcut Cepat "Buat Deck" dan "Buat Kartu" (Sesuai Desain Nature Bright)
                if (AppColors.activePalette == 'nature') ...[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Tombol Buat Deck Hijau Segar
                        Expanded(
                          child: Material(
                            color: isDark
                                ? AppColors.darkSurface
                                : const Color(0xFFE8F7EE),
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _showCreateDeckDialog(context, ref);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22C55E),
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF22C55E,
                                            ).withValues(alpha: 0.35),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.createDeck,
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF132A1E),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            l10n.tr(
                                              'dash_manage_study_materials',
                                            ),
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : const Color(0xFF527564),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: isDark
                                          ? AppColors.darkTextMuted
                                          : const Color(0xFF22C55E),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Tombol Buat Kartu Biru Langit
                        Expanded(
                          child: Material(
                            color: isDark
                                ? AppColors.darkSurface
                                : const Color(0xFFE8F4FD),
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _showCreateCardDialog(context, ref, activeDecks);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF38B6FF),
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF38B6FF,
                                            ).withValues(alpha: 0.35),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.note_add_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.tr('dash_create_card'),
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF132A1E),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            l10n.tr('dash_add_new_card_sub'),
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : const Color(0xFF4B667C),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: isDark
                                          ? AppColors.darkTextMuted
                                          : const Color(0xFF38B6FF),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  const SizedBox(height: 20),
                ],

                // 3. Section Title: Deck Terbaru
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.recentDecksTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF132A1E),
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        context.go('/library');
                      },
                      child: Text(
                        '${l10n.seeAll} >',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // 4. Horizontal Deck Cards dengan label "Dikuasai"
                Builder(
                  builder: (context) {
                    final displayedDecks = activeDecks.length > 5
                        ? activeDecks.take(5).toList()
                        : activeDecks;

                    return Column(
                      children: displayedDecks.map((item) {
                        final isEven = displayedDecks.indexOf(item) % 2 == 0;
                        final accentColor = isEven
                            ? AppColors.primary
                            : AppColors.accent;

                        final coverPath =
                            item.deck.coverImagePath?.isNotEmpty == true
                            ? item.deck.coverImagePath!
                            : DeckWallpapers.defaultFor(item.deck.id);

                        final progress = item.totalCards > 0
                            ? ((item.totalCards - item.dueCards) /
                                      item.totalCards)
                                  .clamp(0.0, 1.0)
                            : 0.0;
                        final progressPercent = (progress * 100).toInt();

                        return Container(
                          margin: EdgeInsets.only(
                            bottom: AppColors.activePalette == 'nature'
                                ? 10
                                : 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : (AppColors.activePalette == 'nature'
                                        ? const Color(0xFFE2F0EA)
                                        : AppColors.lightBorder),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark
                                      ? 0.25
                                      : (AppColors.activePalette == 'nature'
                                            ? 0.03
                                            : 0.04),
                                ),
                                offset: const Offset(0, 3),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => context.push('/deck/${item.deck.id}'),
                            child: Padding(
                              padding: EdgeInsets.all(
                                AppColors.activePalette == 'nature' ? 10 : 12,
                              ),
                              child: Row(
                                children: [
                                  if (AppColors.activePalette == 'nature') ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 58,
                                        height: 58,
                                        child: Image(
                                          image: DeckWallpapers.imageProvider(
                                            coverPath,
                                            isDark: isDark,
                                          ),
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  _buildNatureDeckCover(
                                                    accentColor,
                                                    isDark,
                                                  ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  // Left side: Deck details & progress
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                item.deck.name,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF132A1E),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (item.dueCards > 0) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primary
                                                      .withValues(alpha: 0.18),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  border: Border.all(
                                                    color: AppColors.primary
                                                        .withValues(alpha: 0.4),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Text(
                                                  l10n.tr('sp_due_badge', {
                                                    'n': item.dueCards,
                                                  }),
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          l10n.tr('dash_deck_card_due', {
                                            'total': item.totalCards,
                                            'due': item.dueCards,
                                          }),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isDark
                                                ? AppColors.darkTextSecondary
                                                : (AppColors.activePalette ==
                                                          'nature'
                                                      ? const Color(0xFF527564)
                                                      : AppColors
                                                            .lightTextSecondary),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                child: LinearProgressIndicator(
                                                  value: progress,
                                                  minHeight: 5,
                                                  backgroundColor: isDark
                                                      ? const Color(0xFF16252C)
                                                      : (AppColors.activePalette ==
                                                                'nature'
                                                            ? const Color(
                                                                0xFFE8F4EE,
                                                              )
                                                            : const Color(
                                                                0xFFE2E8F0,
                                                              )),
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(accentColor),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Flexible(
                                              child: Text(
                                                '$progressPercent% ${l10n.masteredSuffix}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF132A1E),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // Right side: Cover Thumbnail (68x68) atau Style Icon Buku Nature
                                  if (AppColors.activePalette == 'nature') ...[
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkSurfaceElevated
                                            : const Color(0xFFE8F8F0),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.auto_stories_rounded,
                                            color: AppColors.primary,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 2),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppColors.primary,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ] else ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: SizedBox(
                                        width: 68,
                                        height: 68,
                                        child: Image(
                                          image: DeckWallpapers.imageProvider(
                                            coverPath,
                                            isDark: isDark,
                                          ),
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  _buildFallbackDeckCover(
                                                    accentColor,
                                                  ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),

                SizedBox(height: AppColors.activePalette == 'nature' ? 24 : 80),
              ],
            ),
          ),
          );
        },
      ),
    );
  }

  /// Floating Action Button bulat (+) dengan Speed Dial / Modal aksi Buat Deck & Buat Kartu
  Widget _buildSpeedDialFab(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> deckList,
    bool isDark,
  ) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () => _showQuickActionSheet(context, ref, deckList, isDark),
        backgroundColor: AppColors.primary,
        foregroundColor: const Color(0xFF04121E),
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  void _showQuickActionSheet(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> deckList,
    bool isDark,
  ) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 38,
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppLocalizations.forCode(
                      ref.read(appLocaleProvider).languageCode,
                    ).tr('dd_add_tooltip'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.style_rounded, color: AppColors.primary),
                  ),
                  title: Text(
                    AppLocalizations.of(context).createDeck,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    AppLocalizations.of(context).tr('dash_create_deck_sub'),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.darkTextMuted,
                  ),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showCreateDeckDialog(context, ref);
                  },
                ),
                const Divider(height: 16, thickness: 0.8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.copy_rounded, color: AppColors.accent),
                  ),
                  title: Text(
                    AppLocalizations.of(context).tr('dash_create_card'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    AppLocalizations.of(context).tr('dash_create_card_sub'),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.darkTextMuted,
                  ),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showCreateCardDialog(context, ref, deckList);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFallbackDeckCover(Color accentColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accentColor.withValues(alpha: 0.25), AppColors.darkSurface],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.auto_stories_rounded,
          size: 26,
          color: accentColor.withValues(alpha: 0.8),
        ),
      ),
    );
  }

  Widget _buildNatureDeckCover(Color accentColor, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  accentColor.withValues(alpha: 0.3),
                  AppColors.darkSurfaceElevated,
                ]
              : [accentColor.withValues(alpha: 0.2), const Color(0xFFE8F7EE)],
        ),
      ),
      child: Center(
        child: Icon(Icons.auto_stories_rounded, size: 26, color: accentColor),
      ),
    );
  }

  Widget _buildBentoStatColumn(
    String label,
    String value,
    String? suffix,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark
                ? const Color(0xFF6B7D88)
                : (AppColors.activePalette == 'nature'
                      ? const Color(0xFF527564)
                      : AppColors.lightTextMuted),
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF132A1E),
                  ),
                ),
                if (suffix != null)
                  TextSpan(
                    text: suffix,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFF536974)
                          : (AppColors.activePalette == 'nature'
                                ? const Color(0xFF8BA798)
                                : AppColors.lightTextMuted),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 54,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.tr('dash_empty_title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : const Color(0xFF132A1E),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.tr('dash_empty_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 26),
            TactileButton.green(
              height: 48,
              onPressed: () => _showCreateDeckDialog(context, ref),
              icon: Icons.add,
              text: l10n.tr('dash_create_first_deck'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(220, 42),
                side: BorderSide(
                  color: AppColors.accent.withValues(alpha: 0.55),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(interactiveTutorialProvider.notifier).startTour();
              },
              icon: Icon(
                Icons.explore_rounded,
                size: 18,
                color: AppColors.accent,
              ),
              label: Text(
                l10n.tr('it_empty_tour_btn'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () async {
                HapticFeedback.lightImpact();
                final deck = await StarterDeckService.ensureStarterDeck(
                  decksRepo: ref.read(decksRepositoryProvider),
                  cardsRepo: ref.read(flashcardsRepositoryProvider),
                  l10n: AppLocalizations.forCode(
                    ref.read(appLocaleProvider).languageCode,
                  ),
                );
                ref.invalidate(decksStreamProvider);
                ref.invalidate(statisticsProvider);
                if (context.mounted) {
                  context.push('/study?deckId=${deck.id}');
                }
              },
              icon: Icon(
                Icons.auto_stories_rounded,
                size: 17,
                color: AppColors.primary,
              ),
              label: Text(
                l10n.tr('it_empty_starter_btn'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateDeckDialog(BuildContext context, WidgetRef ref) async {
    DeckEntry? createdDeck;
    await DeckEditorDialog.show(
      context: context,
      onSave:
          ({
            required name,
            groupName,
            required description,
            required coverImagePath,
            parentId,
          }) async {
            createdDeck = await ref
                .read(decksRepositoryProvider)
                .createDeck(
                  name,
                  parentId: parentId,
                  groupName: groupName ?? 'Umum',
                  description: description,
                  coverImagePath: coverImagePath,
                );
            ref.invalidate(decksStreamProvider);
          },
    );
    if (createdDeck != null && context.mounted) {
      await DeckEditorDialog.showOpenCreatedDeckPrompt(context, createdDeck!);
    }
  }

  void _showAiQuotaPromoDialog(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final isPro = ref.read(isPremiumProvider);
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final remaining = settingsRepo.getRemainingAiQuota(isPremium: isPro);
    final total = settingsRepo.getEffectiveDailyAiLimit(isPremium: isPro);

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.aiQuotaTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'AI $remaining / $total',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: remaining > 0
                          ? AppColors.primary
                          : AppColors.tactileOrange,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.12),
                    AppColors.accent.withValues(alpha: isDark ? 0.14 : 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('sp_ad_promo_title'),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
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
            if (!isPro) ...[
              const SizedBox(height: 12),
              if (settingsRepo.canClaimRewardedAiQuota())
                OutlinedButton.icon(
                  onPressed: () async {
                    if (!settingsRepo.canClaimRewardedAiQuota()) return;
                    Navigator.of(dialogCtx).pop();
                    final earned = await RewardedAdDialog.show(
                      context,
                      rewardQuotaAmount:
                          SettingsRepository.rewardedAdAiQuotaBonus,
                    );
                    if (!earned || !context.mounted) return;
                    await settingsRepo.grantRewardedAiQuota();
                    ref.read(aiQuotaRevisionProvider.notifier).bump();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppColors.primary,
                        content: Text(
                          l10n.tr('sp_ai_quota_added', {
                            'n': SettingsRepository.rewardedAdAiQuotaBonus,
                          }),
                          style: const TextStyle(
                            color: Color(0xFF041E15),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.play_circle_fill_rounded,
                    color: AppColors.tactileOrange,
                    size: 20,
                  ),
                  label: Text(
                    l10n.tr('set_add_ai_quota', {
                      'n': SettingsRepository.rewardedAdAiQuotaBonus,
                    }),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(
                      color: AppColors.tactileOrange.withValues(alpha: 0.55),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tactileOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.tactileOrange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    l10n.tr('set_add_ai_quota_max_sub', {
                      'max': SettingsRepository.maxFreeDailyAiQuota,
                    }),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(l10n.cancel),
          ),
          if (!isPro)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                PremiumUpgradeDialog.show(context);
              },
              icon: const Icon(Icons.workspace_premium_rounded, size: 18),
              label: Text(l10n.tr('sp_upgrade_pro_title')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: const Color(0xFF041E15),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showCreateCardDialog(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> deckList,
  ) {
    if (deckList.isEmpty) {
      _showCreateDeckDialog(context, ref);
      return;
    }

    CardEditorDialog.show(
      context: context,
      deckList: deckList,
      onSave:
          ({
            required String deckId,
            required String front,
            required String back,
            required List<String> tags,
          }) async {
            await ref
                .read(flashcardsRepositoryProvider)
                .createFlashcard(
                  deckId: deckId,
                  front: front,
                  back: back,
                  tagNames: tags,
                );
            ref.invalidate(decksStreamProvider);
            ref.invalidate(statisticsProvider);
          },
    );
  }
}

class _GlowingProgressPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;
  final double strokeWidth;

  _GlowingProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // 1. Background Track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // 2. Glowing Sweep Gradient Progress Arc
    final sweepAngle = (progress * 2 * math.pi).clamp(0.0, 2 * math.pi);
    if (sweepAngle <= 0.0) return;

    const startAngle = -math.pi / 2;

    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle outer glow
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0)
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: 2 * math.pi,
        colors: [
          startColor.withValues(alpha: 0.5),
          endColor.withValues(alpha: 0.5),
        ],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

    // Sharp foreground neon arc
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: 2 * math.pi,
        colors: [startColor, endColor],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);

    canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _GlowingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor;
  }
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/enhanced_statistics_widgets.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/core/widgets/skeleton_loader.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/settings/presentation/streak_freeze_sheet.dart';
import 'package:recall/features/statistics/data/statistics_repository.dart';
import 'package:recall/features/statistics/domain/badge_model.dart';
import 'package:recall/features/statistics/presentation/forgetting_curve_card.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  // 0: Mingguan, 1: Heatmap
  int _selectedActivityTab = 0;

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(statisticsProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.statsTitle,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
      ),
      body: statsAsync.when(
        loading: () => _buildLoadingState(),
        error: (err, stack) => Center(
          child: Text(
            l10n.tr('common_error_with_msg', {'err': '$err'}),
            style: TextStyle(color: AppColors.error),
          ),
        ),
        data: (stats) {
          final totalReviews = stats.totalReviewsCount;
          final weeklyValues = stats.last7Days
              .map((e) => e.count.toDouble())
              .toList();
          final maxWeekly = weeklyValues.isEmpty
              ? 10.0
              : weeklyValues.reduce((a, b) => a > b ? a : b);

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(statisticsProvider);
            },
            child: ResponsiveCenter(
              child: ListView(
                padding: ResponsiveLayout.pagePadding(
                  context,
                  top: 6,
                  bottom: 60,
                ),
                children: [
                  // 1. Banner Streak (Compact)
                  _buildStreakCard(stats, isDark),
                  const SizedBox(height: 14),

                  // 2. Ringkasan Kinerja (Bento Strip 1 Baris 3 Kolom)
                  _buildPerformanceBentoStrip(stats, totalReviews, isDark),
                  const SizedBox(height: 16),

                  // 3. Aktivitas & Heatmap (Tab Toggle)
                  _buildActivityToggleCard(
                    stats,
                    weeklyValues,
                    maxWeekly,
                    isDark,
                  ),
                  const SizedBox(height: 16),

                  // 4. Distribusi Hasil Review (Donut Chart)
                  _buildReviewDistributionCard(stats, totalReviews, isDark),
                  const SizedBox(height: 16),

                  // 4b. Analisis Kurva Lupa Personal (Recall Pro)
                  ForgettingCurveCard(
                    analysis: stats.forgettingCurve,
                    isPremium: isPremium,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 16),

                  // 5. Lencana Prestasi (Badges Horizontal Carousel)
                  _buildBadgesSection(stats.badges, isDark),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 1. Banner Streak yang lebih compact
  Widget _buildStreakCard(StatisticsSummary stats, bool isDark) {
    final isNaturePalette = AppColors.activePalette == 'nature';
    final streakTextColor = isDark ? Colors.white : const Color(0xFF132A1E);
    final streakSubtitleColor = isDark
        ? const Color(0xFF8E9BAE)
        : const Color(0xFF527564);
    final streakLabelColor = isDark
        ? const Color(0xFF6B7D88)
        : const Color(0xFF6D887A);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: isDark
            ? RadialGradient(
                center: const Alignment(-0.6, -0.2),
                radius: 1.3,
                colors: isNaturePalette
                    ? const [
                        Color(0xFF17334A),
                        Color(0xFF102338),
                        Color(0xFF0C1929),
                      ]
                    : const [
                        Color(0xFF2E1708),
                        Color(0xFF130E0B),
                        Color(0xFF0A0E11),
                      ],
                stops: const [0.0, 0.55, 1.0],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFF8E9),
                  Color(0xFFF2FAF5),
                  Color(0xFFE9F7F1),
                ],
              ),
        boxShadow: [
          BoxShadow(
            color:
                (isDark
                        ? (isNaturePalette
                              ? AppColors.tactileGreen
                              : const Color(0xFFFF7A00))
                        : const Color(0xFF22C55E))
                    .withValues(
                      alpha: isDark ? (isNaturePalette ? 0.10 : 0.16) : 0.10,
                    ),
            offset: const Offset(0, 6),
            blurRadius: 22,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.06),
            offset: const Offset(0, 4),
            blurRadius: 14,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [
                        Color(0xFFFF9500),
                        Color(0xFFFF5E00),
                        Color(0xFFD63200),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF7A00).withValues(alpha: 0.4),
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'image/api.png',
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).tr('stats_streak_days', {
                          'n': stats.currentStreak,
                        }),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: streakTextColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stats.currentStreak > 0
                            ? AppLocalizations.of(
                                context,
                              ).tr('stats_great_consistency')
                            : AppLocalizations.of(
                                context,
                              ).tr('stats_start_review_today'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: streakSubtitleColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => StreakFreezeSheet.show(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1CB0F6).withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFF1CB0F6).withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🧊', style: TextStyle(fontSize: 10)),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  stats.hasUnlimitedStreakFreeze
                                      ? AppLocalizations.of(context).tr(
                                          'pro_sf_unlimited_pill',
                                          {'xp': stats.availableXp},
                                        )
                                      : stats.isStreakFrozenToday
                                      ? AppLocalizations.of(context).tr(
                                          'stats_streak_protected',
                                          {'xp': stats.availableXp},
                                        )
                                      : AppLocalizations.of(context).tr(
                                          'stats_freezes_ready',
                                          {
                                            'avail':
                                                stats.streakFreezesAvailable,
                                            'max': SettingsRepository
                                                .maxStreakFreezes,
                                            'xp': stats.availableXp,
                                          },
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1CB0F6),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${stats.longestStreak}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFF9500),
                ),
              ),
              Text(
                AppLocalizations.of(context).tr('stats_longest'),
                style: TextStyle(
                  fontSize: 11,
                  color: streakLabelColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 2. Ringkasan Kinerja (Bento Strip 1 Baris 3 Kolom)
  Widget _buildPerformanceBentoStrip(
    StatisticsSummary stats,
    int totalReviews,
    bool isDark,
  ) {
    return TactileCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          // Kolom 1: Tingkat Retensi
          Expanded(
            child: _buildBentoMetricCol(
              icon: Icons.psychology_rounded,
              iconColor: stats.retentionRate >= 80
                  ? AppColors.tactileGreen
                  : AppColors.tactileOrange,
              label: AppLocalizations.of(context).tr('stats_retention'),
              value: totalReviews > 0
                  ? '${stats.retentionRate.toStringAsFixed(1)}%'
                  : '-',
              caption: AppLocalizations.of(context).tr('stats_retention'),
              isDark: isDark,
            ),
          ),
          _buildVerticalDivider(isDark),
          // Kolom 2: Review Hari Ini
          Expanded(
            child: _buildBentoMetricCol(
              icon: Icons.check_circle_rounded,
              iconColor: AppColors.tactileGreen,
              label: AppLocalizations.of(context).tr('stats_today'),
              value: '${stats.reviewedTodayCount}',
              caption: AppLocalizations.of(context).tr('stats_cards_done'),
              isDark: isDark,
            ),
          ),
          _buildVerticalDivider(isDark),
          // Kolom 3: Total Review
          Expanded(
            child: _buildBentoMetricCol(
              icon: Icons.history_rounded,
              iconColor: AppColors.tactileGreen,
              label: AppLocalizations.of(context).tr('stats_total_reviews'),
              value: '${stats.totalReviewsCount}',
              caption: AppLocalizations.of(context).tr('stats_all_time'),
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoMetricCol({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String caption,
    required bool isDark,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.lightTextPrimary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          style: TextStyle(
            fontSize: 10,
            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalDivider(bool isDark) {
    return Container(
      width: 1,
      height: 42,
      color: isDark
          ? AppColors.darkBorder.withValues(alpha: 0.5)
          : AppColors.lightBorder.withValues(alpha: 0.6),
    );
  }

  /// 3. Aktivitas & Heatmap (Tab Toggle Card)
  Widget _buildActivityToggleCard(
    StatisticsSummary stats,
    List<double> weeklyValues,
    double maxWeekly,
    bool isDark,
  ) {
    return TactileCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      _selectedActivityTab == 0
                          ? Icons.bar_chart_rounded
                          : Icons.grid_on_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedActivityTab == 0
                            ? AppLocalizations.of(
                                context,
                              ).tr('stats_weekly_activity')
                            : AppLocalizations.of(
                                context,
                              ).tr('stats_tab_heatmap'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Segmented Control Toggle
              Flexible(
                fit: FlexFit.loose,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF142128)
                          : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildSegmentButton(
                          title: AppLocalizations.of(
                            context,
                          ).tr('stats_tab_weekly'),
                          index: 0,
                          isDark: isDark,
                        ),
                        _buildSegmentButton(
                          title: AppLocalizations.of(
                            context,
                          ).tr('stats_tab_heatmap'),
                          index: 1,
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Content berdasarkan tab yang aktif
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _selectedActivityTab == 0
                ? Column(
                    key: const ValueKey('weekly_chart'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SimpleBarChart(
                        values: weeklyValues,
                        labels: _getDayLabels(AppLocalizations.of(context)),
                        maxValue: maxWeekly > 0
                            ? maxWeekly + (maxWeekly * 0.15)
                            : 10.0,
                        barColor: AppColors.primary,
                      ),
                    ],
                  )
                : Column(
                    key: const ValueKey('heatmap_grid'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).tr('stats_last_10_weeks'),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildHeatmapGrid(stats.heatmapDays, isDark),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            AppLocalizations.of(
                              context,
                            ).tr('ls_stats_heatmap_less'),
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.lightTextMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          ...List.generate(
                            5,
                            (i) => Padding(
                              padding: const EdgeInsets.only(left: 3),
                              child: _buildHeatmapLegendBox(i, isDark),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppLocalizations.of(
                              context,
                            ).tr('ls_stats_heatmap_more'),
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.lightTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({
    required String title,
    required int index,
    required bool isDark,
  }) {
    final isSelected = _selectedActivityTab == index;
    return GestureDetector(
      onTap: () {
        if (_selectedActivityTab != index) {
          setState(() {
            _selectedActivityTab = index;
          });
        }
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected
                ? const Color(0xFF041E15)
                : (isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary),
          ),
        ),
      ),
    );
  }

  /// 4. Distribusi Hasil Review (Donut Chart dengan Legend Ringkas)
  Widget _buildReviewDistributionCard(
    StatisticsSummary stats,
    int totalReviews,
    bool isDark,
  ) {
    final again = stats.ratingDistribution[0] ?? 0;
    final hard = stats.ratingDistribution[1] ?? 0;
    final good = stats.ratingDistribution[2] ?? 0;
    final easy = stats.ratingDistribution[3] ?? 0;

    return TactileCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.pie_chart_rounded,
                size: 18,
                color: AppColors.tactileOrange,
              ),
              SizedBox(width: 8),
              Text(
                AppLocalizations.of(context).tr('stats_review_distribution'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              // Visual Donut Chart di sisi kiri
              SizedBox(
                width: 120,
                height: 120,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(120, 120),
                      painter: _DonutChartPainter(
                        counts: [again, hard, good, easy],
                        colors: [
                          AppColors.ratingAgain,
                          AppColors.ratingHard,
                          AppColors.ratingGood,
                          AppColors.ratingEasy,
                        ],
                        backgroundColor: isDark
                            ? const Color(0xFF142128)
                            : const Color(0xFFE2E8F0),
                        strokeWidth: 14,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          totalReviews > 0
                              ? '${stats.retentionRate.toStringAsFixed(0)}%'
                              : '0%',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        Text(
                          AppLocalizations.of(context).tr('stats_retention'),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 18),

              // Legend Ringkas di sisi kanan
              Expanded(
                child: Column(
                  children: [
                    _buildDonutLegendRow(
                      AppLocalizations.of(context).tr('study_rate_again'),
                      again,
                      totalReviews,
                      AppColors.ratingAgain,
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildDonutLegendRow(
                      AppLocalizations.of(context).tr('study_rate_hard'),
                      hard,
                      totalReviews,
                      AppColors.ratingHard,
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildDonutLegendRow(
                      AppLocalizations.of(context).tr('study_rate_good'),
                      good,
                      totalReviews,
                      AppColors.ratingGood,
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    _buildDonutLegendRow(
                      AppLocalizations.of(context).tr('study_rate_easy'),
                      easy,
                      totalReviews,
                      AppColors.ratingEasy,
                      isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDonutLegendRow(
    String label,
    int count,
    int total,
    Color color,
    bool isDark,
  ) {
    final pct = total > 0 ? (count / total * 100).toStringAsFixed(1) : '0.0';
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 4),
            ],
          ),
        ),
        SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const Spacer(),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.lightTextPrimary,
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 44,
          child: Text(
            '($pct%)',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  /// 5. Lencana Prestasi (Horizontal Carousel)
  Widget _buildBadgesSection(List<AchievementBadge> badges, bool isDark) {
    if (badges.isEmpty) return const SizedBox.shrink();

    // Prioritaskan lencana yang sudah diraih (unlocked) atau progres > 0
    final displayBadges = List<AchievementBadge>.from(badges)
      ..sort((a, b) {
        if (a.isUnlocked && !b.isUnlocked) return -1;
        if (!a.isUnlocked && b.isUnlocked) return 1;
        return b.progress.compareTo(a.progress);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.military_tech_rounded,
                  size: 18,
                  color: AppColors.tactileYellow,
                ),
                SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context).tr('stats_badges_title'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () {
                _showAllBadgesBottomSheet(context, badges, isDark);
              },
              child: Text(
                AppLocalizations.of(context).tr('stats_see_all_gt'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 136,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: displayBadges.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final badge = displayBadges[index];
              return _buildHorizontalBadgeCard(badge, isDark);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalBadgeCard(AchievementBadge badge, bool isDark) {
    final isUnlocked = badge.isUnlocked;
    final l10n = AppLocalizations.of(context);

    return TactileCard(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 136,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? AppColors.tactileYellow.withValues(alpha: 0.18)
                        : (isDark
                              ? Color(0xFF1B262C)
                              : const Color(0xFFE2E8F0)),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isUnlocked
                          ? AppColors.tactileYellow.withValues(alpha: 0.5)
                          : Colors.transparent,
                      width: 1.2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badge.emoji,
                    style: TextStyle(
                      fontSize: 18,
                      color: isUnlocked ? null : Colors.grey,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? AppColors.tactileGreen.withValues(alpha: 0.15)
                        : (isDark
                              ? const Color(0xFF1A2328)
                              : const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isUnlocked
                        ? l10n.tr('stats_achieved')
                        : l10n.tr('stats_locked'),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: isUnlocked
                          ? AppColors.tactileGreen
                          : (isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              StatisticsRepository.localizedBadgeTitle(badge, l10n),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Expanded(
              child: Text(
                StatisticsRepository.localizedBadgeDescription(badge, l10n),
                style: TextStyle(
                  fontSize: 10,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: badge.progress,
                      minHeight: 4,
                      backgroundColor: isDark
                          ? const Color(0xFF16252C)
                          : const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isUnlocked
                            ? AppColors.tactileGreen
                            : AppColors.tactileBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  StatisticsRepository.localizedBadgeProgressLabel(badge, l10n),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAllBadgesBottomSheet(
    BuildContext context,
    List<AchievementBadge> badges,
    bool isDark,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (modalContext) {
        final sheetL10n = AppLocalizations.of(modalContext);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.military_tech_rounded,
                        size: 22,
                        color: AppColors.tactileYellow,
                      ),
                      SizedBox(width: 8),
                      Text(
                        sheetL10n.tr('stats_all_badges_title'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      itemCount: badges.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final badge = badges[index];
                        final isUnlocked = badge.isUnlocked;
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Color(0xFF142128)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isUnlocked
                                  ? AppColors.tactileYellow.withValues(
                                      alpha: 0.3,
                                    )
                                  : (isDark
                                        ? AppColors.darkBorder
                                        : AppColors.lightBorder),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(badge.emoji, style: TextStyle(fontSize: 28)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            StatisticsRepository
                                                .localizedBadgeTitle(
                                                  badge,
                                                  sheetL10n,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          isUnlocked
                                              ? sheetL10n.tr('stats_achieved')
                                              : StatisticsRepository
                                                    .localizedBadgeProgressLabel(
                                                      badge,
                                                      sheetL10n,
                                                    ),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isUnlocked
                                                ? AppColors.tactileGreen
                                                : AppColors.tactileBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      StatisticsRepository
                                          .localizedBadgeDescription(
                                            badge,
                                            sheetL10n,
                                          ),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: LinearProgressIndicator(
                                        value: badge.progress,
                                        minHeight: 4,
                                        backgroundColor: isDark
                                            ? const Color(0xFF1B2B33)
                                            : const Color(0xFFE2E8F0),
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              isUnlocked
                                                  ? AppColors.tactileGreen
                                                  : AppColors.tactileBlue,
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
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeatmapGrid(List<HeatmapDay> heatmapDays, bool isDark) {
    const daysPerWeek = 7;
    final weeks = (heatmapDays.length / daysPerWeek).ceil();

    return LayoutBuilder(
      builder: (context, constraints) {
        final boxSize = ((constraints.maxWidth - 28) / daysPerWeek).clamp(
          12.0,
          18.0,
        );
        return Column(
          children: List.generate(weeks, (weekIndex) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(daysPerWeek, (dayIndex) {
                  final index = weekIndex * daysPerWeek + dayIndex;
                  if (index >= heatmapDays.length) {
                    return SizedBox(width: boxSize, height: boxSize);
                  }

                  final day = heatmapDays[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Container(
                      width: boxSize,
                      height: boxSize,
                      decoration: BoxDecoration(
                        color: _getHeatmapColor(day.level, isDark),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildHeatmapLegendBox(int level, bool isDark) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: _getHeatmapColor(level, isDark),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        const SkeletonCard(height: 100),
        const SizedBox(height: 14),
        const SkeletonCard(height: 72),
        const SizedBox(height: 16),
        const SkeletonCard(height: 180),
        const SizedBox(height: 16),
        const SkeletonCard(height: 150),
        const SizedBox(height: 16),
        const SkeletonCard(height: 130),
      ],
    );
  }

  Color _getHeatmapColor(int level, bool isDark) {
    if (level == 0) {
      return isDark ? const Color(0xFF142128) : const Color(0xFFE2EBF0);
    }

    if (isDark) {
      switch (level) {
        case 1:
          return const Color(0xFF004D33);
        case 2:
          return const Color(0xFF008055);
        case 3:
          return const Color(0xFF00B377);
        case 4:
          return const Color(0xFF00E599);
        default:
          return const Color(0xFF142128);
      }
    } else {
      switch (level) {
        case 1:
          return const Color(0xFFA6F5D9);
        case 2:
          return const Color(0xFF53E6B4);
        case 3:
          return const Color(0xFF00C982);
        case 4:
          return const Color(0xFF00A369);
        default:
          return const Color(0xFFE2EBF0);
      }
    }
  }

  List<String> _getDayLabels(AppLocalizations l10n) {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final date = DateTime(now.year, now.month, now.day - (6 - i));
      return l10n.tr('ls_weekday_${date.weekday}');
    });
  }
}

/// CustomPainter untuk Donut Chart Distribusi Hasil Review
class _DonutChartPainter extends CustomPainter {
  final List<int> counts;
  final List<Color> colors;
  final Color backgroundColor;
  final double strokeWidth;

  _DonutChartPainter({
    required this.counts,
    required this.colors,
    required this.backgroundColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = counts.fold<int>(0, (sum, count) => sum + count);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Gambar background ring
    canvas.drawCircle(center, radius, bgPaint);

    if (total == 0) return;

    var startAngle = -math.pi / 2; // Mulai dari atas jam 12

    for (var i = 0; i < counts.length; i++) {
      final count = counts[i];
      if (count <= 0) continue;

      final sweepAngle = (count / total) * 2 * math.pi;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.counts != counts ||
        oldDelegate.colors != colors ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

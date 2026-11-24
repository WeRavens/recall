import 'package:intl/intl.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/statistics/domain/badge_model.dart';
import 'package:recall/features/statistics/domain/forgetting_curve_model.dart';

class StatisticsSummary {
  final int totalActiveCards;
  final int dueCardsCount;
  final int reviewedTodayCount;
  final int totalReviewsCount;
  final int currentStreak;
  final int longestStreak;
  final double retentionRate; // Percentage 0.0 - 100.0
  final Map<int, int> ratingDistribution; // rating index (0: Again, 1: Hard, 2: Good, 3: Easy) -> count
  final List<DailyActivity> last7Days;
  final List<HeatmapDay> heatmapDays;
  final int streakFreezesAvailable;
  final bool isStreakFrozenToday;
  final int availableXp;
  final List<AchievementBadge> badges;

  /// True for Recall Pro users: missed days are protected without consuming
  /// Streak Freezes or EXP.
  final bool hasUnlimitedStreakFreeze;

  /// Personal Forgetting Curve analysis computed from active cards and reviews.
  final ForgettingCurveAnalysis? forgettingCurve;

  const StatisticsSummary({
    required this.totalActiveCards,
    required this.dueCardsCount,
    required this.reviewedTodayCount,
    required this.totalReviewsCount,
    required this.currentStreak,
    required this.longestStreak,
    required this.retentionRate,
    required this.ratingDistribution,
    required this.last7Days,
    required this.heatmapDays,
    this.streakFreezesAvailable = 2,
    this.isStreakFrozenToday = false,
    this.availableXp = 0,
    this.badges = const [],
    this.hasUnlimitedStreakFreeze = false,
    this.forgettingCurve,
  });
}

class DailyActivity {
  final DateTime date;
  final int count;

  const DailyActivity(this.date, this.count);
}

class HeatmapDay {
  final DateTime date;
  final int count;
  final int level; // 0 (none), 1 (light), 2 (medium), 3 (high), 4 (intense)

  const HeatmapDay({required this.date, required this.count, required this.level});
}

class StatisticsRepository {
  final AppDatabase _db;
  final SettingsRepository? settingsRepo;
  final bool Function()? isPremium;

  /// How far back Pro's unlimited Streak Freeze will bridge a gap of missed days.
  static const int proFreezeLookbackDays = 365;

  StatisticsRepository(this._db, {this.settingsRepo, this.isPremium});

  static String localizedBadgeTitle(
    AchievementBadge badge,
    AppLocalizations l10n,
  ) {
    switch (badge.id) {
      case 'first_step':
        return l10n.tr('ls_badge_first_step_title');
      case 'streak_starter':
        return l10n.tr('ls_badge_streak_starter_title');
      case 'streak_master':
        return l10n.tr('ls_badge_streak_master_title');
      case 'fast_learner':
        return l10n.tr('ls_badge_fast_learner_title');
      case 'memory_beast':
        return l10n.tr('ls_badge_memory_beast_title');
      case 'collector':
        return l10n.tr('ls_badge_collector_title');
      default:
        return badge.title;
    }
  }

  static String localizedBadgeDescription(
    AchievementBadge badge,
    AppLocalizations l10n,
  ) {
    switch (badge.id) {
      case 'first_step':
        return l10n.tr('ls_badge_first_step_desc');
      case 'streak_starter':
        return l10n.tr('ls_badge_streak_starter_desc');
      case 'streak_master':
        return l10n.tr('ls_badge_streak_master_desc');
      case 'fast_learner':
        return l10n.tr('ls_badge_fast_learner_desc');
      case 'memory_beast':
        return l10n.tr('ls_badge_memory_beast_desc');
      case 'collector':
        return l10n.tr('ls_badge_collector_desc');
      default:
        return badge.description;
    }
  }

  static String localizedBadgeProgressLabel(
    AchievementBadge badge,
    AppLocalizations l10n,
  ) {
    final slashMatch = RegExp(
      r'(\d+)\s*/\s*(\d+)',
    ).firstMatch(badge.progressLabel.trim());
    final cur = slashMatch?.group(1);
    final target = slashMatch?.group(2);

    switch (badge.id) {
      case 'first_step':
        if (cur != null && target != null) {
          return l10n.tr('stats_done_progress', {
            'done': cur,
            'total': target,
          });
        }
        return badge.progressLabel;
      case 'streak_starter':
      case 'streak_master':
        if (cur != null && target != null) {
          return l10n.tr('ls_badge_prog_days', {
            'cur': cur,
            'target': target,
          });
        }
        return badge.progressLabel;
      case 'fast_learner':
      case 'collector':
        if (cur != null && target != null) {
          return l10n.tr('ls_badge_prog_cards', {
            'cur': cur,
            'target': target,
          });
        }
        return badge.progressLabel;
      case 'memory_beast':
        if (badge.progressLabel.contains('%')) {
          return badge.progressLabel;
        }
        if (cur != null && target != null) {
          return l10n.tr('ls_badge_prog_reviews', {
            'cur': cur,
            'target': target,
          });
        }
        return badge.progressLabel;
      default:
        return badge.progressLabel;
    }
  }

  Future<StatisticsSummary> getSummary({DateTime? currentTime}) async {
    final now = currentTime ?? DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final dateFormat = DateFormat('yyyy-MM-dd');
    final todayStr = dateFormat.format(startOfToday);

    // 1. Total active cards
    final activeCards = await (_db.select(_db.flashcards)
          ..where((f) => f.isArchived.equals(false)))
        .get();
    final totalActive = activeCards.length;

    // 2. Due cards
    final dueCount = activeCards
        .where((c) =>
            !c.isSuspended &&
            (c.nextReviewAt.isBefore(now) || c.repetitionCount == 0))
        .length;

    // 3. Review Logs
    final allReviews = await _db.select(_db.reviewLogs).get();
    final totalReviews = allReviews.length;

    // 4. Rating distribution and Date mapping
    final dist = <int, int>{0: 0, 1: 0, 2: 0, 3: 0};
    final reviewDatesMap = <String, int>{};

    for (final r in allReviews) {
      dist[r.rating] = (dist[r.rating] ?? 0) + 1;
      final dStr = dateFormat.format(r.reviewedAt);
      reviewDatesMap[dStr] = (reviewDatesMap[dStr] ?? 0) + 1;
    }

    final reviewedToday = reviewDatesMap[todayStr] ?? 0;

    // 5. Retention Rate (Pass ratings: Hard + Good + Easy / Total)
    final passCount = (dist[1] ?? 0) + (dist[2] ?? 0) + (dist[3] ?? 0);
    final retentionRate = totalReviews > 0 ? (passCount / totalReviews) * 100 : 0.0;

    // 6. Last 7 days activity
    final dailyList = <DailyActivity>[];
    for (int i = 6; i >= 0; i--) {
      final day = DateTime(startOfToday.year, startOfToday.month, startOfToday.day - i);
      final dStr = dateFormat.format(day);
      final count = reviewDatesMap[dStr] ?? 0;
      dailyList.add(DailyActivity(day, count));
    }

    // 7. Current Streak calculation with persistent Streak Freeze protection
    var streakFreezes = settingsRepo?.getStreakFreezes() ?? 2;
    final frozenDates = Set<String>.from(
      settingsRepo?.getFrozenDates() ?? const <String>{},
    );

    final yesterdayDate = DateTime(
      startOfToday.year,
      startOfToday.month,
      startOfToday.day - 1,
    );
    final yesterdayStr = dateFormat.format(yesterdayDate);
    final twoDaysAgoDate = DateTime(
      startOfToday.year,
      startOfToday.month,
      startOfToday.day - 2,
    );
    final twoDaysAgoStr = dateFormat.format(twoDaysAgoDate);

    // Auto-consume 1 freeze if yesterday was missed while twoDaysAgo had activity/freeze
    final proUnlimitedFreeze = settingsRepo != null && (isPremium?.call() ?? false);
    if (proUnlimitedFreeze &&
        !reviewDatesMap.containsKey(yesterdayStr) &&
        !frozenDates.contains(yesterdayStr)) {
      // Recall Pro: bridge every consecutive missed day back to the last
      // active/frozen day, without consuming Streak Freezes or EXP.
      final gap = <String>[];
      var bridged = false;
      for (var back = 1; back <= proFreezeLookbackDays; back++) {
        final d = DateTime(
          startOfToday.year,
          startOfToday.month,
          startOfToday.day - back,
        );
        final dStr = dateFormat.format(d);
        if (reviewDatesMap.containsKey(dStr) || frozenDates.contains(dStr)) {
          bridged = true;
          break;
        }
        gap.add(dStr);
      }
      if (bridged) {
        for (final dStr in gap) {
          await settingsRepo!.addFrozenDate(dStr);
          frozenDates.add(dStr);
        }
      }
    } else if (!reviewDatesMap.containsKey(yesterdayStr) &&
        !frozenDates.contains(yesterdayStr) &&
        (reviewDatesMap.containsKey(twoDaysAgoStr) ||
            frozenDates.contains(twoDaysAgoStr)) &&
        streakFreezes > 0 &&
        settingsRepo != null) {
      final used = await settingsRepo!.useStreakFreeze();
      if (used) {
        await settingsRepo!.addFrozenDate(yesterdayStr);
        frozenDates.add(yesterdayStr);
        streakFreezes = settingsRepo!.getStreakFreezes();
      }
    }

    int currentStreak = 0;
    final hasToday =
        reviewDatesMap.containsKey(todayStr) || frozenDates.contains(todayStr);
    final hasYesterday =
        reviewDatesMap.containsKey(yesterdayStr) ||
        frozenDates.contains(yesterdayStr);

    DateTime? checkDate = hasToday
        ? startOfToday
        : (hasYesterday ? yesterdayDate : null);

    while (checkDate != null) {
      final dStr = dateFormat.format(checkDate);
      if (reviewDatesMap.containsKey(dStr)) {
        currentStreak++;
      } else if (!frozenDates.contains(dStr)) {
        break;
      }
      checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day - 1);
    }

    final isStreakFrozenToday =
        frozenDates.contains(todayStr) ||
        (!reviewDatesMap.containsKey(todayStr) &&
            frozenDates.contains(yesterdayStr));

    // 8. Longest streak calculation (bridging frozen dates)
    int longestStreak = currentStreak;
    if (reviewDatesMap.isNotEmpty) {
      final sortedDates = reviewDatesMap.keys.toList()..sort();
      int tempStreak = 0;
      DateTime? prevDate;
      for (final dateStr in sortedDates) {
        final parsed = dateFormat.parse(dateStr);
        if (prevDate != null) {
          final dayDiff = parsed.difference(prevDate).inDays;
          if (dayDiff == 1) {
            tempStreak++;
          } else if (dayDiff > 1) {
            var allIntermediateFrozen = true;
            for (var gap = 1; gap < dayDiff; gap++) {
              final midDate = DateTime(
                prevDate.year,
                prevDate.month,
                prevDate.day + gap,
              );
              if (!frozenDates.contains(dateFormat.format(midDate))) {
                allIntermediateFrozen = false;
                break;
              }
            }
            tempStreak = allIntermediateFrozen ? (tempStreak + 1) : 1;
          }
        } else {
          tempStreak = 1;
        }

        if (tempStreak > longestStreak) {
          longestStreak = tempStreak;
        }
        prevDate = parsed;
      }
    }

    // 9. Heatmap matrix (70 days = 10 weeks of 7 days)
    final heatmapDays = <HeatmapDay>[];
    for (int i = 69; i >= 0; i--) {
      final day = DateTime(startOfToday.year, startOfToday.month, startOfToday.day - i);
      final dStr = dateFormat.format(day);
      final count = reviewDatesMap[dStr] ?? 0;
      int level = 0;
      if (count >= 15) {
        level = 4;
      } else if (count >= 8) {
        level = 3;
      } else if (count >= 4) {
        level = 2;
      } else if (count >= 1) {
        level = 1;
      }
      heatmapDays.add(HeatmapDay(date: day, count: count, level: level));
    }

    // 10. Achievement Badges
    final badges = [
      AchievementBadge(
        id: 'first_step',
        title: 'Langkah Pertama',
        description: 'Selesaikan sesi review pertamamu.',
        emoji: '🌱',
        isUnlocked: totalReviews >= 1,
        progress: (totalReviews / 1).clamp(0.0, 1.0),
        progressLabel: '$totalReviews/1 Selesai',
      ),
      AchievementBadge(
        id: 'streak_starter',
        title: 'Streak Starter',
        description: 'Pertahankan streak belajar selama 3 hari.',
        emoji: '🔥',
        isUnlocked: currentStreak >= 3 || longestStreak >= 3,
        progress: ((longestStreak >= 3 ? longestStreak : currentStreak) / 3).clamp(0.0, 1.0),
        progressLabel: '${(longestStreak >= 3 ? longestStreak : currentStreak)}/3 Hari',
      ),
      AchievementBadge(
        id: 'streak_master',
        title: 'Streak Master',
        description: 'Pertahankan streak belajar selama 7 hari penuh.',
        emoji: '⚡',
        isUnlocked: currentStreak >= 7 || longestStreak >= 7,
        progress: ((longestStreak >= 7 ? longestStreak : currentStreak) / 7).clamp(0.0, 1.0),
        progressLabel: '${(longestStreak >= 7 ? longestStreak : currentStreak)}/7 Hari',
      ),
      AchievementBadge(
        id: 'fast_learner',
        title: 'Fast Learner',
        description: 'Review total 50 kartu flashcard.',
        emoji: '🎓',
        isUnlocked: totalReviews >= 50,
        progress: (totalReviews / 50).clamp(0.0, 1.0),
        progressLabel: '$totalReviews/50 Kartu',
      ),
      AchievementBadge(
        id: 'memory_beast',
        title: 'Memory Beast',
        description: 'Capai tingkat retensi minimal 90% (min. 10 review).',
        emoji: '🧠',
        isUnlocked: retentionRate >= 90.0 && totalReviews >= 10,
        progress: totalReviews >= 10 ? (retentionRate / 90.0).clamp(0.0, 1.0) : (totalReviews / 10).clamp(0.0, 0.5),
        progressLabel: totalReviews >= 10 ? '${retentionRate.toStringAsFixed(0)}%/90%' : '$totalReviews/10 Review',
      ),
      AchievementBadge(
        id: 'collector',
        title: 'Card Collector',
        description: 'Kumpulkan minimal 20 flashcard aktif.',
        emoji: '📚',
        isUnlocked: totalActive >= 20,
        progress: (totalActive / 20).clamp(0.0, 1.0),
        progressLabel: '$totalActive/20 Kartu',
      ),
    ];

    int availableXp = 0;
    if (settingsRepo != null) {
      availableXp = await settingsRepo!.getAvailableXp();
    } else {
      for (final r in allReviews) {
        availableXp += SettingsRepository.xpForRating(r.rating);
      }
    }

    final forgettingCurve = ForgettingCurveAnalysis.analyze(
      activeCards: activeCards,
      reviews: allReviews,
      now: now,
    );

    return StatisticsSummary(
      totalActiveCards: totalActive,
      dueCardsCount: dueCount,
      reviewedTodayCount: reviewedToday,
      totalReviewsCount: totalReviews,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      retentionRate: retentionRate,
      ratingDistribution: dist,
      last7Days: dailyList,
      heatmapDays: heatmapDays,
      streakFreezesAvailable: streakFreezes,
      isStreakFrozenToday: isStreakFrozenToday,
      availableXp: availableXp,
      badges: badges,
      hasUnlimitedStreakFreeze: proUnlimitedFreeze,
      forgettingCurve: forgettingCurve,
    );
  }
}

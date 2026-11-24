import 'dart:async';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/localization/country_flags.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/league/data/league_repository.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/settings/presentation/auth_bottom_sheet.dart';
import 'package:recall/features/settings/presentation/streak_freeze_sheet.dart';

class LeagueScreen extends ConsumerStatefulWidget {
  const LeagueScreen({super.key});

  @override
  ConsumerState<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends ConsumerState<LeagueScreen> {
  bool _isLoading = true;
  bool _showRules = false;
  bool _recentlyEvaluatedUser = false;
  Timer? _evalHighlightTimer;
  LeaguePhase _phase = LeaguePhase.registrationAndPrep;
  bool _isJoined = false;
  bool _examCompleted = false;
  int _eligibleCards = 0;
  int _eligibleDecks = 0;
  List<String> _deckNames = [];
  List<LeagueParticipant> _standings = [];

  @override
  void initState() {
    super.initState();
    _refreshLeagueData();
  }

  @override
  void dispose() {
    _evalHighlightTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshLeagueData() async {
    final leagueRepo = ref.read(leagueRepositoryProvider);
    final now = DateTime.now();
    await leagueRepo.syncLeagueStateFromCloud(now);
    if (!mounted) return;
    ref.read(profileAvatarIndexProvider.notifier).refresh();
    await leagueRepo.checkAndDeliverLeagueNotifications(now);
    final phase = leagueRepo.getCurrentPhase(now);
    final joined = leagueRepo.isJoinedThisWeek(now);
    final examDone = leagueRepo.hasCompletedExamThisWeek(now);
    final readiness = await leagueRepo.getMaterialReadiness();
    final standings = await leagueRepo.getWeeklyStandings(now: now);
    final recentlyEvaluated = leagueRepo.consumeRecentEvaluationFlag(now);

    if (!mounted) return;
    ref.read(inboxUnreadCountProvider.notifier).refresh();
    if (recentlyEvaluated) {
      _evalHighlightTimer?.cancel();
      _evalHighlightTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => _recentlyEvaluatedUser = false);
        }
      });
    }
    setState(() {
      _isLoading = false;
      _recentlyEvaluatedUser = recentlyEvaluated;
      _phase = phase;
      _isJoined = joined;
      _examCompleted = examDone;
      _eligibleCards = readiness.eligibleCardCount;
      _eligibleDecks = readiness.eligibleDeckCount;
      _deckNames = readiness.deckNames;
      _standings = standings;
    });

    unawaited(_syncAiBotsIfNeeded(leagueRepo, now));
  }

  Future<void> _syncAiBotsIfNeeded(
    LeagueRepository leagueRepo,
    DateTime now,
  ) async {
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      final updated = await leagueRepo.ensureAiWeeklyBotsCached(
        now: now,
        authToken: token,
      );
      if (updated && mounted) {
        final freshStandings = await leagueRepo.getWeeklyStandings(now: now);
        if (mounted) {
          setState(() => _standings = freshStandings);
        }
      }
    } catch (_) {}
  }

  String _countdownLabel(
    LeaguePhase phase,
    DateTime now,
    AppLocalizations l10n,
  ) {
    if (phase == LeaguePhase.registrationAndPrep) {
      final daysUntilSat = DateTime.saturday - now.weekday;
      final satStart = DateTime(now.year, now.month, now.day)
          .add(Duration(days: daysUntilSat));
      final diff = satStart.difference(now);
      final d = diff.inDays;
      final h = diff.inHours % 24;
      final m = diff.inMinutes % 60;
      return l10n.tr('ls_league_countdown_prep', {'d': d, 'h': h, 'm': m});
    }
    if (phase == LeaguePhase.examOpen) {
      final daysUntilSun = DateTime.sunday - now.weekday;
      final sunCutoff = DateTime(now.year, now.month, now.day)
          .add(Duration(days: daysUntilSun, hours: 15, minutes: 30));
      final diff = sunCutoff.difference(now);
      if (diff.isNegative) return l10n.tr('ls_league_countdown_exam_ended');
      final h = diff.inHours;
      final m = diff.inMinutes % 60;
      return l10n.tr('ls_league_countdown_exam_left', {'h': h, 'm': m});
    }
    if (phase == LeaguePhase.examClosedWaiting) {
      return l10n.tr('ls_league_countdown_closed');
    }
    if (phase == LeaguePhase.standingsBlurred) {
      return l10n.tr('ls_league_countdown_blurred');
    }
    return l10n.tr('ls_league_countdown_announced');
  }

  Future<bool> _confirmExamRulesDialog(AppLocalizations l10n) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.tr('ls_exam_rules_dialog_title'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('ls_exam_rules_intro'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.tr('ls_exam_rule_1'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('ls_exam_rule_2'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('ls_exam_rule_3'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('ls_exam_rule_4'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('ls_exam_rule_5'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.tr('ls_exam_rules_confirm_btn')),
          ),
        ],
      ),
    );
    return result == true;
  }

  Color _tierColor(String tier) {
    switch (tier) {
      case 'Berlian':
        return const Color(0xFF38BDF8);
      case 'Emas':
        return const Color(0xFFF59E0B);
      case 'Perak':
        return const Color(0xFF94A3B8);
      default:
        return const Color(0xFFCD7F32);
    }
  }

  void _showParticipantProfileSheet(LeagueParticipant p) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final persona = ProfilePersonas.byIndex(p.avatarIndex);
    final country = CountryFlags.byCode(p.countryCode);
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final isResultsRevealed = _phase == LeaguePhase.resultsAnnounced;
    final leagueRepo = ref.read(leagueRepositoryProvider);
    final participantIdx = _standings.indexWhere((e) => e.id == p.id);
    final participantRank = participantIdx == -1 ? 0 : participantIdx + 1;

    final statsData = ref.read(statisticsProvider).asData?.value;
    final meInStandings = _standings.cast<LeagueParticipant?>().firstWhere(
      (e) => e?.isCurrentUser == true,
      orElse: () => null,
    );
    final myStreak = meInStandings?.streakDays ?? statsData?.currentStreak ?? 0;
    final myMastered =
        meInStandings?.masteredCards ??
        (statsData == null
            ? 0
            : (statsData.totalActiveCards - statsData.dueCardsCount).clamp(
                0,
                statsData.totalActiveCards,
              ));
    final myTotalScore = meInStandings?.totalScore ?? 0;

    final localizedTier = LeagueRepository.localizedTierName(p.tierName, l10n);
    final badges = <({String label, Color color})>[
      if (p.streakDays >= 7)
        (
          label: l10n.tr('ls_badge_streak_days', {'n': p.streakDays}),
          color: AppColors.tactileOrange,
        )
      else
        (
          label: l10n.tr('ls_badge_active_learner'),
          color: AppColors.primary,
        ),
      if (p.masteredCards >= 100)
        (
          label: l10n.tr('ls_badge_collector_100'),
          color: const Color(0xFF1CB0F6),
        )
      else
        (
          label: l10n.tr('ls_badge_deck_builder'),
          color: const Color(0xFF1CB0F6),
        ),
      if (p.hasCompletedExam)
        (label: '🎓 ${l10n.leagueExamDone}', color: AppColors.primary),
      if (p.tierName == 'Berlian' || p.tierName == 'Emas')
        (
          label: l10n.tr('ls_badge_tier_league', {'tier': localizedTier}),
          color: _tierColor(p.tierName),
        ),
    ];

    String? zoneLabel;
    Color? zoneColor;
    if (isResultsRevealed && participantRank > 0) {
      if (participantRank <= 3) {
        zoneLabel = l10n.leagueZonePromotion;
        zoneColor = AppColors.primary;
      } else if (participantRank <= 15) {
        zoneLabel = l10n.leagueZoneSafe;
        zoneColor = const Color(0xFF1CB0F6);
      } else {
        zoneLabel = l10n.leagueZoneRelegation;
        zoneColor = AppColors.tactileOrange;
      }
    }

    var selectedCheer = leagueRepo.getGivenCheerThisWeek(p.id);
    var cheerCount = leagueRepo.getCheerCountForParticipant(p);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.88,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ProfilePersonaAvatar(avatarIndex: p.avatarIndex, radius: 36),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (p.isCurrentUser) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            l10n.leagueYouBadge,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProfilePersonaRoleChip(
                    persona: persona,
                    l10n: l10n,
                    customRole: p.profession,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    LeagueRepository.localizedBotBio(p, l10n),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _buildMiniStatChip(
                        '${country.flag} ${country.name}',
                        AppColors.primary,
                      ),
                      _buildMiniStatChip(
                        l10n.tr('ls_chip_tier_league', {'tier': localizedTier}),
                        _tierColor(p.tierName),
                      ),
                      _buildMiniStatChip(
                        '🔥 ${l10n.tr('stats_streak_days', {'n': p.streakDays})}',
                        AppColors.tactileOrange,
                      ),
                      _buildMiniStatChip(
                        '🃏 ${l10n.tr('common_cards_count', {'n': p.masteredCards})}',
                        const Color(0xFF1CB0F6),
                      ),
                      if (zoneLabel != null && zoneColor != null)
                        _buildMiniStatChip(zoneLabel, zoneColor),
                    ],
                  ),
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
                    child: isResultsRevealed
                        ? Row(
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: _buildScoreCol(
                                    l10n.leaguePrepCol,
                                    '${p.prepPoints}',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: _buildScoreCol(
                                    l10n.leagueExamCol,
                                    p.hasCompletedExam
                                        ? '${p.examPoints}'
                                        : l10n.leagueExamPending,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: _buildScoreCol(
                                    l10n.leagueTotalCol,
                                    '${p.totalScore}',
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Text(
                                p.hasCompletedExam
                                    ? l10n.leagueExamDone
                                    : l10n.leagueExamPending,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.hasCompletedExam
                                      ? AppColors.primary
                                      : (isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.leagueScoreHiddenHint,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? AppColors.darkTextMuted
                                      : AppColors.lightTextMuted,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.leagueBadgesTitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: badges
                          .map((b) => _buildMiniStatChip(b.label, b.color))
                          .toList(),
                    ),
                  ),
                  if (!p.isCurrentUser) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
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
                            l10n.leagueHeadToHeadTitle,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildHeadToHeadRow(
                            label: '🔥 ${l10n.tr('ls_h2h_streak')}',
                            myValue: l10n.tr('ls_days_short', {'n': myStreak}),
                            theirValue: l10n.tr('ls_days_short', {
                              'n': p.streakDays,
                            }),
                            isMeAhead: myStreak >= p.streakDays,
                            vsLabel: l10n.tr('ls_vs'),
                          ),
                          const SizedBox(height: 6),
                          _buildHeadToHeadRow(
                            label: '🃏 ${l10n.masteredSuffix}',
                            myValue: '$myMastered',
                            theirValue: '${p.masteredCards}',
                            isMeAhead: myMastered >= p.masteredCards,
                            vsLabel: l10n.tr('ls_vs'),
                          ),
                          if (isResultsRevealed) ...[
                            const SizedBox(height: 6),
                            _buildHeadToHeadRow(
                              label: '🏆 ${l10n.leagueTotalCol}',
                              myValue: '$myTotalScore',
                              theirValue: '${p.totalScore}',
                              isMeAhead: myTotalScore >= p.totalScore,
                              vsLabel: l10n.tr('ls_vs'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.leagueCheerTitle,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '❤️ $cheerCount',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.tactileOrange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in [
                          (key: 'fire', label: l10n.leagueCheerFire),
                          (key: 'clap', label: l10n.leagueCheerClap),
                          (key: 'target', label: l10n.leagueCheerTarget),
                        ])
                          ChoiceChip(
                            label: Text(
                              entry.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selectedCheer == entry.key
                                    ? AppColors.primary
                                    : null,
                              ),
                            ),
                            selected: selectedCheer == entry.key,
                            selectedColor: AppColors.primary.withValues(
                              alpha: 0.16,
                            ),
                            side: BorderSide(
                              color: selectedCheer == entry.key
                                  ? AppColors.primary
                                  : (isDark
                                        ? AppColors.darkBorder
                                        : AppColors.lightBorder),
                            ),
                            onSelected: (_) async {
                              HapticFeedback.selectionClick();
                              final nextKey = selectedCheer == entry.key
                                  ? null
                                  : entry.key;
                              await leagueRepo.setGivenCheerThisWeek(
                                p.id,
                                nextKey,
                              );
                              setSheetState(() {
                                selectedCheer = nextKey;
                                cheerCount =
                                    leagueRepo.getCheerCountForParticipant(p);
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeadToHeadRow({
    required String label,
    required String myValue,
    required String theirValue,
    required bool isMeAhead,
    String vsLabel = 'vs',
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          myValue,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: isMeAhead ? AppColors.primary : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            vsLabel,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          theirValue,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: !isMeAhead ? AppColors.tactileOrange : null,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreCol(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.darkTextSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
      if (next.hasValue &&
          previous?.asData?.value?.uid != next.asData?.value?.uid) {
        _refreshLeagueData();
      }
    });
    ref.listen<int>(profileAvatarIndexProvider, (previous, next) {
      if (previous != next) {
        _refreshLeagueData();
      }
    });
    ref.listen<String>(profileCountryCodeProvider, (previous, next) {
      if (previous != next) {
        _refreshLeagueData();
      }
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final isResultsRevealed = _phase == LeaguePhase.resultsAnnounced;
    final unreadInbox = ref.watch(inboxUnreadCountProvider);
    final statsData = ref.watch(statisticsProvider).asData?.value;
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final leagueRepo = ref.watch(leagueRepositoryProvider);
    final isLoggedIn = leagueRepo.isAccountLoggedIn;

    final availableXp = statsData?.availableXp ?? 0;
    final currentTier = leagueRepo.getTierNameForXp(availableXp);
    final now = DateTime.now();
    final hasSavedQuestions = leagueRepo.getSavedExamQuestions(now).isNotEmpty;
    final isEligibleForExam =
        _eligibleCards >= LeagueRepository.minEligibleCards ||
        hasSavedQuestions;

    final myStandingIdx = _standings.indexWhere((p) => p.isCurrentUser);
    final myRank = myStandingIdx == -1 ? '-' : '#${myStandingIdx + 1}';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.leaguePageTitle,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            Text(
              l10n.tr('ls_league_tier_week', {
                'tier': LeagueRepository.localizedTierName(currentTier, l10n),
                'week': SettingsRepository.isoWeekKey(now),
              }),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _tierColor(currentTier),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.tr('ls_streak_shield_tooltip'),
            onPressed: () => StreakFreezeSheet.show(context),
            icon: const Text('🧊', style: TextStyle(fontSize: 19)),
          ),
          Stack(
            children: [
              IconButton(
                tooltip: l10n.inboxTooltip,
                onPressed: () async {
                  await context.push('/inbox');
                  if (mounted) {
                    _refreshLeagueData();
                  }
                },
                icon: const Icon(Icons.mail_outline_rounded),
              ),
              if (unreadInbox > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshLeagueData,
              child: ResponsiveCenter(
                child: ListView(
                  padding: ResponsiveLayout.pagePadding(
                    context,
                    top: 6,
                    bottom: 32,
                  ),
                  children: [
                  // 1. Liga Opt-in & Jadwal Mingguan Card
                  TactileCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _tierColor(
                                  currentTier,
                                ).withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.emoji_events_rounded,
                                color: _tierColor(currentTier),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _phase == LeaguePhase.examOpen
                                        ? l10n.leaguePhaseExamOpen
                                        : (_phase ==
                                                  LeaguePhase.examClosedWaiting
                                              ? l10n.leaguePhaseClosed
                                              : (_phase ==
                                                        LeaguePhase
                                                            .standingsBlurred
                                                    ? l10n.leaguePhaseBlurred
                                                    : (_phase ==
                                                              LeaguePhase
                                                                  .resultsAnnounced
                                                          ? l10n
                                                                .leaguePhaseAnnounced
                                                          : l10n
                                                                .leaguePhasePrep))),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _countdownLabel(_phase, now, l10n),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _isJoined
                                    ? (isResultsRevealed
                                          ? myRank
                                          : l10n.leagueMysteryPill)
                                    : l10n.leagueSpectator,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _isJoined
                                    ? l10n.leagueJoinedStatus
                                    : (isLoggedIn
                                          ? l10n.leagueNotJoinedStatus
                                          : l10n.leagueGuestStatus),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            TactileButton.green(
                              height: 36,
                              isCompact: true,
                              text: _isJoined
                                  ? l10n.leagueJoinedBtn
                                  : l10n.leagueJoinBtn,
                              onPressed: () async {
                                HapticFeedback.selectionClick();
                                if (_isJoined) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.leagueJoinedStatus),
                                      ),
                                    );
                                  return;
                                }
                                final loggedInNow =
                                    (ref.read(authStateProvider).asData?.value ??
                                        ref
                                            .read(authServiceProvider)
                                            .verifiedCurrentUser) !=
                                    null;
                                if (!loggedInNow) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.tr('ls_league_login_required'),
                                        ),
                                      ),
                                    );
                                  await AuthBottomSheet.show(context);
                                  if (mounted) await _refreshLeagueData();
                                  return;
                                }
                                if (!isEligibleForExam) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.tr(
                                            'ls_league_min_cards_required',
                                            {
                                              'min': LeagueRepository
                                                  .minEligibleCards,
                                            },
                                          ),
                                        ),
                                      ),
                                    );
                                  return;
                                }
                                await leagueRepo.setJoinedThisWeek(true);
                                await _refreshLeagueData();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _showRules = !_showRules),
                          child: Row(
                            children: [
                              Icon(
                                Icons.help_outline_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  _showRules
                                      ? l10n.tr('league_rules_close')
                                      : l10n.tr('league_rules_link'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_showRules) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.lightSurfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              l10n.tr('league_rules_body', {
                                'maxPrep':
                                    SettingsRepository.maxWeeklyPrepPoints,
                              }),
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.45,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. Ujian Liga Sabtu Card
                  TactileCard(
                    accentColor: _phase == LeaguePhase.examOpen
                        ? AppColors.tactileOrange.withValues(alpha: 0.6)
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.psychology_alt_rounded,
                              color: AppColors.tactileOrange,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.tr('league_exam_card_title'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              fit: FlexFit.loose,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isEligibleForExam
                                      ? AppColors.primary.withValues(alpha: 0.14)
                                      : AppColors.tactileOrange.withValues(
                                          alpha: 0.14,
                                        ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isEligibleForExam
                                      ? (hasSavedQuestions &&
                                                _eligibleCards <
                                                    LeagueRepository
                                                        .minEligibleCards
                                            ? l10n.tr('league_saved_pack_ready')
                                            : l10n.tr('league_cards_ready', {
                                                'cards': _eligibleCards,
                                                'decks': _eligibleDecks,
                                              }))
                                      : l10n.tr('league_cards_valid', {
                                          'cards': _eligibleCards,
                                          'min':
                                              LeagueRepository.minEligibleCards,
                                        }),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: isEligibleForExam
                                        ? AppColors.primary
                                        : AppColors.tactileOrange,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_isJoined && !isEligibleForExam && !_examCompleted)
                          Text(
                            l10n.tr('league_exam_desc_joined_need', {
                              'min': LeagueRepository.minEligibleCards,
                            }),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          )
                        else if (_deckNames.isNotEmpty)
                          Text(
                            l10n.tr('league_exam_desc_decks', {
                              'decks':
                                  '${_deckNames.take(5).join(', ')}${_deckNames.length > 5 ? ', ...' : ''}',
                            }),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          )
                        else
                          Text(
                            _examCompleted
                                ? l10n.tr('league_exam_desc_done')
                                : l10n.tr('league_exam_desc_default', {
                                    'min': LeagueRepository.minEligibleCards,
                                  }),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        const SizedBox(height: 14),
                        if (_phase == LeaguePhase.examOpen) ...[
                          if (_examCompleted)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                l10n.tr('league_exam_done_score', {
                                  'score': leagueRepo.getExamScoreThisWeek(now),
                                }),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else
                            TactileButton.green(
                              height: 44,
                              icon: Icons.play_arrow_rounded,
                              text: _isJoined
                                  ? l10n.tr('league_start_exam_btn')
                                  : l10n.tr('league_join_start_exam_btn'),
                              onPressed: !isEligibleForExam
                                  ? null
                                  : () async {
                                      final loggedInNow =
                                          (ref
                                                  .read(authStateProvider)
                                                  .asData
                                                  ?.value ??
                                              ref
                                                  .read(authServiceProvider)
                                                  .verifiedCurrentUser) !=
                                          null;
                                      if (!loggedInNow) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                l10n.tr(
                                                  'ls_league_login_required',
                                                ),
                                              ),
                                            ),
                                          );
                                        await AuthBottomSheet.show(context);
                                        if (mounted) await _refreshLeagueData();
                                        return;
                                      }
                                      final confirmed =
                                          await _confirmExamRulesDialog(l10n);
                                      if (!confirmed || !context.mounted) {
                                        return;
                                      }
                                      if (!_isJoined) {
                                        await leagueRepo.setJoinedThisWeek(
                                          true,
                                        );
                                      }
                                      if (!context.mounted) return;
                                      await context.push('/league-exam');
                                      if (mounted) _refreshLeagueData();
                                    },
                            ),
                        ] else if (_phase == LeaguePhase.registrationAndPrep) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.lightSurfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.lock_clock_rounded, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.tr('league_exam_opens_sat', {
                                      'pts': settingsRepo.getWeeklyPrepPoints(
                                        now,
                                      ),
                                    }),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          TactileButton.blue(
                            height: 40,
                            isCompact: true,
                            icon: Icons.science_rounded,
                            text: l10n.tr('league_sim_exam_btn'),
                            onPressed: !isEligibleForExam
                                ? null
                                : () async {
                                    final confirmed =
                                        await _confirmExamRulesDialog(l10n);
                                    if (!confirmed || !context.mounted) return;
                                    await context.push(
                                      '/league-exam?preview=true',
                                    );
                                    if (mounted) _refreshLeagueData();
                                  },
                          ),
                        ] else if (_phase == LeaguePhase.examClosedWaiting) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.tactileOrange.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              l10n.tr('league_exam_closed_info'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.tactileOrange,
                              ),
                            ),
                          ),
                        ] else if (_phase == LeaguePhase.standingsBlurred) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.tactileYellow.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              l10n.tr('ls_league_blurred_banner'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.tactileOrange,
                              ),
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.tactileYellow.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              l10n.tr('ls_league_announced_banner'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.tactileOrange,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 3. Leaderboard List
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            l10n.tr('league_participants_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _phase == LeaguePhase.standingsBlurred
                                ? l10n.leagueLockedHint
                                : (!isResultsRevealed
                                      ? l10n.leagueMysteryBanner
                                      : l10n.leagueTapHint),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? AppColors.darkTextMuted
                                  : AppColors.lightTextMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  _buildLeaderboardBody(isDark),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildLeaderboardBody(bool isDark) {
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final isResultsRevealed = _phase == LeaguePhase.resultsAnnounced;
    final standingsColumn = Column(
      children: List.generate(_standings.length, (idx) {
        final p = _standings[idx];
        final rank = idx + 1;
        final persona = ProfilePersonas.byIndex(p.avatarIndex);
        final country = CountryFlags.byCode(p.countryCode);
        final isTop3 = isResultsRevealed && rank <= 3;
        final rankBadge = !isResultsRevealed
            ? '•'
            : (rank == 1
                  ? '🥇'
                  : (rank == 2 ? '🥈' : (rank == 3 ? '🥉' : '#$rank')));
        final showEvalAnimation = p.isCurrentUser && _recentlyEvaluatedUser;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () => _showParticipantProfileSheet(p),
            child: TactileCard(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              accentColor: p.isCurrentUser
                  ? AppColors.primary
                  : (isTop3
                        ? AppColors.tactileYellow.withValues(alpha: 0.45)
                        : null),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Text(
                      rankBadge,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isTop3 ? 19 : 13,
                        fontWeight: FontWeight.w900,
                        color: p.isCurrentUser ? AppColors.primary : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ProfilePersonaAvatar(avatarIndex: p.avatarIndex, radius: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              country.flag,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: p.isCurrentUser
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                ),
                              ),
                            ),
                            if (p.isCurrentUser) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  l10n.leagueYouBadge,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 5,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ProfilePersonaRoleChip(
                              persona: persona,
                              compact: true,
                              l10n: l10n,
                              customRole: p.profession,
                            ),
                            if (!showEvalAnimation && !p.hasCompletedExam)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tactileOrange.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l10n.tr('league_not_tested'),
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.tactileOrange,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: showEvalAnimation
                              ? Container(
                                  key: const ValueKey('eval_anim'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.tactileOrange.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    l10n.tr('ls_league_eval_in_progress'),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.tactileOrange,
                                    ),
                                  ),
                                )
                              : Text(
                                  isResultsRevealed
                                      ? (p.hasCompletedExam
                                            ? l10n.tr(
                                                'ls_league_row_stats_done',
                                                {
                                                  'prep': p.prepPoints,
                                                  'exam': p.examPoints,
                                                  'days': p.streakDays,
                                                },
                                              )
                                            : l10n.tr(
                                                'ls_league_row_stats_zero',
                                                {
                                                  'prep': p.prepPoints,
                                                  'days': p.streakDays,
                                                },
                                              ))
                                      : '${p.hasCompletedExam ? l10n.leagueExamDone : l10n.leagueExamPending} • 🔥 ${l10n.tr('ls_days_short', {'n': p.streakDays})}',
                                  key: const ValueKey('normal_stats'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.lightTextMuted,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: showEvalAnimation
                        ? Padding(
                            key: const ValueKey('eval_spinner'),
                            padding: const EdgeInsets.only(right: 4),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.tactileOrange,
                              ),
                            ),
                          )
                        : Text(
                            isResultsRevealed ? '${p.totalScore}' : '🔒',
                            key: ValueKey(
                              'score_${p.id}_${isResultsRevealed ? p.totalScore : 'hidden'}',
                            ),
                            style: TextStyle(
                              fontSize: isResultsRevealed ? 16 : 14,
                              fontWeight: FontWeight.w900,
                              color: isResultsRevealed
                                  ? (p.isCurrentUser
                                        ? AppColors.primary
                                        : (isTop3
                                              ? AppColors.tactileOrange
                                              : null))
                                  : (isDark
                                        ? AppColors.darkTextMuted
                                        : AppColors.lightTextMuted),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );

    if (_phase == LeaguePhase.standingsBlurred) {
      return Stack(
        alignment: Alignment.topCenter,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: AbsorbPointer(child: standingsColumn),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 36, 12, 16),
            child: TactileCard(
              padding: const EdgeInsets.all(20),
              accentColor: AppColors.tactileOrange.withValues(alpha: 0.8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 38)),
                  const SizedBox(height: 8),
                  Text(
                    l10n.tr('ls_league_blur_card_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('ls_league_blur_card_body'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return standingsColumn;
  }
}

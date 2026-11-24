import 'dart:async';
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
import 'package:recall/features/onboarding/presentation/app_tutorial_sheet.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/settings/presentation/streak_freeze_sheet.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _showEditProfileDialog() async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final nameCtrl = TextEditingController(
      text: settingsRepo.getProfileDisplayName(),
    );
    final bioCtrl = TextEditingController(text: settingsRepo.getProfileBio());
    var selectedAvatar = settingsRepo.getProfileAvatarIndex();
    var selectedCountry = settingsRepo.getProfileCountryCode();
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final isDark = Theme.of(dialogCtx).brightness == Brightness.dark;
          final dialogHeight = ResponsiveLayout.dialogHeight(
            dialogCtx,
            ratio: 0.84,
            minHeight: 360.0,
            maxHeight: 640.0,
          );
          final selectedPersona = ProfilePersonas.byIndex(selectedAvatar);

          return Dialog(
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.infinity,
                height: dialogHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.badge_rounded,
                            color: selectedPersona.primaryColor,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.editPublicProfile,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(dialogCtx).pop(false),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: selectedPersona.primaryColor
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selectedPersona.primaryColor
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ProfilePersonaAvatar(
                                      avatarIndex: selectedAvatar,
                                      radius: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${selectedPersona.emoji} ${selectedPersona.localizedTitle(l10n)}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color:
                                                  selectedPersona.primaryColor,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            selectedPersona.localizedSubtitle(
                                              l10n,
                                            ),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors
                                                        .lightTextSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                l10n.selectCountryFlag,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: CountryFlags.all.map((country) {
                                  final isSelected =
                                      selectedCountry == country.code;
                                  return GestureDetector(
                                    onTap: () => setDialogState(
                                      () => selectedCountry = country.code,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primary.withValues(
                                                alpha: 0.16,
                                              )
                                            : (isDark
                                                  ? AppColors
                                                        .darkSurfaceElevated
                                                  : AppColors
                                                        .lightSurfaceElevated),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : (isDark
                                                    ? AppColors.darkBorder
                                                    : AppColors.lightBorder),
                                          width: isSelected ? 1.6 : 1.0,
                                        ),
                                      ),
                                      child: Text(
                                        '${country.flag} ${country.code}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isSelected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                l10n.selectPersona,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              LayoutBuilder(
                                builder: (_, constraints) {
                                  final cols =
                                      constraints.maxWidth >= 290 ? 2 : 1;
                                  const spacing = 8.0;
                                  final itemWidth =
                                      (constraints.maxWidth -
                                          spacing * (cols - 1)) /
                                      cols;
                                  return Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    children: ProfilePersonas.all.map((
                                      persona,
                                    ) {
                                      final active =
                                          selectedAvatar == persona.index;
                                      return SizedBox(
                                        width: itemWidth,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          onTap: () => setDialogState(
                                            () => selectedAvatar = persona.index,
                                          ),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 160,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? persona.primaryColor
                                                        .withValues(alpha: 0.14)
                                                  : (isDark
                                                        ? AppColors
                                                              .darkSurfaceElevated
                                                        : AppColors
                                                              .lightSurfaceElevated),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: active
                                                    ? persona.primaryColor
                                                    : (isDark
                                                          ? AppColors.darkBorder
                                                          : AppColors
                                                                .lightBorder),
                                                width: active ? 1.8 : 1.0,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                ProfilePersonaAvatar(
                                                  avatarIndex: persona.index,
                                                  radius: 17,
                                                  showEmojiBadge: false,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        '${persona.emoji} ${persona.localizedTitle(l10n)}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: active
                                                              ? persona
                                                                    .primaryColor
                                                              : null,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 1),
                                                      Text(
                                                        persona
                                                            .localizedSubtitle(
                                                              l10n,
                                                            ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          height: 1.2,
                                                          color: isDark
                                                              ? AppColors
                                                                    .darkTextMuted
                                                              : AppColors
                                                                    .lightTextMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: nameCtrl,
                                maxLength: 28,
                                decoration: InputDecoration(
                                  labelText: l10n.displayNameLabel,
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: bioCtrl,
                                maxLength: 80,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  labelText: l10n.bioLabel,
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogCtx).pop(false),
                            child: Text(l10n.cancel),
                          ),
                          const SizedBox(width: 8),
                          TactileButton.green(
                            height: 38,
                            isCompact: true,
                            text: l10n.save,
                            onPressed: () async {
                              await settingsRepo.setProfileDisplayName(
                                nameCtrl.text,
                              );
                              await settingsRepo.setProfileBio(bioCtrl.text);
                              await ref
                                  .read(profileAvatarIndexProvider.notifier)
                                  .setAvatarIndex(selectedAvatar);
                              await ref
                                  .read(profileCountryCodeProvider.notifier)
                                  .setCountryCode(selectedCountry);
                              unawaited(
                                ref
                                    .read(leagueRepositoryProvider)
                                    .pushLeagueStateToCloud(),
                              );
                              if (dialogCtx.mounted) {
                                Navigator.of(dialogCtx).pop(true);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
    bioCtrl.dispose();
    if (saved == true && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final leagueRepo = ref.watch(leagueRepositoryProvider);
    final statsData = ref.watch(statisticsProvider).asData?.value;
    final isPremium = ref.watch(isPremiumProvider);
    final unreadInbox = ref.watch(inboxUnreadCountProvider);

    final displayName = settingsRepo.getProfileDisplayName();
    final bio = settingsRepo.getProfileBio();
    final avatarIdx = ref.watch(profileAvatarIndexProvider);
    final countryCode = ref.watch(profileCountryCodeProvider);
    final country = CountryFlags.byCode(countryCode);
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final persona = ProfilePersonas.byIndex(avatarIdx);
    final availableXp = statsData?.availableXp ?? 0;
    final tierName = LeagueRepository.localizedTierName(
      leagueRepo.getTierNameForXp(availableXp),
      l10n,
    );
    final leagueScore = leagueRepo.isJoinedThisWeek()
        ? settingsRepo.getWeeklyPrepPoints() +
            leagueRepo.getExamScoreThisWeek()
        : 0;
    final masteredCards = statsData == null
        ? 0
        : (statsData.totalActiveCards - statsData.dueCardsCount).clamp(
            0,
            statsData.totalActiveCards,
          );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 18,
        title: Text(
          l10n.profileTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                tooltip: l10n.inboxTooltip,
                onPressed: () async {
                  await context.push('/inbox');
                  if (mounted) {
                    ref.read(inboxUnreadCountProvider.notifier).refresh();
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
          IconButton(
            key: ref.watch(tutorialTargetKeysProvider).profileSettingsKey,
            tooltip: l10n.settingsTooltip,
            onPressed: () {
              HapticFeedback.selectionClick();
              context.push('/settings');
            },
            icon: const Icon(Icons.settings_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: ResponsiveLayout.pagePadding(context, top: 6, bottom: 32),
          children: [
            // 1. Kartu Profil Publik (terlihat oleh peserta lain di Liga)
            TactileCard(
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProfilePersonaAvatar(
                        avatarIndex: avatarIdx,
                        radius: 32,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  country.flag,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (isPremium
                                            ? AppColors.tactileOrange
                                            : AppColors.primary)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isPremium
                                        ? l10n.tr('common_pro')
                                        : l10n.tr('common_free'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: isPremium
                                          ? AppColors.tactileOrange
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              bio == 'Belajar konsisten setiap hari di Recall.'
                                  ? l10n.tr('ls_default_profile_bio')
                                  : bio,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ProfilePersonaRoleChip(
                                  persona: persona,
                                  l10n: l10n,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.tactileYellow.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    l10n.tr('profile_league_badge', {
                                      'tier': tierName,
                                    }),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.tactileOrange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showEditProfileDialog,
                          icon: const Icon(Icons.edit_rounded, size: 16),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.editPublicProfile,
                              maxLines: 1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TactileButton.blue(
                          height: 40,
                          isCompact: true,
                          icon: Icons.settings_rounded,
                          text: l10n.settingsTitle,
                          onPressed: () => context.push('/settings'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. Ringkasan Statistik Publik
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    '🔥 ${l10n.tr('common_days_count', {'n': statsData?.currentStreak ?? 0})}',
                    l10n.tr('profile_stat_active_streak'),
                    AppColors.tactileOrange,
                    isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatBox(
                    '⭐ $availableXp XP',
                    l10n.tr('profile_stat_total_exp'),
                    AppColors.primary,
                    isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    '🏆 $leagueScore',
                    l10n.tr('profile_stat_weekly_league'),
                    const Color(0xFFF59E0B),
                    isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildStatBox(
                    '🃏 $masteredCards',
                    l10n.tr('profile_stat_mastered_cards'),
                    const Color(0xFF1CB0F6),
                    isDark,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // 3. Perisai Streak & Penukaran EXP (Dipindah ke luar Pengaturan)
            ConsistentSection(
              title: l10n.tr('profile_streak_wallet_section'),
              children: const [StreakFreezeBannerCard()],
            ),

            const SizedBox(height: 22),

            // 4. Kotak Masuk & Pengaturan Sistem
            ConsistentSection(
              title: l10n.tr('profile_comms_system_section'),
              children: [
                ConsistentListTile(
                  title: l10n.tr('profile_inbox_title'),
                  subtitle: unreadInbox > 0
                      ? l10n.tr('profile_inbox_unread', {'n': unreadInbox})
                      : l10n.tr('profile_inbox_sub'),
                  leadingIcon: Icons.mail_rounded,
                  leadingIconColor: AppColors.tactileOrange,
                  trailing: unreadInbox > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unreadInbox',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await context.push('/inbox');
                    if (mounted) {
                      ref.read(inboxUnreadCountProvider.notifier).refresh();
                    }
                  },
                ),
                const SizedBox(height: 10),
                ConsistentListTile(
                  title: l10n.tutorialTitle,
                  subtitle: l10n.tutorialSubtitle,
                  leadingIcon: Icons.menu_book_rounded,
                  leadingIconColor: const Color(0xFF00A2D3),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => AppTutorialSheet.show(context),
                ),
                const SizedBox(height: 10),
                ConsistentListTile(
                  title: l10n.tr('profile_system_settings_title'),
                  subtitle: l10n.tr('profile_system_settings_sub'),
                  leadingIcon: Icons.settings_rounded,
                  leadingIconColor: AppColors.primary,
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(
    String value,
    String label,
    Color color,
    bool isDark,
  ) {
    return TactileCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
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
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/deck_file_service.dart';
import 'package:recall/core/services/notification_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/rewarded_ad_dialog.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/onboarding/presentation/app_tutorial_sheet.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/settings/presentation/auth_bottom_sheet.dart';
import 'package:recall/features/settings/presentation/cloud_sync_manager_screen.dart';
import 'package:recall/features/settings/presentation/feedback_bottom_sheet.dart';
import 'package:recall/features/settings/presentation/premium_upgrade_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late String _algorithm;
  late bool _reminderEnabled;
  late String _reminderTime;
  late int _dailyGoal;
  late bool _autoTts;

  @override
  void initState() {
    super.initState();
    final settingsRepo = ref.read(settingsRepositoryProvider);
    _algorithm = settingsRepo.getAlgorithm();
    _reminderEnabled = settingsRepo.isReminderEnabled();
    _reminderTime = settingsRepo.getReminderTime();
    _dailyGoal = settingsRepo.getDailyReviewGoal();
    _autoTts = settingsRepo.isAutoTtsEnabled();
  }

  @override
  Widget build(BuildContext context) {
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final decksAsync = ref.watch(decksStreamProvider);
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalCards = decksAsync.when(
      data: (decks) => decks.fold<int>(0, (sum, deck) => sum + deck.totalCards),
      loading: () => 0,
      error: (_, _) => 0,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.settingsTitle,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // 0. Profil Akun & Status Langganan Recall Pro
          _buildUserProfileAndPremiumCard(context, ref, isDark, l10n),
          const SizedBox(height: 16),

          // 1. Target Belajar & Metode SRS
          ConsistentSection(
            title: l10n.tr('set_srs_section'),
            children: [
              ConsistentListTile(
                title: l10n.tr('set_daily_goal'),
                subtitle: totalCards == 0
                    ? l10n.tr('dash_no_cards_yet')
                    : l10n.tr('set_daily_goal_sub', {
                        'done': math.min(_dailyGoal, totalCards),
                        'total': totalCards,
                      }),
                leadingIcon: Icons.flag_rounded,
                leadingIconColor: AppColors.accent,
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: totalCards == 0
                    ? null
                    : () => _editDailyGoal(totalCards),
              ),
              const SizedBox(height: 10),
              TactileCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _buildAlgorithmOption(
                      context,
                      title: l10n.tr('set_sm2_title'),
                      subtitle: l10n.tr('set_sm2_sub'),
                      icon: Icons.timeline_rounded,
                      algorithmId: 'sm2',
                      isSelected: _algorithm == 'sm2',
                      onTap: () async {
                        setState(() => _algorithm = 'sm2');
                        await settingsRepo.setAlgorithm('sm2');
                        HapticFeedback.selectionClick();
                        if (mounted) {
                          final currentL10n = AppLocalizations.forCode(
                            ref.read(appLocaleProvider).languageCode,
                          );
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                currentL10n.tr('sp_algo_sm2_selected'),
                              ),
                              duration: const Duration(milliseconds: 1500),
                            ),
                          );
                        }
                      },
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                    _buildAlgorithmOption(
                      context,
                      title: l10n.tr('set_fsrs_title'),
                      subtitle: l10n.tr('set_fsrs_sub'),
                      icon: Icons.trending_up_rounded,
                      algorithmId: 'fsrs',
                      isSelected: _algorithm == 'fsrs',
                      onTap: () async {
                        setState(() => _algorithm = 'fsrs');
                        await settingsRepo.setAlgorithm('fsrs');
                        HapticFeedback.selectionClick();
                        if (mounted) {
                          final currentL10n = AppLocalizations.forCode(
                            ref.read(appLocaleProvider).languageCode,
                          );
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                currentL10n.tr('sp_algo_fsrs_selected'),
                              ),
                              duration: const Duration(milliseconds: 1500),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 2. Pengingat & Audio (TTS)
          ConsistentSection(
            title: l10n.tr('set_reminder_section'),
            children: [
              TactileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr('set_daily_reminder'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _reminderEnabled
                                    ? l10n.tr('sp_reminder_active_at', {
                                        'time': _reminderTime,
                                      })
                                    : l10n.tr('set_reminder_off'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _reminderEnabled,
                          onChanged: (val) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final currentL10n = AppLocalizations.forCode(
                              ref.read(appLocaleProvider).languageCode,
                            );
                            if (val) {
                              final allowed = await NotificationService.instance
                                  .requestPermission();
                              if (!allowed) {
                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        currentL10n.tr(
                                          'sp_notif_perm_required',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return;
                              }
                              final parts = _reminderTime.split(':');
                              await NotificationService.instance.scheduleDaily(
                                hour: int.parse(parts[0]),
                                minute: int.parse(parts[1]),
                                languageCode: ref
                                    .read(appLocaleProvider)
                                    .languageCode,
                              );
                            } else {
                              await NotificationService.instance.cancelDaily();
                            }
                            if (!mounted) return;
                            setState(() => _reminderEnabled = val);
                            await settingsRepo.setReminderEnabled(val);
                            HapticFeedback.selectionClick();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    val
                                        ? currentL10n.tr(
                                            'sp_reminder_scheduled',
                                            {'time': _reminderTime},
                                          )
                                        : currentL10n.tr(
                                            'sp_reminder_disabled',
                                          ),
                                  ),
                                  duration: const Duration(milliseconds: 1500),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                    if (_reminderEnabled) ...[
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () => _showTimePicker(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    color: AppColors.primary,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.tr('sp_reminder_time_label', {
                                      'time': _reminderTime,
                                    }),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.primary.withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: TactileButton.blue(
                          height: 40,
                          isCompact: true,
                          icon: Icons.notifications_active_rounded,
                          text: l10n.tr('sp_test_notif_btn'),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final currentL10n = AppLocalizations.forCode(
                              ref.read(appLocaleProvider).languageCode,
                            );
                            final allowed = await NotificationService.instance
                                .requestPermission();
                            if (!allowed) {
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      currentL10n.tr(
                                        'sp_notif_denied_settings',
                                      ),
                                    ),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              }
                              return;
                            }
                            try {
                              await NotificationService.instance
                                  .showTestNotification(
                                    languageCode: ref
                                        .read(appLocaleProvider)
                                        .languageCode,
                                  );
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      currentL10n.tr('sp_test_notif_sent'),
                                    ),
                                    backgroundColor: AppColors.primary,
                                    duration: const Duration(
                                      milliseconds: 2500,
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      currentL10n.tr('sp_test_notif_failed', {
                                        'err': '$e',
                                      }),
                                    ),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TactileCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('set_auto_tts'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.tr('set_auto_tts_sub'),
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _autoTts,
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) async {
                        setState(() => _autoTts = val);
                        await settingsRepo.setAutoTtsEnabled(val);
                        HapticFeedback.selectionClick();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 3. Tampilan
          ConsistentSection(
            title: l10n.appearanceSectionTitle,
            children: [
              TactileCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _buildThemeOption(
                      context,
                      title: l10n.themeLight,
                      subtitle: l10n.themeLightSub,
                      icon: Icons.light_mode_rounded,
                      optionColor: const Color(0xFF22C55E),
                      isSelected:
                          ref.watch(visualThemeProvider) ==
                          AppVisualTheme.light,
                      onTap: () => _setVisualTheme(AppVisualTheme.light),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                    _buildThemeOption(
                      context,
                      title: l10n.themeTwilight,
                      subtitle: l10n.themeTwilightSub,
                      icon: Icons.wb_twilight_rounded,
                      optionColor: const Color(0xFFFF9F43),
                      isSelected:
                          ref.watch(visualThemeProvider) ==
                          AppVisualTheme.twilight,
                      onTap: () => _setVisualTheme(AppVisualTheme.twilight),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                    _buildThemeOption(
                      context,
                      title: l10n.themeDark,
                      subtitle: l10n.themeDarkSub,
                      icon: Icons.dark_mode_rounded,
                      optionColor: const Color(0xFF8FAFC6),
                      isSelected:
                          ref.watch(visualThemeProvider) == AppVisualTheme.dark,
                      onTap: () => _setVisualTheme(AppVisualTheme.dark),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                    _buildThemeOption(
                      context,
                      title: l10n.themeAutoTime,
                      subtitle: l10n.themeAutoTimeSub,
                      icon: Icons.schedule_rounded,
                      optionColor: const Color(0xFFF59E0B),
                      isSelected:
                          ref.watch(visualThemeProvider) ==
                          AppVisualTheme.autoTime,
                      onTap: () => _setVisualTheme(AppVisualTheme.autoTime),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                    _buildThemeOption(
                      context,
                      title: l10n.themeSystem,
                      subtitle: l10n.themeSystemSub,
                      icon: Icons.settings_brightness_rounded,
                      optionColor: const Color(0xFF00A2D3),
                      isSelected:
                          ref.watch(visualThemeProvider) ==
                          AppVisualTheme.system,
                      onTap: () => _setVisualTheme(AppVisualTheme.system),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 4. Bahasa Aplikasi
          Builder(
            builder: (ctx) {
              final currentLocale = ref.watch(appLocaleProvider);
              final currentLang = AppLocalizations.optionForCode(
                currentLocale.languageCode,
              );
              return ConsistentSection(
                title: l10n.languageSectionTitle,
                children: [
                  ConsistentListTile(
                    title: l10n.languageTileTitle,
                    subtitle:
                        '${currentLang.flag} ${currentLang.nativeName} (${currentLang.englishName})',
                    leadingIcon: Icons.language_rounded,
                    leadingIconColor: AppColors.primary,
                    onTap: () => _showLanguagePickerSheet(ctx),
                  ),
                  ConsistentListTile(
                    title: l10n.autoDetectLocale,
                    subtitle: l10n.autoDetectLocaleSub,
                    leadingIcon: Icons.my_location_rounded,
                    leadingIconColor: const Color(0xFF00A2D3),
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      final deviceLocale =
                          WidgetsBinding.instance.platformDispatcher.locale;
                      final detected = await settingsRepo
                          .detectAndApplyDeviceLocale(deviceLocale);
                      await ref
                          .read(appLocaleProvider.notifier)
                          .setLanguageCode(detected.languageCode);
                      await ref
                          .read(profileCountryCodeProvider.notifier)
                          .setCountryCode(detected.countryCode);
                      if (!ctx.mounted) return;
                      final opt = AppLocalizations.optionForCode(
                        detected.languageCode,
                      );
                      final detectedL10n = AppLocalizations.forCode(
                        detected.languageCode,
                      );
                      ScaffoldMessenger.of(ctx)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              detectedL10n.tr('sp_locale_detected', {
                                'flag': opt.flag,
                                'name': opt.nativeName,
                                'country': detected.countryCode,
                              }),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                    },
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),

          // 5. Kecerdasan Buatan (AI) & Kuota
          ConsistentSection(
            title: l10n.aiSectionTitle,
            children: [
              ConsistentListTile(
                title: l10n.aiQuotaTitle,
                subtitle: () {
                  ref.watch(aiQuotaRevisionProvider);
                  return _buildAiQuotaSubtitle(
                    settingsRepo,
                    ref.watch(isPremiumProvider),
                  );
                }(),
                leadingIcon: Icons.auto_awesome_rounded,
                leadingIconColor: AppColors.primary,
                onTap: () {
                  final isPremium = ref.read(isPremiumProvider);
                  if (!isPremium) {
                    PremiumUpgradeDialog.show(context);
                  }
                },
              ),
              if (!ref.watch(isPremiumProvider)) ...[
                () {
                  ref.watch(aiQuotaRevisionProvider);
                  final canClaimAdQuota =
                      settingsRepo.canClaimRewardedAiQuota();
                  if (!canClaimAdQuota) {
                    return ConsistentListTile(
                      title: l10n.tr('set_add_ai_quota', {
                        'n': SettingsRepository.rewardedAdAiQuotaBonus,
                      }),
                      subtitle: l10n.tr('set_add_ai_quota_max_sub', {
                        'max': SettingsRepository.maxFreeDailyAiQuota,
                      }),
                      leadingIcon: Icons.check_circle_rounded,
                      leadingIconColor: AppColors.primary,
                      onTap: () => PremiumUpgradeDialog.show(context),
                    );
                  }
                  return ConsistentListTile(
                    title: l10n.tr('set_add_ai_quota', {
                      'n': SettingsRepository.rewardedAdAiQuotaBonus,
                    }),
                    subtitle: l10n.tr('set_add_ai_quota_sub', {
                      'n': SettingsRepository.rewardedAdAiQuotaBonus,
                    }),
                    leadingIcon: Icons.play_circle_fill_rounded,
                    leadingIconColor: AppColors.tactileOrange,
                    onTap: () async {
                      if (!settingsRepo.canClaimRewardedAiQuota()) return;
                      final earned = await RewardedAdDialog.show(
                        context,
                        rewardQuotaAmount:
                            SettingsRepository.rewardedAdAiQuotaBonus,
                      );
                      if (!mounted || !earned) return;
                      await settingsRepo.grantRewardedAiQuota();
                      ref.read(aiQuotaRevisionProvider.notifier).bump();
                      if (!mounted) return;
                      setState(() {});
                      final currentL10n = AppLocalizations.forCode(
                        ref.read(appLocaleProvider).languageCode,
                      );
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            currentL10n.tr('sp_ai_quota_added', {
                              'n': SettingsRepository.rewardedAdAiQuotaBonus,
                            }),
                          ),
                        ),
                      );
                    },
                  );
                }(),
              ],
            ],
          ),

          const SizedBox(height: 24),

          // 6. Data & Cadangan
          ConsistentSection(
            title: l10n.dataBackupTitle,
            children: [
              ConsistentListTile(
                title: l10n.cloudSyncTitle,
                subtitle: _buildLastSyncSubtitle(
                  isPro: ref.watch(isPremiumProvider),
                ),
                leadingIcon: Icons.cloud_sync_rounded,
                leadingIconColor: AppColors.primary,
                trailing: ref.watch(isPremiumProvider)
                    ? null
                    : Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          l10n.tr('common_pro'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppColors.accent,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                onTap: _handleCloudSync,
              ),
              ConsistentListTile(
                title: l10n.tr('set_export_all'),
                subtitle: l10n.tr('sp_export_all_sub'),
                leadingIcon: Icons.upload_file_rounded,
                leadingIconColor: AppColors.tactileBlue,
                onTap: _exportBackup,
              ),
              ConsistentListTile(
                title: l10n.tr('set_import_backup'),
                subtitle: l10n.tr('sp_import_backup_sub'),
                leadingIcon: Icons.download_rounded,
                leadingIconColor: AppColors.tactileGreen,
                onTap: _importBackup,
              ),
              ConsistentListTile(
                title: l10n.tr('set_delete_all'),
                subtitle: l10n.tr('sp_delete_all_sub'),
                leadingIcon: Icons.delete_forever_rounded,
                leadingIconColor: AppColors.error,
                onTap: _confirmDeleteAllLearningData,
              ),
              if (ref.watch(authStateProvider).asData?.value != null)
                ConsistentListTile(
                  title: l10n.tr('set_delete_account'),
                  subtitle: l10n.tr('sp_delete_account_sub'),
                  leadingIcon: Icons.person_remove_rounded,
                  leadingIconColor: AppColors.error,
                  onTap: _confirmDeleteAccount,
                ),
            ],
          ),

          const SizedBox(height: 24),

          // 7. Tentang Aplikasi
          ConsistentSection(
            title: l10n.tr('set_about'),
            children: [
              ConsistentListTile(
                title: l10n.tr('it_start_tour_btn'),
                subtitle: l10n.tr('it_cta_banner_sub'),
                leadingIcon: Icons.explore_rounded,
                leadingIconColor: AppColors.primary,
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(interactiveTutorialProvider.notifier).startTour();
                },
              ),
              ConsistentListTile(
                title: l10n.tutorialTitle,
                subtitle: l10n.tutorialSubtitle,
                leadingIcon: Icons.menu_book_rounded,
                leadingIconColor: const Color(0xFF00A2D3),
                onTap: () => AppTutorialSheet.show(
                  context,
                  onLaunchInteractiveStep: (step) {
                    if (mounted) {
                      Navigator.of(context).pop();
                      ref
                          .read(interactiveTutorialProvider.notifier)
                          .startAtStep(step);
                    }
                  },
                ),
              ),
              ConsistentListTile(
                title: l10n.tr('set_version'),
                subtitle: 'Recall Flashcards',
                leadingIcon: Icons.info_rounded,
                leadingIconColor: AppColors.primary,
                trailing: Text(
                  'v1.0.0',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                  ),
                ),
              ),
              ConsistentListTile(
                title: l10n.tr('set_privacy'),
                subtitle: l10n.tr('sp_privacy_sub'),
                leadingIcon: Icons.privacy_tip_rounded,
                leadingIconColor: AppColors.tactileBlue,
                onTap: () => _showLegalDialog(
                  l10n.tr('set_privacy'),
                  l10n.tr('sp_privacy_body'),
                ),
              ),
              ConsistentListTile(
                title: l10n.tr('set_terms'),
                subtitle: l10n.tr('sp_terms_sub'),
                leadingIcon: Icons.description_rounded,
                leadingIconColor: AppColors.tactileOrange,
                onTap: () => _showLegalDialog(
                  l10n.tr('set_terms'),
                  l10n.tr('sp_terms_body'),
                ),
              ),
              ConsistentListTile(
                title: l10n.tr('set_contact'),
                subtitle: l10n.tr('sp_contact_sub'),
                leadingIcon: Icons.mail_rounded,
                leadingIconColor: AppColors.tactilePurple,
                onTap: () => FeedbackBottomSheet.show(context),
              ),
            ],
          ),

          const SizedBox(height: 80), // Extra padding for bottom nav
        ],
      ),
    );
  }

  void _setVisualTheme(AppVisualTheme theme) {
    HapticFeedback.selectionClick();
    ref.read(visualThemeProvider.notifier).setVisualTheme(theme);
  }

  Widget _buildThemeOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color optionColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: optionColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: optionColor),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
            if (isSelected)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: optionColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlgorithmOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required String algorithmId,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = algorithmId == 'sm2'
        ? AppColors.tactileBlue
        : AppColors.tactileGreen;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: accentColor),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
            if (isSelected)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTimePicker() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        DateTime.parse('2000-01-01 $_reminderTime:00'),
      ),
    );

    if (time != null && mounted) {
      final formattedTime =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      setState(() => _reminderTime = formattedTime);
      await ref.read(settingsRepositoryProvider).setReminderTime(formattedTime);
      if (_reminderEnabled) {
        await NotificationService.instance.scheduleDaily(
          hour: time.hour,
          minute: time.minute,
          languageCode: ref.read(appLocaleProvider).languageCode,
        );
      }
      HapticFeedback.selectionClick();
      if (mounted) {
        final l10n = AppLocalizations.forCode(
          ref.read(appLocaleProvider).languageCode,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.tr('sp_reminder_time_updated', {'time': formattedTime}),
            ),
            duration: const Duration(milliseconds: 1500),
          ),
        );
      }
    }
  }

  Future<void> _exportBackup() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.tr('sp_export_sheet_title'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.tr('sp_export_sheet_sub'),
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 16),
              _buildBackupExportOption(
                sheetContext: sheetContext,
                isDark: isDark,
                icon: Icons.backup_rounded,
                iconColor: AppColors.tactileBlue,
                title: l10n.tr('sp_export_recall_title'),
                subtitle: l10n.tr('sp_export_recall_sub'),
                onExecute: () => DeckFileService.exportFullBackupFile(
                  settingsRepo: ref.read(settingsRepositoryProvider),
                ),
              ),
              const SizedBox(height: 10),
              _buildBackupExportOption(
                sheetContext: sheetContext,
                isDark: isDark,
                icon: Icons.collections_bookmark_rounded,
                iconColor: AppColors.accent,
                title: l10n.tr('sp_export_colpkg_title'),
                subtitle: l10n.tr('sp_export_colpkg_sub'),
                onExecute: () => DeckFileService.exportCollectionAsColpkgFile(
                  db: ref.read(databaseProvider),
                  asApkg: false,
                ),
              ),
              const SizedBox(height: 10),
              _buildBackupExportOption(
                sheetContext: sheetContext,
                isDark: isDark,
                icon: Icons.archive_rounded,
                iconColor: AppColors.primary,
                title: l10n.tr('sp_export_apkg_title'),
                subtitle: l10n.tr('sp_export_apkg_sub'),
                onExecute: () => DeckFileService.exportCollectionAsColpkgFile(
                  db: ref.read(databaseProvider),
                  asApkg: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackupExportOption({
    required BuildContext sheetContext,
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Future<void> Function() onExecute,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : AppColors.lightSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: iconColor),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: isDark
                ? AppColors.darkTextPrimary
                : AppColors.lightTextPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        onTap: () async {
          Navigator.pop(sheetContext);
          try {
            await onExecute();
          } catch (e) {
            if (mounted) {
              final l10n = AppLocalizations.forCode(
                ref.read(appLocaleProvider).languageCode,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.tr('sp_export_failed', {'err': '$e'})),
                ),
              );
            }
          }
        },
      ),
    );
  }

  String _buildLastSyncSubtitle({required bool isPro}) {
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    if (!isPro) {
      return l10n.tr('sp_sync_pro_only_sub');
    }
    final iso = ref.read(cloudSyncServiceProvider).getLastSyncTimeIso();
    if (iso == null) {
      return l10n.tr('sp_sync_ready_sub');
    }
    final dt = DateTime.tryParse(iso);
    if (dt == null) {
      return l10n.tr('sp_sync_ready_sub');
    }
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return l10n.tr('sp_sync_last_time', {
      'date': '${local.day}/${local.month}/${local.year} $hh:$mm',
    });
  }

  Future<void> _promptCloudSyncProUpgrade() async {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.tr('sp_sync_pro_only_snack'))),
    );
    await PremiumUpgradeDialog.show(context);
  }

  Future<void> _handleCloudSync() async {
    var isPro = ref.read(isPremiumProvider);
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) {
      if (!isPro) {
        await _promptCloudSyncProUpgrade();
        return;
      }
      await AuthBottomSheet.show(context);
      return;
    }

    if (!isPro) {
      isPro = await ref
          .read(premiumServiceProvider)
          .checkUserPremiumStatus(user.uid);
      if (isPro) {
        ref.read(isPremiumProvider.notifier).setPremium(true);
      }
    }

    if (!mounted) {
      return;
    }

    if (!isPro) {
      await _promptCloudSyncProUpgrade();
      return;
    }

    HapticFeedback.lightImpact();
    await CloudSyncManagerScreen.show(context, userId: user.uid);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _importBackup() async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    try {
      final picked = result.files.single;
      String json;
      if (picked.path != null && File(picked.path!).existsSync()) {
        json = await File(picked.path!).readAsString();
      } else if (picked.bytes != null) {
        json = utf8.decode(picked.bytes!);
      } else {
        throw FormatException(l10n.tr('sp_file_unreadable'));
      }

      final count = await ref
          .read(settingsRepositoryProvider)
          .importFromJson(json);
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('sp_import_success', {'n': count}))),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('sp_backup_unreadable'))),
        );
      }
    }
  }

  Future<void> _confirmDeleteAllLearningData() async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.tr('sp_delete_all_confirm_title')),
        content: Text(l10n.tr('sp_delete_all_confirm_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.tr('sp_delete_all_btn'),
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(settingsRepositoryProvider).deleteAllLearningData();
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.tr('sp_delete_all_done'))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.tr('sp_delete_all_failed', {'err': '$error'})),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.tr('sp_delete_account_confirm_title')),
        content: Text(l10n.tr('sp_delete_account_confirm_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.tr('sp_delete_account_btn'),
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(premiumServiceProvider).deleteUserCloudData(user.uid);
      await ref.read(settingsRepositoryProvider).deleteAllLearningData();
      await ref.read(authServiceProvider).deleteAccount();
      ref.read(isPremiumProvider.notifier).setPremium(false);
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('sp_delete_account_done'))),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        final msg = e.code == 'requires-recent-login'
            ? l10n.tr('sp_delete_account_reauth')
            : l10n.tr('sp_delete_account_failed', {'err': e.message ?? e.code});
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.tr('sp_delete_account_failed', {'err': '$e'})),
          ),
        );
      }
    }
  }

  Future<void> _editDailyGoal(int maxCards) async {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    var selectedGoal = _dailyGoal.clamp(1, maxCards);
    final target = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.tr('set_daily_goal')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.tr('sp_daily_goal_per_day', {'n': selectedGoal}),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(l10n.tr('sp_daily_goal_max_hint', {'n': maxCards})),
              Slider(
                value: selectedGoal.toDouble(),
                min: 1,
                max: maxCards.toDouble(),
                divisions: maxCards > 1 ? maxCards - 1 : null,
                label: '$selectedGoal',
                onChanged: (value) =>
                    setDialogState(() => selectedGoal = value.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, selectedGoal),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
    if (target == null) {
      return;
    }
    try {
      await ref.read(settingsRepositoryProvider).setDailyReviewGoal(target);
      if (!mounted) return;
      setState(() => _dailyGoal = target);
      ref.read(dailyGoalProvider.notifier).setGoal(target);
    } on ArgumentError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message.toString())));
      }
    }
  }

  String _buildAiQuotaSubtitle(SettingsRepository repo, bool isPremium) {
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final remaining = repo.getRemainingAiQuota(isPremium: isPremium);
    final limit = repo.getEffectiveDailyAiLimit(isPremium: isPremium);
    final tierLabel = isPremium ? l10n.tr('common_pro') : l10n.tr('common_free');
    return l10n.tr('set_ai_quota_sub', {
      'rem': remaining,
      'lim': limit,
      'tier': tierLabel,
    });
  }

  Future<void> _showLegalDialog(String title, String content) {
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(content, style: const TextStyle(height: 1.45)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.tr('common_close')),
          ),
        ],
      ),
    );
  }

  Widget _buildUserProfileAndPremiumCard(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    AppLocalizations l10n,
  ) {
    final authUser = ref.watch(authStateProvider).asData?.value;
    final isPremium = ref.watch(isPremiumProvider);
    final hasPhoto =
        authUser?.photoURL != null && authUser!.photoURL!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPremium
              ? AppColors.primary.withValues(alpha: 0.6)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: isPremium ? 1.6 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isPremium
                ? AppColors.primary.withValues(alpha: 0.18)
                : Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: isPremium ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Baris Info User
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? const Color(0xFF16252C)
                      : const Color(0xFFE2E8F0),
                  border: Border.all(
                    color: isPremium
                        ? AppColors.primary
                        : (isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder),
                    width: 2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasPhoto
                    ? Image.network(
                        authUser.photoURL!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.person_rounded,
                          size: 28,
                          color: AppColors.primary,
                        ),
                      )
                    : Icon(
                        authUser != null
                            ? Icons.verified_user_rounded
                            : Icons.person_outline_rounded,
                        size: 28,
                        color: authUser != null
                            ? AppColors.primary
                            : AppColors.darkTextSecondary,
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            authUser?.displayName ??
                                (authUser?.email != null
                                    ? authUser!.email!.split('@').first
                                    : l10n.tr('set_guest')),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isPremium
                                ? AppColors.primary
                                : (isDark
                                      ? const Color(0xFF1E2E36)
                                      : const Color(0xFFE2E8F0)),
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
                                  ? const Color(0xFF041E15)
                                  : (isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      authUser?.email ?? l10n.tr('set_guest_sub'),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (authUser != null)
                IconButton(
                  tooltip: l10n.tr('sp_logout'),
                  onPressed: () async {
                    HapticFeedback.lightImpact();
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(l10n.tr('sp_logout_confirm_title')),
                        content: Text(l10n.tr('sp_logout_confirm_body')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(l10n.cancel),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(l10n.tr('sp_logout')),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await ref.read(authServiceProvider).signOut();
                    }
                  },
                  icon: Icon(
                    Icons.logout_rounded,
                    size: 20,
                    color: AppColors.error,
                  ),
                )
              else
                TextButton(
                  onPressed: () => AuthBottomSheet.show(context),
                  child: Text(
                    l10n.tr('auth_login_btn'),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Banner Shortcut Premium / Pro
          GestureDetector(
            onTap: () => PremiumUpgradeDialog.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: isPremium
                      ? [
                          AppColors.primary.withValues(alpha: 0.16),
                          const Color(0xFF00D2FF).withValues(alpha: 0.16),
                        ]
                      : [
                          const Color(0xFF00E599).withValues(alpha: 0.12),
                          const Color(0xFF00E599).withValues(alpha: 0.04),
                        ],
                ),
                border: Border.all(
                  color: isPremium
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPremium
                        ? Icons.verified_rounded
                        : Icons.workspace_premium_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPremium
                              ? l10n.tr('sp_pro_features_active')
                              : l10n.tr('set_upgrade_pro'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        Text(
                          isPremium
                              ? PremiumUpgradeDialog.formatExpiryLabel(
                                  ref
                                      .read(isPremiumProvider.notifier)
                                      .currentExpiry,
                                  l10n,
                                )
                              : l10n.tr('set_upgrade_pro_sub'),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showLanguagePickerSheet(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentCode = ref.read(appLocaleProvider).languageCode;
    final l10n = AppLocalizations.forCode(currentCode);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Icon(Icons.language_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.languageTileTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: AppLocalizations.supportedLanguages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) {
                    final lang = AppLocalizations.supportedLanguages[idx];
                    final isSelected = lang.code == currentCode;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        await ref
                            .read(appLocaleProvider.notifier)
                            .setLanguageCode(lang.code);
                        if (_reminderEnabled) {
                          final parts = _reminderTime.split(':');
                          if (parts.length == 2) {
                            await NotificationService.instance.scheduleDaily(
                              hour: int.tryParse(parts[0]) ?? 20,
                              minute: int.tryParse(parts[1]) ?? 0,
                              languageCode: lang.code,
                            );
                          }
                        }
                        if (sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                        }
                        if (mounted) {
                          final nextL10n = AppLocalizations.forCode(lang.code);
                          ScaffoldMessenger.of(this.context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  nextL10n.tr('sp_language_changed', {
                                    'lang': '${lang.flag} ${lang.nativeName}',
                                  }),
                                ),
                                duration: const Duration(milliseconds: 1600),
                              ),
                            );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.14)
                              : (isDark
                                    ? AppColors.darkSurfaceElevated
                                    : AppColors.lightSurfaceElevated),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : (isDark
                                      ? AppColors.darkBorder
                                      : AppColors.lightBorder),
                            width: isSelected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              lang.flag,
                              style: const TextStyle(fontSize: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.nativeName,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    lang.englishName,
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
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

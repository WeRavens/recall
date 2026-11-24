import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/groq_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/rewarded_ad_dialog.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/dashboard/presentation/widgets/mascot_video_widget.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/settings/presentation/premium_upgrade_dialog.dart';

class GeneratedCardDraft {
  String front;
  String back;
  bool isSelected;

  GeneratedCardDraft({
    required this.front,
    required this.back,
    this.isSelected = true,
  });
}

class SmartGeneratorScreen extends ConsumerStatefulWidget {
  final String? initialDeckId;

  const SmartGeneratorScreen({super.key, this.initialDeckId});

  @override
  ConsumerState<SmartGeneratorScreen> createState() =>
      _SmartGeneratorScreenState();
}

class _SmartGeneratorScreenState extends ConsumerState<SmartGeneratorScreen> {
  final TextEditingController _notesCtrl = TextEditingController();
  String? _selectedDeckId;
  String _generatorEngine = 'standard'; // 'standard' | 'ai'
  String _mode = 'definition'; // 'definition', 'cloze'
  int _cardCountOption = 0; // 0 = Otomatis, 5 = 5 Kartu, 10 = 10 Kartu
  List<GeneratedCardDraft> _drafts = [];
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _selectedDeckId = widget.initialDeckId;
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final isPremium = ref.read(isPremiumProvider);
    _generatorEngine = settingsRepo.canUseAi(isPremium: isPremium)
        ? 'ai'
        : 'standard';
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<String?> _getAuthToken() async {
    try {
      final user = ref.read(authStateProvider).asData?.value;
      return await user?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _generateCards() async {
    final l10n = AppLocalizations.of(context);
    final text = _notesCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tr('sg_paste_first')),
        ),
      );
      return;
    }

    final settingsRepo = ref.read(settingsRepositoryProvider);
    final isPremium = ref.read(isPremiumProvider);
    final useStandardGenerator = _generatorEngine == 'standard';

    String? authToken;
    if (!useStandardGenerator && GroqService.proxyEndpoint.isNotEmpty) {
      authToken = await _getAuthToken();
      if (!mounted) return;
      if (authToken == null || authToken.trim().isEmpty) {
        final loginAction = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.tr('sg_login_title')),
            content: Text(l10n.tr('sg_login_body')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'close'),
                child: Text(l10n.tr('common_close')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'standard'),
                child: Text(l10n.tr('sg_use_standard')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, 'login'),
                child: Text(l10n.tr('sg_login_now')),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (loginAction == 'standard') {
          setState(() => _generatorEngine = 'standard');
          await _generateCards();
        } else if (loginAction == 'login') {
          context.push('/settings');
        }
        return;
      }
    }

    if (!useStandardGenerator && !settingsRepo.canUseAi(isPremium: isPremium)) {
      if (mounted) {
        final canClaimAd =
            !isPremium && settingsRepo.canClaimRewardedAiQuota();
        final action = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.tr('sg_quota_empty_title')),
            content: Text(
              isPremium
                  ? l10n.tr('sg_quota_empty_pro', {
                      'limit': settingsRepo.getEffectiveDailyAiLimit(
                        isPremium: true,
                      ),
                    })
                  : (canClaimAd
                        ? l10n.tr('sg_quota_empty_free', {
                            'limit': settingsRepo.getEffectiveDailyAiLimit(
                              isPremium: false,
                            ),
                            'bonus': SettingsRepository.rewardedAdAiQuotaBonus,
                          })
                        : l10n.tr('sg_quota_empty_free_max', {
                            'limit': SettingsRepository.maxFreeDailyAiQuota,
                          })),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'standard'),
                child: Text(l10n.tr('sg_use_standard')),
              ),
              if (!isPremium)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'pro'),
                  child: Text(l10n.tr('sg_upgrade_pro')),
                ),
              if (canClaimAd)
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'ad'),
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 18),
                  label: Text(
                    l10n.tr('sg_watch_ad', {
                      'bonus': SettingsRepository.rewardedAdAiQuotaBonus,
                    }),
                  ),
                ),
            ],
          ),
        );
        if (!mounted) return;
        if (action == 'standard') {
          setState(() => _generatorEngine = 'standard');
        } else if (action == 'pro') {
          PremiumUpgradeDialog.show(context);
          return;
        } else if (action == 'ad' && settingsRepo.canClaimRewardedAiQuota()) {
          final earned = await RewardedAdDialog.show(
            context,
            rewardQuotaAmount: SettingsRepository.rewardedAdAiQuotaBonus,
          );
          if (!mounted) return;
          if (earned) {
            await settingsRepo.grantRewardedAiQuota();
            ref.read(aiQuotaRevisionProvider.notifier).bump();
            if (!mounted) return;
            setState(() {});
          } else {
            return;
          }
        } else {
          return;
        }
      } else {
        return;
      }
    }

    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() => _isGenerating = true);
    HapticFeedback.mediumImpact();

    try {
      final runOffline = _generatorEngine == 'standard';
      authToken = runOffline ? null : (authToken ?? await _getAuthToken());
      var aiSucceeded = false;
      final results = await GroqService.extractFlashcardsFromText(
        text: text,
        mode: _mode,
        cardCount: _cardCountOption,
        authToken: authToken,
        forceOffline: runOffline,
        languageCode: ref.read(appLocaleProvider).languageCode,
        onRemoteSuccess: runOffline
            ? null
            : () {
                aiSucceeded = true;
              },
      );

      if (!runOffline && aiSucceeded) {
        await settingsRepo.incrementAiUsage();
      }

      if (!mounted) return;

      final drafts = results
          .map(
            (r) => GeneratedCardDraft(
              front: r['front'] ?? '',
              back: r['back'] ?? '',
              isSelected: true,
            ),
          )
          .where((d) => d.front.isNotEmpty && d.back.isNotEmpty)
          .toList();

      setState(() {
        _drafts = drafts;
        _isGenerating = false;
      });

      if (drafts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('sg_no_cards_extracted'))),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.tr('sg_extracted_ok', {'n': drafts.length})),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isGenerating = false);
      final rawMsg = e.toString().replaceFirst('Bad state: ', '').trim();
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.tr('sg_ai_failed_title')),
          content: Text(
            rawMsg.isEmpty ? l10n.tr('sg_ai_failed_body') : rawMsg,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'retry'),
              child: Text(l10n.tr('st_try_again')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'standard'),
              child: Text(l10n.tr('sg_use_standard')),
            ),
          ],
        ),
      );
      if (action == 'retry' && mounted) {
        await _generateCards();
      } else if (action == 'standard' && mounted) {
        setState(() => _generatorEngine = 'standard');
        await _generateCards();
      }
    }
  }

  Future<void> _saveCards() async {
    final l10n = AppLocalizations.of(context);
    final selected = _drafts.where((d) => d.isSelected).toList();
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sg_select_one_card'))),
      );
      return;
    }

    if (_selectedDeckId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sg_select_deck_first'))),
      );
      return;
    }

    final cardRepo = ref.read(flashcardsRepositoryProvider);
    int saved = 0;
    int skipped = 0;

    for (final d in selected) {
      if (d.front.trim().isNotEmpty && d.back.trim().isNotEmpty) {
        try {
          await cardRepo.createFlashcard(
            deckId: _selectedDeckId!,
            front: d.front.trim(),
            back: d.back.trim(),
            tagNames: ['ai-generated'],
          );
          saved++;
        } on ArgumentError {
          skipped++;
        }
      }
    }

    ref.invalidate(decksStreamProvider);
    ref.invalidate(statisticsProvider);

    if (mounted) {
      final message = skipped > 0
          ? l10n.tr('sg_saved_skipped', {'saved': saved, 'skipped': skipped})
          : l10n.tr('sg_saved_ok', {'saved': saved});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.primary),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final decksAsync = ref.watch(decksStreamProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final isPremium = ref.watch(isPremiumProvider);
    ref.watch(aiQuotaRevisionProvider);
    final remainingQuota = settingsRepo.getRemainingAiQuota(
      isPremium: isPremium,
    );
    final dailyLimit = settingsRepo.getEffectiveDailyAiLimit(
      isPremium: isPremium,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          l10n.tr('sg_title'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Instructions Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).tr('sg_intro_banner'),
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.black.withValues(alpha: 0.25)
                                      : Colors.white.withValues(alpha: 0.75),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  _generatorEngine == 'standard'
                                      ? AppLocalizations.of(
                                          context,
                                        ).tr('sg_engine_standard_badge')
                                      : AppLocalizations.of(
                                          context,
                                        ).tr('sg_quota_badge', {
                                          'rem': remainingQuota,
                                          'lim': dailyLimit,
                                          'tier': isPremium
                                              ? AppLocalizations.of(
                                                  context,
                                                ).tr('common_pro')
                                              : AppLocalizations.of(
                                                  context,
                                                ).tr('common_free'),
                                        }),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              if (!isPremium &&
                                  _generatorEngine == 'ai' &&
                                  settingsRepo.canClaimRewardedAiQuota())
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () async {
                                    if (!settingsRepo
                                        .canClaimRewardedAiQuota()) {
                                      return;
                                    }
                                    final earned = await RewardedAdDialog.show(
                                      context,
                                      rewardQuotaAmount: SettingsRepository
                                          .rewardedAdAiQuotaBonus,
                                    );
                                    if (!mounted || !earned) return;
                                    await settingsRepo.grantRewardedAiQuota();
                                    ref
                                        .read(aiQuotaRevisionProvider.notifier)
                                        .bump();
                                    if (!mounted) return;
                                    setState(() {});
                                      ScaffoldMessenger.of(
                                        this.context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            l10n.tr('st_sg_quota_added', {
                                              'n': SettingsRepository
                                                  .rewardedAdAiQuotaBonus,
                                            }),
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.tactileOrange
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.tactileOrange
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Text(
                                        '🎬 ${l10n.tr('sg_watch_ad_chip', {'n': SettingsRepository.rewardedAdAiQuotaBonus})}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.tactileOrange,
                                        ),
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
              ),

              const SizedBox(height: 14),

              // Pilihan Mesin Generator
              Text(
                AppLocalizations.of(context).tr('sg_choose_engine'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.darkTextMuted
                      : AppColors.lightTextMuted,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildEngineOption(
                      isDark: isDark,
                      selected: _generatorEngine == 'standard',
                      icon: Icons.bolt_rounded,
                      title: AppLocalizations.of(context).tr('sg_std_title'),
                      subtitle: AppLocalizations.of(context).tr('sg_std_sub'),
                      onTap: () =>
                          setState(() => _generatorEngine = 'standard'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildEngineOption(
                      isDark: isDark,
                      selected: _generatorEngine == 'ai',
                      icon: Icons.auto_awesome_rounded,
                      title: AppLocalizations.of(context).tr('sg_ai_title'),
                      subtitle: AppLocalizations.of(context).tr('sg_ai_sub'),
                      onTap: () => setState(() => _generatorEngine = 'ai'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Deck Selector
              decksAsync.when(
                data: (deckList) {
                  if (deckList.isEmpty) {
                    return Text(l10n.tr('st_sg_create_deck_first'));
                  }
                  _selectedDeckId ??= deckList.first.deck.id;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F1A1F)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedDeckId,
                        decoration: InputDecoration(
                          labelText: l10n.tr('sg_deck_target_label'),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        items: deckList.map((d) {
                          return DropdownMenuItem<String>(
                            value: d.deck.id,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.folder_outlined,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  d.deck.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _selectedDeckId = val),
                      ),
                    ),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),

              const SizedBox(height: 16),

              // Tipe Format Flashcard
              Text(
                AppLocalizations.of(context).tr('sg_card_format'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.darkTextMuted
                      : AppColors.lightTextMuted,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_mode == 'definition')
                          Icon(Icons.check, size: 15, color: Color(0xFF041E15)),
                        if (_mode == 'definition') const SizedBox(width: 4),
                        Text(
                          l10n.tr('st_sg_mode_definition'),
                          style: TextStyle(
                            color: _mode == 'definition'
                                ? const Color(0xFF041E15)
                                : (isDark ? Colors.white : Colors.black87),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    selected: _mode == 'definition',
                    selectedColor: AppColors.primary,
                    onSelected: (val) => setState(() => _mode = 'definition'),
                  ),
                  ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_mode == 'cloze')
                          const Icon(
                            Icons.check,
                            size: 15,
                            color: Color(0xFF041E15),
                          ),
                        if (_mode == 'cloze') const SizedBox(width: 4),
                        Text(
                          l10n.tr('st_sg_mode_cloze'),
                          style: TextStyle(
                            color: _mode == 'cloze'
                                ? const Color(0xFF041E15)
                                : (isDark ? Colors.white : Colors.black87),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    selected: _mode == 'cloze',
                    selectedColor: AppColors.primary,
                    onSelected: (val) => setState(() => _mode = 'cloze'),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Pilihan Jumlah Kartu
              Text(
                l10n.tr('sg_card_count'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.darkTextMuted
                      : AppColors.lightTextMuted,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCountChip(
                    label: l10n.tr('st_sg_count_auto'),
                    value: 0,
                  ),
                  _buildCountChip(
                    label: l10n.tr('st_sg_count_cards', {'n': 5}),
                    value: 5,
                  ),
                  _buildCountChip(
                    label: l10n.tr('st_sg_count_cards', {'n': 10}),
                    value: 10,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Notes Input Field
              TextField(
                controller: _notesCtrl,
                maxLines: 8,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 14,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  hintText: l10n.tr('st_sg_notes_hint'),
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                    fontSize: 13.5,
                  ),
                  labelText: AppLocalizations.of(context).tr('sg_notes_label'),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF0F1A1F)
                      : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Tombol Ekstrak
              TactileButton.green(
                height: 48,
                onPressed: _isGenerating ? null : _generateCards,
                icon: Icons.bolt_rounded,
                text: AppLocalizations.of(context).tr('sg_extract_btn'),
              ),

              const SizedBox(height: 24),

              // Drafts Preview List
              if (_drafts.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        l10n.tr('st_sg_extracted_header', {
                          'sel': _drafts.where((d) => d.isSelected).length,
                          'total': _drafts.length,
                        }),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final allSelected = _drafts.every((d) => d.isSelected);
                        setState(() {
                          for (final d in _drafts) {
                            d.isSelected = !allSelected;
                          }
                        });
                      },
                      child: Text(
                        _drafts.every((d) => d.isSelected)
                            ? l10n.tr('st_sg_deselect_all')
                            : l10n.tr('st_sg_select_all'),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ..._drafts.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final draft = entry.value;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F1A1F) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: draft.isSelected
                            ? AppColors.primary.withValues(alpha: 0.5)
                            : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: draft.isSelected,
                          activeColor: AppColors.primary,
                          checkColor: const Color(0xFF041E15),
                          onChanged: (val) {
                            setState(() => draft.isSelected = val ?? false);
                          },
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                initialValue: draft.front,
                                maxLines: null,
                                decoration: InputDecoration(
                                  labelText: l10n.tr('dlg_front_label'),
                                  isDense: true,
                                ),
                                onChanged: (val) => draft.front = val,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                initialValue: draft.back,
                                maxLines: null,
                                decoration: InputDecoration(
                                  labelText: l10n.tr('dlg_back_label'),
                                  isDense: true,
                                ),
                                onChanged: (val) => draft.back = val,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: AppColors.error,
                          ),
                          onPressed: () {
                            setState(() => _drafts.removeAt(idx));
                          },
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16),
                TactileButton.blue(
                  height: 48,
                  onPressed: _saveCards,
                  icon: Icons.save_rounded,
                  text: l10n.tr('st_sg_save_selected', {
                    'n': _drafts.where((d) => d.isSelected).length,
                  }),
                ),
                const SizedBox(height: 36),
              ],
            ],
          ),

          // Loading Overlay dengan Maskot Thinking
          if (_isGenerating)
            Container(
              color: Colors.black.withValues(alpha: 0.75),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF142128) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                        child: MascotVideoWidget(size: 100),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.tr('st_sg_loading_title'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.tr('st_sg_loading_sub'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 120,
                        child: LinearProgressIndicator(
                          color: AppColors.primary,
                          backgroundColor: Color(0xFF1B2B33),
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

  Widget _buildCountChip({required String label, required int value}) {
    final isSelected = _cardCountOption == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
          color: isSelected
              ? const Color(0xFF041E15)
              : (isDark ? Colors.white : Colors.black87),
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.accent,
      onSelected: (val) {
        if (val) {
          setState(() => _cardCountOption = value);
        }
      },
    );
  }

  Widget _buildEngineOption({
    required bool isDark,
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final borderColor = selected
        ? AppColors.primary
        : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
    final bgColor = selected
        ? AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.10)
        : (isDark ? const Color(0xFF0F1A1F) : const Color(0xFFF8FAFC));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected
                  ? AppColors.primary
                  : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? AppColors.primary
                          : (isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';

class _TutorialChapter {
  final String emoji;
  final String tabLabel;
  final String title;
  final String summary;
  final List<String> steps;
  final String tip;
  final Color accent;

  const _TutorialChapter({
    required this.emoji,
    required this.tabLabel,
    required this.title,
    required this.summary,
    required this.steps,
    required this.tip,
    required this.accent,
  });
}

class AppTutorialSheet extends ConsumerStatefulWidget {
  final int initialPage;
  final ValueChanged<InteractiveTutorialStepId>? onLaunchInteractiveStep;

  const AppTutorialSheet({
    super.key,
    this.initialPage = 0,
    this.onLaunchInteractiveStep,
  });

  static Future<void> show(
    BuildContext context, {
    int initialPage = 0,
    ValueChanged<InteractiveTutorialStepId>? onLaunchInteractiveStep,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppTutorialSheet(
        initialPage: initialPage,
        onLaunchInteractiveStep: onLaunchInteractiveStep,
      ),
    );
  }

  @override
  ConsumerState<AppTutorialSheet> createState() => _AppTutorialSheetState();
}

class _AppTutorialSheetState extends ConsumerState<AppTutorialSheet> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialPage.clamp(0, 4);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_TutorialChapter> _chaptersFor(AppLocalizations l10n) {
    return [
      _TutorialChapter(
        emoji: '🗂️',
        tabLabel: l10n.tr('sp_tut_c1_tab'),
        title: l10n.tr('sp_tut_c1_title'),
        summary: l10n.tr('sp_tut_c1_summary'),
        steps: [
          l10n.tr('sp_tut_c1_s1'),
          l10n.tr('sp_tut_c1_s2'),
          l10n.tr('sp_tut_c1_s3'),
        ],
        tip: l10n.tr('sp_tut_c1_tip'),
        accent: const Color(0xFF22C55E),
      ),
      _TutorialChapter(
        emoji: '⚡',
        tabLabel: l10n.tr('sp_tut_c2_tab'),
        title: l10n.tr('sp_tut_c2_title'),
        summary: l10n.tr('sp_tut_c2_summary'),
        steps: [
          l10n.tr('sp_tut_c2_s1'),
          l10n.tr('sp_tut_c2_s2'),
          l10n.tr('sp_tut_c2_s3'),
        ],
        tip: l10n.tr('sp_tut_c2_tip'),
        accent: const Color(0xFF00A2D3),
      ),
      _TutorialChapter(
        emoji: '🔥',
        tabLabel: l10n.tr('sp_tut_c3_tab'),
        title: l10n.tr('sp_tut_c3_title'),
        summary: l10n.tr('sp_tut_c3_summary'),
        steps: [
          l10n.tr('sp_tut_c3_s1'),
          l10n.tr('sp_tut_c3_s2'),
          l10n.tr('sp_tut_c3_s3'),
        ],
        tip: l10n.tr('sp_tut_c3_tip'),
        accent: const Color(0xFFFF9F43),
      ),
      _TutorialChapter(
        emoji: '🏆',
        tabLabel: l10n.tr('sp_tut_c4_tab'),
        title: l10n.tr('sp_tut_c4_title'),
        summary: l10n.tr('sp_tut_c4_summary'),
        steps: [
          l10n.tr('sp_tut_c4_s1'),
          l10n.tr('sp_tut_c4_s2'),
          l10n.tr('sp_tut_c4_s3'),
        ],
        tip: l10n.tr('sp_tut_c4_tip'),
        accent: const Color(0xFFA855F7),
      ),
      _TutorialChapter(
        emoji: '🌍',
        tabLabel: l10n.tr('sp_tut_c5_tab'),
        title: l10n.tr('sp_tut_c5_title'),
        summary: l10n.tr('sp_tut_c5_summary'),
        steps: [
          l10n.tr('sp_tut_c5_s1'),
          l10n.tr('sp_tut_c5_s2'),
          l10n.tr('sp_tut_c5_s3'),
        ],
        tip: l10n.tr('sp_tut_c5_tip'),
        accent: const Color(0xFF10B981),
      ),
    ];
  }

  void _goToPage(int index) {
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _launchInteractiveStep(InteractiveTutorialStepId step) {
    HapticFeedback.lightImpact();
    final customHandler = widget.onLaunchInteractiveStep;
    final notifier = ref.read(interactiveTutorialProvider.notifier);
    Navigator.of(context).pop();
    if (customHandler != null) {
      customHandler(step);
    } else {
      notifier.startAtStep(step);
    }
  }

  InteractiveTutorialStepId _stepForChapter(int chapterIndex) {
    switch (chapterIndex) {
      case 0:
        return InteractiveTutorialStepId.decksAndAi;
      case 1:
        return InteractiveTutorialStepId.practiceFlip;
      case 2:
        return InteractiveTutorialStepId.stats;
      case 3:
        return InteractiveTutorialStepId.league;
      case 4:
      default:
        return InteractiveTutorialStepId.profileSettings;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langCode = ref.watch(appLocaleProvider).languageCode;
    final l10n = AppLocalizations.forCode(langCode);
    final chapters = _chaptersFor(l10n);
    final active = chapters[_currentIndex];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: active.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        active.emoji,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tutorialTitle,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            l10n.tutorialSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                    IconButton(
                      tooltip: l10n.tr('common_close'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () =>
                      _launchInteractiveStep(InteractiveTutorialStepId.welcome),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.16),
                          AppColors.accent.withValues(alpha: 0.12),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Color(0xFF041E15),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr('it_cta_banner_title'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.tr('it_cta_banner_sub'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.3,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: chapters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final ch = chapters[idx];
                    final isSelected = idx == _currentIndex;
                    return ChoiceChip(
                      label: Text(
                        '${ch.emoji} ${ch.tabLabel}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isSelected ? ch.accent : null,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: ch.accent.withValues(alpha: 0.15),
                      side: BorderSide(
                        color: isSelected
                            ? ch.accent
                            : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder),
                      ),
                      onSelected: (_) => _goToPage(idx),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: chapters.length,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (_, idx) {
                    final ch = chapters[idx];
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: ch.accent.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: ch.accent.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ch.title,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: ch.accent,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ch.summary,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          for (var s = 0; s < ch.steps.length; s++) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: ch.accent.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${s + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      color: ch.accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    ch.steps[s],
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.45,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (s < ch.steps.length - 1)
                              const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.lightSurfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('💡', style: TextStyle(fontSize: 15)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    ch.tip,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ch.accent,
                                side: BorderSide(
                                  color: ch.accent.withValues(alpha: 0.55),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () =>
                                  _launchInteractiveStep(_stepForChapter(idx)),
                              icon: Icon(
                                idx == 1
                                    ? Icons.touch_app_rounded
                                    : Icons.explore_rounded,
                                size: 17,
                              ),
                              label: Text(
                                idx == 1
                                    ? l10n.tr('it_try_practice_btn')
                                    : l10n.tr('it_open_tab_btn'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    if (_currentIndex > 0)
                      TextButton(
                        onPressed: () => _goToPage(_currentIndex - 1),
                        child: Text(l10n.tutorialPrev),
                      )
                    else
                      const SizedBox(width: 72),
                    const Spacer(),
                    Row(
                      children: List.generate(
                        chapters.length,
                        (idx) => Container(
                          width: idx == _currentIndex ? 18 : 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          decoration: BoxDecoration(
                            color: idx == _currentIndex
                                ? active.accent
                                : (isDark
                                      ? AppColors.darkBorder
                                      : AppColors.lightBorder),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    TactileButton.green(
                      height: 38,
                      isCompact: true,
                      text: _currentIndex == chapters.length - 1
                          ? l10n.tutorialFinish
                          : l10n.tutorialNext,
                      onPressed: () {
                        if (_currentIndex < chapters.length - 1) {
                          _goToPage(_currentIndex + 1);
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

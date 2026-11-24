import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/features/onboarding/presentation/app_tutorial_sheet.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _fadeController;
  int _currentPage = 0;

  List<Map<String, String>> _buildPages(AppLocalizations l10n) => [
    {
      'title': 'Learn it. Remember it. Master it.',
      'subtitle': l10n.tr('onb_p1_sub'),
      'description': l10n.tr('onb_p1_desc'),
      'icon': '🧠',
    },
    {
      'title': 'Active Recall',
      'subtitle': l10n.tr('onb_p2_sub'),
      'description': l10n.tr('onb_p2_desc'),
      'icon': '⚡',
    },
    {
      'title': 'Spaced Repetition & Offline',
      'subtitle': l10n.tr('onb_p3_sub'),
      'description': l10n.tr('onb_p3_desc'),
      'icon': '🚀',
    },
    {
      'title': l10n.tr('onb_p4_title'),
      'subtitle': l10n.tr('onb_p4_sub'),
      'description': l10n.tr('onb_p4_desc'),
      'icon': '🧭',
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding({
    bool startInteractiveTour = true,
    InteractiveTutorialStepId? initialStep,
  }) async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    await settingsRepo.setOnboardingCompleted(true);
    if (initialStep == null &&
        startInteractiveTour &&
        !settingsRepo.isInteractiveTutorialCompleted()) {
      await settingsRepo.setPendingInteractiveTour(true);
    } else if (initialStep != null) {
      await settingsRepo.setPendingInteractiveTour(false);
    }
    if (mounted) {
      context.go('/home');
      if (initialStep != null) {
        ref.read(interactiveTutorialProvider.notifier).startAtStep(initialStep);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final pages = _buildPages(l10n);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TextButton(
                  onPressed: () =>
                      _completeOnboarding(startInteractiveTour: false),
                  child: Text(
                    l10n.tr('onb_skip'),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages.length,
                onPageChanged: (idx) {
                  setState(() => _currentPage = idx);
                  _fadeController.forward(from: 0.0);
                },
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return FadeTransition(
                    opacity: _fadeController,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.95, end: 1.0).animate(
                        CurvedAnimation(
                          parent: _fadeController,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                            Hero(
                              tag: 'icon_$index',
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.15,
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.3,
                                    ),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.2,
                                      ),
                                      offset: const Offset(0, 8),
                                      blurRadius: 20,
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  page['icon']!,
                                  style: TextStyle(fontSize: 52),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            SlideTransition(
                              position:
                                  Tween(
                                    begin: const Offset(0, 0.2),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: _fadeController,
                                      curve: Curves.easeOutCubic,
                                    ),
                                  ),
                              child: Column(
                                children: [
                                  Text(
                                    page['subtitle']!,
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    page['title']!,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          height: 1.3,
                                        ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    page['description']!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
                                      fontSize: 15,
                                      height: 1.6,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (i) => GestureDetector(
                    onTap: () {
                      _pageController.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOutCubic,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: _currentPage == i ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == i
                            ? AppColors.primary
                            : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder),
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: _currentPage == i
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.4,
                                  ),
                                  offset: const Offset(0, 2),
                                  blurRadius: 8,
                                ),
                              ]
                            : [],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_currentPage == pages.length - 1) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => AppTutorialSheet.show(
                          context,
                          onLaunchInteractiveStep: (step) => _completeOnboarding(
                            startInteractiveTour: true,
                            initialStep: step,
                          ),
                        ),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: Text(l10n.tutorialTitle),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < pages.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOutCubic,
                          );
                        } else {
                          _completeOnboarding();
                        }
                      },
                      child: Text(
                        _currentPage == pages.length - 1
                            ? l10n.tr('onb_start_now')
                            : l10n.tr('onb_next'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

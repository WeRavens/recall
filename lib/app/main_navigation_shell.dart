import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/widgets/improved_bottom_navigation.dart';
import 'package:recall/features/decks/presentation/deck_editor_dialog.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_overlay.dart';

class MainNavigationShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  const MainNavigationShell({
    super.key,
    required this.navigationShell,
    required this.children,
  });

  @override
  ConsumerState<MainNavigationShell> createState() =>
      _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<MainNavigationShell> {
  late final PageController _pageController;
  String? _lastWidgetSignature;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: widget.navigationShell.currentIndex,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      OsIntegrationService.instance.initialize(
        onSharedText: _handleQuickAddText,
      );
      var pendingTour = false;
      try {
        pendingTour = ref
            .read(settingsRepositoryProvider)
            .isPendingInteractiveTour();
      } catch (_) {}
      if (pendingTour) {
        try {
          await ref
              .read(settingsRepositoryProvider)
              .setPendingInteractiveTour(false);
        } catch (_) {}
        if (mounted && !ref.read(interactiveTutorialProvider).isActive) {
          ref.read(interactiveTutorialProvider.notifier).startTour();
        }
      } else if (mounted) {
        final activeTut = ref.read(interactiveTutorialProvider);
        if (activeTut.isActive) {
          final targetTab = activeTut.currentStep.targetTabIndex;
          if (targetTab != widget.navigationShell.currentIndex) {
            ref.read(activeTabIndexProvider.notifier).setIndex(targetTab);
            widget.navigationShell.goBranch(targetTab, initialLocation: false);
          }
          if (_pageController.hasClients &&
              _pageController.page?.round() != targetTab) {
            _pageController.jumpToPage(targetTab);
          }
        }
      }
    });
  }

  Future<void> _handleQuickAddText(String text) async {
    if (!mounted) return;
    final decksRepo = ref.read(decksRepositoryProvider);
    final cardsRepo = ref.read(flashcardsRepositoryProvider);

    var decks = await decksRepo.watchDecksWithCounts(onlyRootDecks: true).first;
    if (decks.isEmpty) {
      final l10n = AppLocalizations.forCode(
        ref.read(appLocaleProvider).languageCode,
      );
      await decksRepo.createDeck(
        l10n.tr('sp_quick_notes_title'),
        description: l10n.tr('sp_quick_notes_desc'),
      );
      decks = await decksRepo.watchDecksWithCounts(onlyRootDecks: true).first;
    }

    if (!mounted) return;
    await CardEditorDialog.show(
      context: context,
      deckList: decks,
      initialQuestion: text,
      onSave: ({
        required deckId,
        required front,
        required back,
        required tags,
      }) async {
        await cardsRepo.createFlashcard(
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

  @override
  void didUpdateWidget(covariant MainNavigationShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.navigationShell.currentIndex !=
        oldWidget.navigationShell.currentIndex) {
      if (_pageController.hasClients &&
          _pageController.page?.round() !=
              widget.navigationShell.currentIndex) {
        _pageController.animateToPage(
          widget.navigationShell.currentIndex,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateOwnDeckFromTutorial() async {
    if (!mounted) return;
    DeckEntry? createdDeck;
    await DeckEditorDialog.show(
      context: context,
      onSave: ({
        required name,
        groupName,
        required description,
        required coverImagePath,
        parentId,
      }) async {
        createdDeck = await ref.read(decksRepositoryProvider).createDeck(
              name,
              parentId: parentId,
              groupName: groupName ?? 'Umum',
              description: description,
              coverImagePath: coverImagePath,
            );
        ref.invalidate(decksStreamProvider);
      },
    );
    if (createdDeck != null && mounted) {
      await DeckEditorDialog.showOpenCreatedDeckPrompt(context, createdDeck!);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<InteractiveTutorialState>(interactiveTutorialProvider, (
      prev,
      next,
    ) {
      if (!next.isActive) return;
      final targetTab = next.currentStep.targetTabIndex;
      if (targetTab != widget.navigationShell.currentIndex) {
        ref.read(activeTabIndexProvider.notifier).setIndex(targetTab);
        widget.navigationShell.goBranch(targetTab, initialLocation: false);
      }
      if (_pageController.hasClients &&
          _pageController.page?.round() != targetTab) {
        _pageController.animateToPage(
          targetTab,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final targetKeys = ref.watch(tutorialTargetKeysProvider);
    final decksData = ref.watch(decksStreamProvider).asData?.value;
    final statsData = ref.watch(statisticsProvider).asData?.value;
    if (decksData != null && statsData != null) {
      final dueCount = decksData.fold<int>(0, (sum, d) => sum + d.dueCards);
      final totalCards = decksData.fold<int>(
        0,
        (sum, d) => sum + d.totalCards,
      );
      final streakDays = statsData.currentStreak;
      final signature = '$dueCount:$streakDays:$totalCards';
      if (_lastWidgetSignature != signature) {
        _lastWidgetSignature = signature;
        OsIntegrationService.instance.updateHomeWidget(
          dueCount: dueCount,
          streakDays: streakDays,
          totalCards: totalCards,
        );
      }
    }

    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.transparent,
          body: PageView(
            controller: _pageController,
            physics: const ClampingScrollPhysics(),
            children: widget.children,
            onPageChanged: (index) {
              if (index != widget.navigationShell.currentIndex) {
                HapticFeedback.selectionClick();
                ref.read(activeTabIndexProvider.notifier).setIndex(index);
                widget.navigationShell.goBranch(index, initialLocation: false);
              }
            },
          ),
          bottomNavigationBar: ImprovedBottomNavigation(
            selectedIndex: widget.navigationShell.currentIndex,
            itemKeys: [
              targetKeys.navHomeKey,
              targetKeys.navDecksKey,
              targetKeys.navLeagueKey,
              targetKeys.navStatsKey,
              targetKeys.navProfileKey,
            ],
            onNavigate: (index) {
              HapticFeedback.selectionClick();
              ref.read(activeTabIndexProvider.notifier).setIndex(index);
              widget.navigationShell.goBranch(
                index,
                initialLocation: index == widget.navigationShell.currentIndex,
              );
              if (_pageController.hasClients &&
                  _pageController.page?.round() != index) {
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                );
              }
            },
          ),
        ),
        InteractiveTutorialOverlay(
          onCreateOwnDeck: _handleCreateOwnDeckFromTutorial,
          onStarterDeckReady: (deck) {
            if (mounted) {
              context.push('/study?deckId=${deck.id}');
            }
          },
        ),
      ],
    );
  }
}

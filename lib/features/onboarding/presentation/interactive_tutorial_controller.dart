import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/providers/app_providers.dart';

enum InteractiveTutorialStepId {
  welcome,
  homeOverview,
  decksAndAi,
  practiceFlip,
  league,
  stats,
  profileSettings,
  readyToStart,
}

extension InteractiveTutorialStepMeta on InteractiveTutorialStepId {
  int get targetTabIndex {
    switch (this) {
      case InteractiveTutorialStepId.welcome:
      case InteractiveTutorialStepId.homeOverview:
      case InteractiveTutorialStepId.readyToStart:
        return 0;
      case InteractiveTutorialStepId.decksAndAi:
      case InteractiveTutorialStepId.practiceFlip:
        return 1;
      case InteractiveTutorialStepId.league:
        return 2;
      case InteractiveTutorialStepId.stats:
        return 3;
      case InteractiveTutorialStepId.profileSettings:
        return 4;
    }
  }
}

/// Scoped target keys inside [ProviderScope] so multiple tests never collide on
/// static global keys.
class TutorialTargetKeys {
  final GlobalKey navHomeKey = GlobalKey(debugLabel: 'tut_nav_home');
  final GlobalKey navDecksKey = GlobalKey(debugLabel: 'tut_nav_decks');
  final GlobalKey navLeagueKey = GlobalKey(debugLabel: 'tut_nav_league');
  final GlobalKey navStatsKey = GlobalKey(debugLabel: 'tut_nav_stats');
  final GlobalKey navProfileKey = GlobalKey(debugLabel: 'tut_nav_profile');
  final GlobalKey dashboardHelpKey = GlobalKey(debugLabel: 'tut_dash_help');
  final GlobalKey decksAiButtonKey = GlobalKey(debugLabel: 'tut_decks_ai');
  final GlobalKey profileSettingsKey = GlobalKey(
    debugLabel: 'tut_profile_settings',
  );

  GlobalKey? primaryKeyForStep(InteractiveTutorialStepId step) {
    switch (step) {
      case InteractiveTutorialStepId.welcome:
      case InteractiveTutorialStepId.practiceFlip:
      case InteractiveTutorialStepId.readyToStart:
        return null;
      case InteractiveTutorialStepId.homeOverview:
        return dashboardHelpKey;
      case InteractiveTutorialStepId.decksAndAi:
        return decksAiButtonKey;
      case InteractiveTutorialStepId.league:
        return navLeagueKey;
      case InteractiveTutorialStepId.stats:
        return navStatsKey;
      case InteractiveTutorialStepId.profileSettings:
        return profileSettingsKey;
    }
  }

  GlobalKey? fallbackNavKeyForStep(InteractiveTutorialStepId step) {
    switch (step) {
      case InteractiveTutorialStepId.homeOverview:
        return navHomeKey;
      case InteractiveTutorialStepId.decksAndAi:
        return navDecksKey;
      case InteractiveTutorialStepId.league:
        return navLeagueKey;
      case InteractiveTutorialStepId.stats:
        return navStatsKey;
      case InteractiveTutorialStepId.profileSettings:
        return navProfileKey;
      default:
        return null;
    }
  }
}

final tutorialTargetKeysProvider = Provider<TutorialTargetKeys>((ref) {
  return TutorialTargetKeys();
});

class InteractiveTutorialState {
  final bool isActive;
  final int stepIndex;
  final bool practiceFlipped;
  final bool practiceRated;
  final String? practiceRatingLabel;
  final bool practiceTypingMode;
  final bool practiceAiChecked;
  final bool isCreatingStarterDeck;

  const InteractiveTutorialState({
    this.isActive = false,
    this.stepIndex = 0,
    this.practiceFlipped = false,
    this.practiceRated = false,
    this.practiceRatingLabel,
    this.practiceTypingMode = false,
    this.practiceAiChecked = false,
    this.isCreatingStarterDeck = false,
  });

  static const int totalSteps = 8;

  InteractiveTutorialStepId get currentStep =>
      InteractiveTutorialStepId.values[stepIndex.clamp(0, totalSteps - 1)];

  bool get hasPracticed => practiceRated || practiceAiChecked;

  InteractiveTutorialState copyWith({
    bool? isActive,
    int? stepIndex,
    bool? practiceFlipped,
    bool? practiceRated,
    String? practiceRatingLabel,
    bool clearRatingLabel = false,
    bool? practiceTypingMode,
    bool? practiceAiChecked,
    bool? isCreatingStarterDeck,
  }) {
    return InteractiveTutorialState(
      isActive: isActive ?? this.isActive,
      stepIndex: stepIndex ?? this.stepIndex,
      practiceFlipped: practiceFlipped ?? this.practiceFlipped,
      practiceRated: practiceRated ?? this.practiceRated,
      practiceRatingLabel: clearRatingLabel
          ? null
          : (practiceRatingLabel ?? this.practiceRatingLabel),
      practiceTypingMode: practiceTypingMode ?? this.practiceTypingMode,
      practiceAiChecked: practiceAiChecked ?? this.practiceAiChecked,
      isCreatingStarterDeck:
          isCreatingStarterDeck ?? this.isCreatingStarterDeck,
    );
  }
}

class InteractiveTutorialNotifier extends Notifier<InteractiveTutorialState> {
  @override
  InteractiveTutorialState build() => const InteractiveTutorialState();

  void startTour() {
    state = const InteractiveTutorialState(isActive: true, stepIndex: 0);
  }

  void startAtStep(InteractiveTutorialStepId step) {
    state = InteractiveTutorialState(isActive: true, stepIndex: step.index);
  }

  void nextStep() {
    if (!state.isActive) return;
    if (state.stepIndex >= InteractiveTutorialState.totalSteps - 1) {
      completeTour();
      return;
    }
    state = state.copyWith(stepIndex: state.stepIndex + 1);
  }

  void previousStep() {
    if (!state.isActive || state.stepIndex <= 0) return;
    state = state.copyWith(stepIndex: state.stepIndex - 1);
  }

  void togglePracticeFlip() {
    state = state.copyWith(practiceFlipped: !state.practiceFlipped);
  }

  void setPracticeTypingMode(bool isTyping) {
    state = state.copyWith(practiceTypingMode: isTyping);
  }

  void markPracticeRated(String label) {
    state = state.copyWith(
      practiceFlipped: true,
      practiceRated: true,
      practiceRatingLabel: label,
    );
  }

  void markPracticeAiChecked() {
    state = state.copyWith(practiceAiChecked: true);
  }

  void setCreatingStarterDeck(bool creating) {
    state = state.copyWith(isCreatingStarterDeck: creating);
  }

  Future<void> completeTour() async {
    state = const InteractiveTutorialState(isActive: false, stepIndex: 0);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      await repo.setInteractiveTutorialCompleted(true);
      await repo.setPendingInteractiveTour(false);
    } catch (_) {}
  }

  Future<void> skipTour() => completeTour();
}

final interactiveTutorialProvider =
    NotifierProvider<InteractiveTutorialNotifier, InteractiveTutorialState>(
      InteractiveTutorialNotifier.new,
    );

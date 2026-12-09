import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' as drift;
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/groq_service.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/services/tts_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/confetti_overlay_widget.dart';
import 'package:recall/core/widgets/flip_card_3d.dart';
import 'package:recall/core/widgets/markdown_card_view.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:recall/features/study/presentation/whiteboard_overlay.dart';

class _SessionUndoEntry {
  final int cardIndex;
  final FlashcardEntry previousCardState;
  final ReviewRating rating;
  final int xpGained;
  final ReviewUndoSnapshot? dbSnapshot;
  final bool wasInReviewedIds;
  final bool wasInRelearningIds;
  final int previousAgainCount;

  const _SessionUndoEntry({
    required this.cardIndex,
    required this.previousCardState,
    required this.rating,
    required this.xpGained,
    required this.dbSnapshot,
    required this.wasInReviewedIds,
    required this.wasInRelearningIds,
    required this.previousAgainCount,
  });
}

class StudySessionScreen extends ConsumerStatefulWidget {
  final String? deckId;
  final String? groupName;
  final bool isCramMode;

  const StudySessionScreen({
    super.key,
    this.deckId,
    this.groupName,
    this.isCramMode = false,
  });

  @override
  ConsumerState<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends ConsumerState<StudySessionScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  List<FlashcardEntry> _queue = [];
  int _currentIndex = 0;
  bool _isAnswerRevealed = false;
  StudySessionEntry? _session;
  final Map<ReviewRating, int> _sessionRatingCounts = {
    ReviewRating.again: 0,
    ReviewRating.hard: 0,
    ReviewRating.good: 0,
    ReviewRating.easy: 0,
  };
  bool _isSessionFinished = false;
  int _totalEarnedXP = 0;
  final Set<String> _reviewedCardIds = {};
  final Set<String> _relearningCardIds = {};
  final Map<String, int> _sessionAgainCounts = {};
  final List<_SessionUndoEntry> _undoStack = [];
  Map<String, DeckEntry> _deckLookup = {};
  bool _isWhiteboardEnabled = false;
  final GlobalKey<WhiteboardOverlayState> _whiteboardKey =
      GlobalKey<WhiteboardOverlayState>();

  // Gesture Swiping State
  double _dragOffset = 0.0;
  late final AnimationController _swipeAnimCtrl;
  bool _isSubmittingRating = false;

  // Manual Typing & AI Evaluation
  final TextEditingController _answerInputCtrl = TextEditingController();
  bool _isTypingMode =
      false; // Default to interactive 3D Flip Mode for intuitive tactile review
  bool _isEvaluatingWithAI = false;
  GroqEvaluationResult? _aiEvaluation;
  ReviewRating? _suggestedRating;

  @override
  void initState() {
    super.initState();
    _swipeAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _startSession();
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    _swipeAnimCtrl.dispose();
    _answerInputCtrl.dispose();
    super.dispose();
  }

  void _revealAnswer() {
    if (!_isAnswerRevealed) {
      OsIntegrationService.instance.playSoundEffect('flip');
      setState(() {
        _isAnswerRevealed = true;
      });
      _triggerAutoTts();
    }
  }

  void _triggerAutoTts() {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    if (settingsRepo.isAutoTtsEnabled() && _currentIndex < _queue.length) {
      final currentCard = _queue[_currentIndex];
      TtsService.instance.speak(currentCard.back);
    }
  }

  Future<void> _startSession() async {
    final studyRepo = ref.read(studyRepositoryProvider);
    final cardRepo = ref.read(flashcardsRepositoryProvider);
    final db = ref.read(databaseProvider);

    List<String>? targetDeckIds;
    if (widget.groupName != null && widget.groupName!.isNotEmpty) {
      final groupDecks =
          await (db.select(db.decks)..where(
                (d) =>
                    d.groupName.equals(widget.groupName!) &
                    d.isArchived.equals(false),
              ))
              .get();
      targetDeckIds = groupDecks.map((d) => d.id).toList();
    }

    final cards = widget.isCramMode
        ? await cardRepo.getCardsForCramMode(
            deckId: widget.deckId,
            targetDeckIdsOverride: targetDeckIds,
          )
        : await cardRepo.getDueCards(
            deckId: widget.deckId,
            targetDeckIdsOverride: targetDeckIds,
          );

    final session = await studyRepo.startSession(deckId: widget.deckId);

    // Build lookup for decks (to group cards by hierarchy in navigator)
    final allDecks = await db.select(db.decks).get();
    final deckMap = {for (var d in allDecks) d.id: d};

    if (mounted) {
      setState(() {
        _queue = cards;
        _session = session;
        _deckLookup = deckMap;
        _isLoading = false;
        if (cards.isEmpty) {
          _isSessionFinished = true;
        }
      });
    }
  }

  Future<String?> _getAuthToken() async {
    try {
      final user = ref.read(authStateProvider).asData?.value;
      return await user?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _checkAnswerWithAI() async {
    final l10n = AppLocalizations.of(context);
    final typedAnswer = _answerInputCtrl.text.trim();
    if (typedAnswer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tr('study_type_answer_first')),
        ),
      );
      return;
    }

    final currentCard = _queue[_currentIndex];
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final isPremium = ref.read(isPremiumProvider);
    final canUseAi = settingsRepo.canUseAi(isPremium: isPremium);

    if (!canUseAi && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tr('st_ai_quota_fallback')),
        ),
      );
    }

    setState(() => _isEvaluatingWithAI = true);

    final authToken = canUseAi ? await _getAuthToken() : null;
    final result = await GroqService.evaluateAnswer(
      question: currentCard.front,
      expectedAnswer: currentCard.back,
      userAnswer: typedAnswer,
      authToken: authToken,
      forceOffline: !canUseAi,
      languageCode: ref.read(appLocaleProvider).languageCode,
      onRemoteSuccess: () {
        settingsRepo.incrementAiUsage();
      },
    );

    if (mounted) {
      setState(() {
        _isEvaluatingWithAI = false;
        _aiEvaluation = result;
        _suggestedRating = result.suggestedRating;
        _isAnswerRevealed = true;
      });
      _triggerAutoTts();
      HapticFeedback.mediumImpact();
    }
  }

  void _giveUpAndShowAnswer() {
    HapticFeedback.selectionClick();
    OsIntegrationService.instance.playSoundEffect('flip');
    setState(() {
      _isAnswerRevealed = true;
      _suggestedRating = ReviewRating.again;
      _aiEvaluation = null;
    });
    _triggerAutoTts();
  }

  void _onCardHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isTypingMode || _isSubmittingRating) return;
    setState(() {
      _dragOffset += details.primaryDelta ?? 0.0;
    });
  }

  void _onCardHorizontalDragEnd(DragEndDetails details) {
    if (_isTypingMode || _isSubmittingRating) return;
    final velocity = details.primaryVelocity ?? 0.0;
    const threshold = 75.0;

    if (_dragOffset > threshold || velocity > 380) {
      // Swiped Right -> Good (Ingat)
      _completeSwipe(rating: ReviewRating.good, isRight: true);
    } else if (_dragOffset < -threshold || velocity < -380) {
      // Swiped Left -> Again (Lupa)
      _completeSwipe(rating: ReviewRating.again, isRight: false);
    } else {
      // Return to center
      _resetSwipe();
    }
  }

  Future<void> _completeSwipe({
    required ReviewRating rating,
    required bool isRight,
  }) async {
    if (_isSubmittingRating) return;
    HapticFeedback.mediumImpact();
    if (!_isAnswerRevealed) {
      _isAnswerRevealed = true;
    }
    setState(() => _isSubmittingRating = true);
    final target = isRight ? 500.0 : -500.0;
    await _animateSwipeTo(target, Curves.easeOutCubic);
    if (!mounted) return;
    await _submitRating(rating, alreadySubmitting: true);
  }

  Future<void> _animateSwipeTo(double target, Curve curve) async {
    final animation = Tween<double>(
      begin: _dragOffset,
      end: target,
    ).animate(CurvedAnimation(parent: _swipeAnimCtrl, curve: curve));
    void updateOffset() {
      if (mounted) {
        setState(() => _dragOffset = animation.value);
      }
    }

    animation.addListener(updateOffset);
    try {
      await _swipeAnimCtrl.forward(from: 0.0);
    } finally {
      animation.removeListener(updateOffset);
      _swipeAnimCtrl.reset();
    }
  }

  Future<void> _resetSwipe() async {
    await _animateSwipeTo(0.0, Curves.easeOutBack);
    if (mounted) {
      setState(() => _dragOffset = 0.0);
    }
  }

  String _getRatingLabel(BuildContext context, ReviewRating rating) {
    final l10n = AppLocalizations.of(context);
    switch (rating) {
      case ReviewRating.again:
        return l10n.tr('st_rating_again');
      case ReviewRating.hard:
        return l10n.tr('st_rating_hard');
      case ReviewRating.good:
        return l10n.tr('st_rating_good');
      case ReviewRating.easy:
        return l10n.tr('st_rating_easy');
    }
  }

  Color _getRatingColor(ReviewRating rating) {
    switch (rating) {
      case ReviewRating.again:
        return AppColors.ratingAgain;
      case ReviewRating.hard:
        return AppColors.ratingHard;
      case ReviewRating.good:
        return AppColors.ratingGood;
      case ReviewRating.easy:
        return AppColors.ratingEasy;
    }
  }

  Future<void> _submitRating(
    ReviewRating rating, {
    bool alreadySubmitting = false,
  }) async {
    if (_isAnswerRevealed == false ||
        _currentIndex >= _queue.length ||
        _session == null ||
        (_isSubmittingRating && !alreadySubmitting)) {
      return;
    }

    final reviewedIndex = _currentIndex;
    final currentCard = _queue[reviewedIndex];
    final wasInReviewed = _reviewedCardIds.contains(currentCard.id);
    final wasInRelearning = _relearningCardIds.contains(currentCard.id);
    final prevAgainCount = _sessionAgainCounts[currentCard.id] ?? 0;
    final studyRepo = ref.read(studyRepositoryProvider);
    final algorithm = ref.read(settingsRepositoryProvider).getAlgorithm();

    if (!alreadySubmitting) {
      setState(() => _isSubmittingRating = true);
    }
    HapticFeedback.mediumImpact();

    ReviewUndoSnapshot? dbSnapshot;
    SM2Result? reviewResult;
    if (!widget.isCramMode) {
      dbSnapshot = ReviewUndoSnapshot(
        sessionId: _session!.id,
        flashcardId: currentCard.id,
        previousRepetitionCount: currentCard.repetitionCount,
        previousIntervalDays: currentCard.intervalDays,
        previousEaseFactor: currentCard.easeFactor,
        previousNextReviewAt: currentCard.nextReviewAt,
        previousLastReviewAt: currentCard.lastReviewAt,
      );
      try {
        reviewResult = await studyRepo.recordReview(
          sessionId: _session!.id,
          flashcardId: currentCard.id,
          rating: rating,
          algorithm: algorithm,
        );
      } catch (error) {
        if (mounted) {
          setState(() {
            _isSubmittingRating = false;
            _dragOffset = 0.0;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(
                  context,
                ).tr('st_save_review_err', {'err': error}),
              ),
            ),
          );
        }
        return;
      }
    }

    if (!mounted) return;
    final isCheatCard = SettingsRepository.isLowEffortCard(
      currentCard.front,
      currentCard.back,
    );
    final cramEligible =
        !widget.isCramMode ||
        (_isTypingMode &&
            (rating == ReviewRating.good || rating == ReviewRating.easy));
    final xpGained = (!isCheatCard && cramEligible)
        ? SettingsRepository.xpForRating(rating.index)
        : 0;
    _totalEarnedXP += xpGained;
    if (xpGained > 0) {
      final settingsRepo = ref.read(settingsRepositoryProvider);
      if (widget.isCramMode) {
        settingsRepo.addBonusXp(xpGained);
      }
      settingsRepo.addWeeklyPrepPoints(xpGained, isCram: widget.isCramMode);
    }
    OsIntegrationService.instance.playSoundEffect(
      rating == ReviewRating.again ? 'wrong' : 'correct',
    );

    if (reviewResult != null) {
      _queue[reviewedIndex] = currentCard.copyWith(
        repetitionCount: reviewResult.repetitionCount,
        intervalDays: reviewResult.intervalDays,
        easeFactor: reviewResult.easeFactor,
        nextReviewAt: reviewResult.nextReviewAt,
        lastReviewAt: drift.Value(DateTime.now()),
      );
    }

    _sessionRatingCounts[rating] = (_sessionRatingCounts[rating] ?? 0) + 1;

    if (rating == ReviewRating.again) {
      final nextAgainCount = prevAgainCount + 1;
      _sessionAgainCounts[currentCard.id] = nextAgainCount;
      _relearningCardIds.add(currentCard.id);
      _reviewedCardIds.remove(currentCard.id);

      if (!widget.isCramMode) {
        final lapses = await studyRepo.getCardLapseCount(currentCard.id);
        if (lapses >= 4 || nextAgainCount >= 2) {
          await ref
              .read(flashcardsRepositoryProvider)
              .addTagToCard(currentCard.id, 'leech');
          if (mounted) {
            final l10n = AppLocalizations.of(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.tr('study_leech_hint')),
                backgroundColor: AppColors.tactileOrange,
                duration: const Duration(seconds: 4),
                action: SnackBarAction(
                  label: l10n.tr('st_mnemonic_action'),
                  textColor: Colors.white,
                  onPressed: () => _showMnemonicSheet(_queue[reviewedIndex]),
                ),
              ),
            );
          }
        }
      }
    } else {
      _reviewedCardIds.add(currentCard.id);
      _relearningCardIds.remove(currentCard.id);
    }

    if (!mounted) return;
    _undoStack.add(
      _SessionUndoEntry(
        cardIndex: reviewedIndex,
        previousCardState: currentCard,
        rating: rating,
        xpGained: xpGained,
        dbSnapshot: dbSnapshot,
        wasInReviewedIds: wasInReviewed,
        wasInRelearningIds: wasInRelearning,
        previousAgainCount: prevAgainCount,
      ),
    );
    TtsService.instance.stop();

    await _advanceOrFinishAfterCardAction();
  }

  Future<void> _advanceOrFinishAfterCardAction() async {
    final studyRepo = ref.read(studyRepositoryProvider);
    final isAllCompleted = _queue.every((c) => _reviewedCardIds.contains(c.id));

    if (!isAllCompleted) {
      // 1. Prioritize fresh cards not yet in relearning
      int nextIndex = -1;
      for (int i = _currentIndex + 1; i < _queue.length; i++) {
        final id = _queue[i].id;
        if (!_reviewedCardIds.contains(id) && !_relearningCardIds.contains(id)) {
          nextIndex = i;
          break;
        }
      }

      if (nextIndex == -1) {
        for (int i = 0; i < _currentIndex; i++) {
          final id = _queue[i].id;
          if (!_reviewedCardIds.contains(id) &&
              !_relearningCardIds.contains(id)) {
            nextIndex = i;
            break;
          }
        }
      }

      // 2. If only relearning cards remain, cycle through remaining cards (including _currentIndex)
      if (nextIndex == -1) {
        for (int i = _currentIndex + 1; i < _queue.length; i++) {
          if (!_reviewedCardIds.contains(_queue[i].id)) {
            nextIndex = i;
            break;
          }
        }
      }
      if (nextIndex == -1) {
        for (int i = 0; i <= _currentIndex; i++) {
          if (!_reviewedCardIds.contains(_queue[i].id)) {
            nextIndex = i;
            break;
          }
        }
      }

      _whiteboardKey.currentState?.clear();
      setState(() {
        _currentIndex = nextIndex != -1 ? nextIndex : _currentIndex;
        _dragOffset = 0.0;
        _isSubmittingRating = false;
        _isAnswerRevealed = false;
        _answerInputCtrl.clear();
        _aiEvaluation = null;
        _suggestedRating = null;
      });
    } else {
      try {
        await studyRepo.completeSession(_session!.id);
      } catch (error) {
        if (mounted) {
          setState(() {
            _isSubmittingRating = false;
            _dragOffset = 0.0;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(
                  context,
                ).tr('study_finish_err', {'err': error}),
              ),
            ),
          );
        }
        return;
      }
      if (!mounted) return;
      _whiteboardKey.currentState?.clear();
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      OsIntegrationService.instance.playSoundEffect('streak');
      setState(() {
        _dragOffset = 0.0;
        _isSubmittingRating = false;
        _isSessionFinished = true;
      });
    }
  }

  Future<void> _undoLastReview() async {
    if (_undoStack.isEmpty || _isSubmittingRating) return;
    HapticFeedback.lightImpact();

    final lastEntry = _undoStack.removeLast();
    if (lastEntry.dbSnapshot != null) {
      try {
        await ref.read(studyRepositoryProvider).undoReview(lastEntry.dbSnapshot!);
        ref.invalidate(decksStreamProvider);
        ref.invalidate(statisticsProvider);
      } catch (e) {
        _undoStack.add(lastEntry);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).tr('study_undo_err', {'err': e}),
              ),
            ),
          );
        }
        return;
      }
    }

    if (!mounted) return;
    _whiteboardKey.currentState?.clear();
    setState(() {
      _totalEarnedXP = (_totalEarnedXP - lastEntry.xpGained).clamp(0, 999999);
      if (widget.isCramMode) {
        ref.read(settingsRepositoryProvider).addBonusXp(-lastEntry.xpGained);
      }
      final count = _sessionRatingCounts[lastEntry.rating] ?? 0;
      if (count > 0) {
        _sessionRatingCounts[lastEntry.rating] = count - 1;
      }
      final cardId = lastEntry.previousCardState.id;
      if (lastEntry.wasInReviewedIds) {
        _reviewedCardIds.add(cardId);
      } else {
        _reviewedCardIds.remove(cardId);
      }
      if (lastEntry.wasInRelearningIds) {
        _relearningCardIds.add(cardId);
      } else {
        _relearningCardIds.remove(cardId);
      }
      if (lastEntry.previousAgainCount > 0) {
        _sessionAgainCounts[cardId] = lastEntry.previousAgainCount;
      } else {
        _sessionAgainCounts.remove(cardId);
      }
      _queue[lastEntry.cardIndex] = lastEntry.previousCardState;
      _currentIndex = lastEntry.cardIndex;
      _dragOffset = 0.0;
      _isSubmittingRating = false;
      _isAnswerRevealed = false;
      _isSessionFinished = false;
      _answerInputCtrl.clear();
      _aiEvaluation = null;
      _suggestedRating = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).tr('study_undone')),
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _handleReviewerMenuAction(String action) async {
    if (_currentIndex >= _queue.length || _session == null) return;
    if (action == 'navigator') {
      _openCardNavigatorSheet(context);
      return;
    }
    final currentCard = _queue[_currentIndex];
    final db = ref.read(databaseProvider);
    final cardsRepo = ref.read(flashcardsRepositoryProvider);

    if (action == 'edit') {
      final tagRels = await (db.select(
        db.flashcardTags,
      )..where((ft) => ft.flashcardId.equals(currentCard.id))).get();
      final tagIds = tagRels.map((r) => r.tagId).toList();
      final tags = tagIds.isEmpty
          ? <TagEntry>[]
          : await (db.select(db.tags)..where((t) => t.id.isIn(tagIds))).get();
      if (!mounted) return;

      await CardEditorDialog.show(
        context: context,
        deckId: currentCard.deckId,
        initialCard: FlashcardWithTags(card: currentCard, tags: tags),
        onSave: ({
          required String deckId,
          required String front,
          required String back,
          required List<String> tags,
        }) async {
          await cardsRepo.updateFlashcard(
            id: currentCard.id,
            front: front,
            back: back,
            tagNames: tags,
          );
          final refreshed = await (db.select(
            db.flashcards,
          )..where((f) => f.id.equals(currentCard.id))).getSingleOrNull();
          if (refreshed != null && mounted) {
            setState(() {
              _queue[_currentIndex] = refreshed;
            });
          }
          ref.invalidate(decksStreamProvider);
        },
      );
    } else if (action == 'bury') {
      await cardsRepo.buryFlashcardUntilTomorrow(currentCard.id);
      if (!mounted) return;
      _reviewedCardIds.add(currentCard.id);
      _relearningCardIds.remove(currentCard.id);
      ref.invalidate(decksStreamProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).tr('study_buried')),
          duration: const Duration(milliseconds: 1600),
        ),
      );
      await _advanceOrFinishAfterCardAction();
    } else if (action == 'suspend') {
      await cardsRepo.setFlashcardActive(currentCard.id, false);
      if (!mounted) return;
      _reviewedCardIds.add(currentCard.id);
      _relearningCardIds.remove(currentCard.id);
      ref.invalidate(decksStreamProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).tr('study_suspended')),
          duration: const Duration(milliseconds: 1600),
        ),
      );
      await _advanceOrFinishAfterCardAction();
    }
  }

  String _formatIntervalEstimate(
    BuildContext context,
    FlashcardEntry card,
    ReviewRating rating,
  ) {
    final l10n = AppLocalizations.of(context);
    if (widget.isCramMode) return l10n.tr('study_cram_badge');
    if (rating == ReviewRating.again) return l10n.tr('st_interval_under_10m');
    final algorithm = ref.read(settingsRepositoryProvider).getAlgorithm();
    final days = StudyRepository.previewNextIntervalDays(
      card: card,
      rating: rating,
      algorithm: algorithm,
    );
    return l10n.tr('study_days_suffix', {'n': days});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isSessionFinished) {
      return _buildFinishedScreen();
    }

    final currentCard = _queue[_currentIndex];
    final completedCount = _queue
        .where((c) => _reviewedCardIds.contains(c.id))
        .length;
    final progress = _queue.isEmpty ? 0.0 : (completedCount / _queue.length);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await _showExitConfirmation();
        if (shouldExit == true && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              final shouldExit = await _showExitConfirmation();
              if (shouldExit == true && context.mounted) {
                context.pop();
              }
            },
          ),
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openCardNavigatorSheet(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.format_list_bulleted_rounded,
                          color: AppColors.accent,
                          size: 17,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_currentIndex + 1}/${_queue.length}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // XP Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tactileYellow.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.tactileYellow.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⭐', style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 4),
                      Text(
                        '$_totalEarnedXP XP',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.tactileYellow
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isCramMode) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tactileOrange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.tactileOrange.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      l10n.tr('st_cram_pill'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.tactileOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (_undoStack.isNotEmpty)
              IconButton(
                icon: Icon(
                  Icons.undo_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                tooltip: l10n.tr('study_undo_tooltip'),
                visualDensity: VisualDensity.compact,
                onPressed: _undoLastReview,
              ),
            IconButton(
              icon: Icon(
                Icons.draw_rounded,
                color: _isWhiteboardEnabled
                    ? AppColors.primary
                    : (isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary),
                size: 20,
              ),
              tooltip: l10n.tr('st_whiteboard_tooltip'),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _isWhiteboardEnabled = !_isWhiteboardEnabled);
              },
            ),
            const SizedBox(width: 2),
            // Mode toggle: Ketik vs Flip
            Container(
              margin: const EdgeInsets.only(right: 2, top: 8, bottom: 8),
              child: TactileButton.neutral(
                height: 34,
                isCompact: true,
                onPressed: () {
                  setState(() => _isTypingMode = !_isTypingMode);
                },
                icon: _isTypingMode
                    ? Icons.keyboard
                    : Icons.flip_camera_android_rounded,
                text: _isTypingMode
                    ? l10n.tr('study_mode_type')
                    : l10n.tr('study_mode_flip'),
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              tooltip: l10n.tr('study_card_options'),
              onSelected: _handleReviewerMenuAction,
              itemBuilder: (ctx) {
                final menuL10n = AppLocalizations.of(ctx);
                return [
                  PopupMenuItem(
                    value: 'navigator',
                    child: Row(
                      children: [
                        const Icon(Icons.format_list_bulleted_rounded, size: 18),
                        const SizedBox(width: 10),
                        Text(
                          menuL10n.tr('study_card_list', {
                            'done': completedCount,
                            'total': _queue.length,
                          }),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 18),
                        const SizedBox(width: 10),
                        Text(menuL10n.tr('study_edit_card')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'bury',
                    child: Row(
                      children: [
                        const Icon(Icons.schedule_outlined, size: 18),
                        const SizedBox(width: 10),
                        Text(menuL10n.tr('st_bury_card')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'suspend',
                    child: Row(
                      children: [
                        const Icon(Icons.pause_circle_outline_rounded, size: 18),
                        const SizedBox(width: 10),
                        Text(menuL10n.tr('study_suspend_card')),
                      ],
                    ),
                  ),
                ];
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: isDark
                      ? AppColors.darkBorder
                      : Color(0xFFE2E8F0),
                  color: AppColors.primary,
                  minHeight: 10,
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                // 3D Flip Card or Card Container with Gesture Swiping & Tilt
                Expanded(
                  child: _isTypingMode
                      ? _buildTypingModeCard(currentCard, isDark)
                      : Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            // Kartu background di tumpukan bawah (Deck Stacking Animation Effect)
                            if (_queue.length > 1)
                              Positioned.fill(
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    10 -
                                        (_dragOffset.abs() * 0.02).clamp(
                                          0.0,
                                          10.0,
                                        ),
                                  ),
                                  child: Transform.scale(
                                    scale:
                                        (0.94 + (_dragOffset.abs() * 0.00015))
                                            .clamp(0.94, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF0F1A1F)
                                            : const Color(0xFFE2E8F0),
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: isDark
                                              ? AppColors.darkBorder
                                              : AppColors.lightBorder,
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: isDark ? 0.3 : 0.05,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            // Kartu Utama yang aktif
                            GestureDetector(
                              onHorizontalDragUpdate:
                                  _onCardHorizontalDragUpdate,
                              onHorizontalDragEnd: _onCardHorizontalDragEnd,
                              behavior: HitTestBehavior.translucent,
                              child: Transform.translate(
                                offset: Offset(_dragOffset * 0.82, 0),
                                child: Transform.rotate(
                                  angle: _dragOffset * 0.0007,
                                  child: Stack(
                                    children: [
                                      FlipCard3D(
                                        isFlipped: _isAnswerRevealed,
                                        onTap: () {
                                          if (!_isAnswerRevealed) {
                                            _revealAnswer();
                                          } else {
                                            OsIntegrationService.instance
                                                .playSoundEffect('flip');
                                            setState(() {
                                              _isAnswerRevealed = false;
                                            });
                                          }
                                        },
                                        front: _buildCardFront(
                                          currentCard,
                                          isDark,
                                        ),
                                        back: _buildCardBack(
                                          currentCard,
                                          isDark,
                                        ),
                                      ),

                                      // Glow indicator overlay during drag
                                      if (_dragOffset.abs() > 10)
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(22),
                                                border: Border.all(
                                                  color: _dragOffset > 0
                                                      ? AppColors.tactileGreen
                                                            .withValues(
                                                              alpha:
                                                                  (_dragOffset /
                                                                          90)
                                                                      .clamp(
                                                                        0.0,
                                                                        0.9,
                                                                      ),
                                                            )
                                                      : AppColors.tactileRed
                                                            .withValues(
                                                              alpha:
                                                                  (-_dragOffset /
                                                                          90)
                                                                      .clamp(
                                                                        0.0,
                                                                        0.9,
                                                                      ),
                                                            ),
                                                  width: 3.0,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Swipe Right Stamp (INGAT)
                                      if (_dragOffset > 15)
                                        Positioned(
                                          top: 24,
                                          left: 20,
                                          child: Opacity(
                                            opacity: (_dragOffset / 75).clamp(
                                              0.0,
                                              1.0,
                                            ),
                                            child: Transform.rotate(
                                              angle: -0.15,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.tactileGreen,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 2.0,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Color(0x55000000),
                                                      blurRadius: 0,
                                                      offset: Offset(0, 3),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .check_circle_rounded,
                                                      color: Colors.white,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      l10n.tr('st_stamp_good'),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        fontSize: 13,
                                                        letterSpacing: 0.5,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),

                                      // Swipe Left Stamp (LUPA)
                                      if (_dragOffset < -15)
                                        Positioned(
                                          top: 24,
                                          right: 20,
                                          child: Opacity(
                                            opacity: (-_dragOffset / 75).clamp(
                                              0.0,
                                              1.0,
                                            ),
                                            child: Transform.rotate(
                                              angle: 0.15,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.tactileRed,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 2.0,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Color(0x55000000),
                                                      blurRadius: 0,
                                                      offset: Offset(0, 3),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.replay_rounded,
                                                      color: Colors.white,
                                                      size: 18,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      l10n.tr('st_stamp_again'),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        fontSize: 13,
                                                        letterSpacing: 0.5,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (_isWhiteboardEnabled)
                              Positioned.fill(
                                child: WhiteboardOverlay(
                                  key: _whiteboardKey,
                                  onClose: () => setState(
                                    () => _isWhiteboardEnabled = false,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),

                // Directional Swipe Hint Pills (only shown after answer is revealed in Flip 3D mode)
                if (!_isTypingMode && _isAnswerRevealed) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tactileRed.withValues(
                                alpha: isDark ? 0.16 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.tactileRed.withValues(
                                  alpha: isDark ? 0.45 : 0.35,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.swipe_left_rounded,
                                  size: 13.5,
                                  color: AppColors.tactileRed,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.tr('st_swipe_again'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? const Color(0xFFFCA5A5)
                                        : const Color(0xFFB91C1C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tactileGreen.withValues(
                                alpha: isDark ? 0.16 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.tactileGreen.withValues(
                                  alpha: isDark ? 0.45 : 0.35,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.tr('st_swipe_good'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? const Color(0xFF86EFAC)
                                        : const Color(0xFF15803D),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.swipe_right_rounded,
                                  size: 13.5,
                                  color: AppColors.tactileGreen,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Action Area: Check AI / Reveal Answer OR 4 Tactile Rating Buttons
                if (!_isAnswerRevealed) ...[
                  if (_isTypingMode) ...[
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TactileButton.blue(
                            height: 52,
                            onPressed: _isEvaluatingWithAI
                                ? null
                                : _checkAnswerWithAI,
                            icon: _isEvaluatingWithAI
                                ? null
                                : Icons.auto_awesome,
                            text: _isEvaluatingWithAI
                                ? l10n.tr('st_evaluating_ai_btn')
                                : l10n.tr('study_check_ai'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TactileButton.neutral(
                            height: 52,
                            onPressed: _isEvaluatingWithAI
                                ? null
                                : _giveUpAndShowAnswer,
                            icon: Icons.flag_outlined,
                            text: l10n.tr('st_give_up'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    TactileButton.green(
                      height: 52,
                      width: double.infinity,
                      onPressed: _revealAnswer,
                      icon: Icons.touch_app_rounded,
                      text: l10n.tr('study_show_answer'),
                    ),
                  ],
                ] else ...[
                  // 4 Tactile 3D Rating Buttons + 1-Tap AI Quick Confirmation
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_suggestedRating != null) ...[
                        TactileButton(
                          height: 48,
                          backgroundColor: _getRatingColor(_suggestedRating!),
                          onPressed: () => _submitRating(_suggestedRating!),
                          icon: Icons.check_circle_outline_rounded,
                          text: l10n.tr('st_one_tap_confirm', {
                            'rating': _getRatingLabel(
                              context,
                              _suggestedRating!,
                            ),
                          }),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Center(
                        child: Text(
                          _suggestedRating != null
                              ? l10n.tr('st_rate_alt_prompt')
                              : l10n.tr('study_rate_prompt'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkTextSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTactileRatingItem(
                              rating: ReviewRating.again,
                              title: 'Again',
                              subtitle: l10n.tr('study_rate_again'),
                              button: TactileButton.red(
                                isCompact: true,
                                height: 50,
                                onPressed: () =>
                                    _submitRating(ReviewRating.again),
                                text:
                                    'Again\n(${_formatIntervalEstimate(context, currentCard, ReviewRating.again)})',
                              ),
                              isRecommended:
                                  _suggestedRating == ReviewRating.again,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTactileRatingItem(
                              rating: ReviewRating.hard,
                              title: 'Hard',
                              subtitle: l10n.tr('study_rate_hard'),
                              button: TactileButton.orange(
                                isCompact: true,
                                height: 50,
                                onPressed: () =>
                                    _submitRating(ReviewRating.hard),
                                text:
                                    'Hard\n(${_formatIntervalEstimate(context, currentCard, ReviewRating.hard)})',
                              ),
                              isRecommended:
                                  _suggestedRating == ReviewRating.hard,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTactileRatingItem(
                              rating: ReviewRating.good,
                              title: 'Good',
                              subtitle: l10n.tr('study_rate_good'),
                              button: TactileButton.green(
                                isCompact: true,
                                height: 50,
                                onPressed: () =>
                                    _submitRating(ReviewRating.good),
                                text:
                                    'Good\n(${_formatIntervalEstimate(context, currentCard, ReviewRating.good)})',
                              ),
                              isRecommended:
                                  _suggestedRating == ReviewRating.good,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTactileRatingItem(
                              rating: ReviewRating.easy,
                              title: 'Easy',
                              subtitle: l10n.tr('study_rate_easy'),
                              button: TactileButton.blue(
                                isCompact: true,
                                height: 50,
                                onPressed: () =>
                                    _submitRating(ReviewRating.easy),
                                text:
                                    'Easy\n(${_formatIntervalEstimate(context, currentCard, ReviewRating.easy)})',
                              ),
                              isRecommended:
                                  _suggestedRating == ReviewRating.easy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTactileRatingItem({
    required ReviewRating rating,
    required String title,
    required String subtitle,
    required Widget button,
    bool isRecommended = false,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        if (isRecommended)
          Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.tactileYellow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.black, width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 0,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  AppLocalizations.of(context).tr('st_ai_recommended'),
                  style: const TextStyle(
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCardFront(FlashcardEntry card, bool isDark) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.flip_to_front_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              l10n.tr('st_question_badge'),
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_relearningCardIds.contains(card.id)) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tactileOrange.withValues(
                              alpha: 0.18,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.tactileOrange.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.tr('st_relearn_badge', {
                              'n': _sessionAgainCounts[card.id] ?? 1,
                            }),
                            style: const TextStyle(
                              color: AppColors.tactileOrange,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        tooltip: l10n.tr('study_tts_q'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          TtsService.instance.speak(card.front);
                        },
                      ),
                      const SizedBox(width: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.touch_app_outlined,
                            size: 13,
                            color: AppColors.darkTextMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.tr('st_tap_to_flip_front'),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.darkTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: SingleChildScrollView(
              child: MarkdownCardView(content: card.front, isRevealed: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardBack(FlashcardEntry card, bool isDark) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.flip_to_back_rounded,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.tr('study_answer_key'),
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 20,
                          color: AppColors.accent,
                        ),
                        tooltip: l10n.tr('study_tts_a'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          TtsService.instance.speak(card.back);
                        },
                      ),
                      const SizedBox(width: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.touch_app_outlined,
                            size: 13,
                            color: AppColors.darkTextMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.tr('st_tap_to_flip_back'),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.darkTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarkdownCardView(
                    content: card.back,
                    isAnswer: true,
                    isRevealed: true,
                  ),
                  const SizedBox(height: 16),
                  // Mnemonic Helper Button
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => _showMnemonicSheet(card),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tactileYellow.withValues(
                            alpha: 0.15,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.tactileYellow.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('💡', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            Text(
                              l10n.tr('st_mnemonic_btn'),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.tactileYellow,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String> _fetchMnemonicWithQuota(FlashcardEntry card) async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final isPremium = ref.read(isPremiumProvider);
    final canUseAi = settingsRepo.canUseAi(isPremium: isPremium);
    final authToken = canUseAi ? await _getAuthToken() : null;
    var aiSucceeded = false;
    final mnemonic = await GroqService.generateMnemonic(
      question: card.front,
      answer: card.back,
      authToken: authToken,
      forceOffline: !canUseAi,
      languageCode: ref.read(appLocaleProvider).languageCode,
      onRemoteSuccess: () {
        aiSucceeded = true;
      },
    );
    if (aiSucceeded) {
      await settingsRepo.incrementAiUsage();
    }
    return mnemonic;
  }

  void _showMnemonicSheet(FlashcardEntry card) {
    HapticFeedback.lightImpact();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mnemonicFuture = _fetchMnemonicWithQuota(card);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return FutureBuilder<String>(
              future: mnemonicFuture,
              builder: (sheetContext, snapshot) {
                final sheetL10n = AppLocalizations.of(sheetContext);
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting;
                final mnemonic = snapshot.data ?? '';

                return SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white24 : Colors.black12,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Text('💡', style: TextStyle(fontSize: 22)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                sheetL10n.tr('st_mnemonic_sheet_title'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (isLoading) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Column(
                              children: [
                                const CircularProgressIndicator(),
                                const SizedBox(height: 12),
                                Text(
                                  sheetL10n.tr('st_mnemonic_loading'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.darkTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.tactileYellow.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.tactileYellow.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            ),
                            child: Text(
                              mnemonic,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          TactileButton.green(
                            height: 44,
                            isCompact: true,
                            icon: Icons.bookmark_add_rounded,
                            text: sheetL10n.tr('st_mnemonic_save_btn'),
                            onPressed: () async {
                              final currentFront = card.front;
                              final cleanFront =
                                  currentFront.contains('--hint--')
                                  ? currentFront.split('--hint--')[0].trim()
                                  : currentFront.trim();
                              final newFront =
                                  '$cleanFront\n--hint--\n$mnemonic';

                              await ref
                                  .read(flashcardsRepositoryProvider)
                                  .updateFlashcard(
                                    id: card.id,
                                    front: newFront,
                                    back: card.back,
                                    tagNames: [],
                                  );

                              if (ctx.mounted) {
                                Navigator.of(ctx).pop();
                              }
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      AppLocalizations.of(
                                        context,
                                      ).tr('st_mnemonic_saved_msg'),
                                    ),
                                    backgroundColor: AppColors.primary,
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildTypingModeCard(FlashcardEntry card, bool isDark) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.05),
            offset: Offset(0, 4),
            blurRadius: 14,
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.flip_to_front_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    l10n.tr('st_question_badge'),
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            MarkdownCardView(
              content: card.front,
              isRevealed: _isAnswerRevealed,
            ),

            if (!_isAnswerRevealed) ...[
              const SizedBox(height: 20),
              TextField(
                controller: _answerInputCtrl,
                maxLines: 3,
                onSubmitted: (_) {
                  if (!_isEvaluatingWithAI) _checkAnswerWithAI();
                },
                decoration: InputDecoration(
                  hintText: l10n.tr('study_type_hint'),
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.darkTextMuted,
                  ),
                  fillColor: isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.lightSurfaceElevated,
                  filled: true,
                  prefixIcon: Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.primary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                ),
              ),
              if (_isEvaluatingWithAI) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.tr('st_ai_analyzing'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],

            if (_isAnswerRevealed) ...[
              const Divider(height: 32),

              // Seamless AI Feedback box if evaluated
              if (_aiEvaluation != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _aiEvaluation!.isCorrect
                          ? AppColors.tactileGreen.withValues(alpha: 0.6)
                          : AppColors.tactileRed.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            (_aiEvaluation!.isCorrect
                                    ? AppColors.tactileGreen
                                    : AppColors.tactileRed)
                                .withValues(alpha: 0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              children: [
                                Icon(
                                  _aiEvaluation!.isCorrect
                                      ? Icons.check_circle_rounded
                                      : Icons.cancel_rounded,
                                  color: _aiEvaluation!.isCorrect
                                      ? AppColors.tactileGreen
                                      : AppColors.tactileRed,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _aiEvaluation!.isCorrect
                                        ? l10n.tr('st_ai_eval_pass')
                                        : l10n.tr('st_ai_eval_retry'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: _aiEvaluation!.isCorrect
                                          ? AppColors.tactileGreen
                                          : AppColors.tactileRed,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  (_aiEvaluation!.isCorrect
                                          ? AppColors.tactileGreen
                                          : AppColors.tactileRed)
                                      .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              l10n.tr('st_ai_eval_score', {
                                'score': _aiEvaluation!.score,
                              }),
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                color: _aiEvaluation!.isCorrect
                                    ? AppColors.tactileGreen
                                    : AppColors.tactileRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _aiEvaluation!.feedback,
                        style: const TextStyle(fontSize: 13, height: 1.45),
                      ),
                      if (_answerInputCtrl.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.tr('st_your_answer', {
                            'ans': _answerInputCtrl.text,
                          }),
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: AppColors.darkTextSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      l10n.tr('st_exact_answer_key'),
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              MarkdownCardView(
                content: card.back,
                isAnswer: true,
                isRevealed: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFinishedScreen() {
    final l10n = AppLocalizations.of(context);
    final totalReviewed = _sessionRatingCounts.values.fold(0, (a, b) => a + b);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ConfettiOverlayWidget(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutBack,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value.clamp(0.0, 1.0),
                  child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                );
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Bouncing Trophy Icon with Glowing Ring
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      color: AppColors.tactileYellow.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.tactileYellow.withValues(alpha: 0.4),
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.tactileYellow.withValues(
                            alpha: 0.25,
                          ),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text('🏆', style: TextStyle(fontSize: 54)),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.isCramMode
                        ? l10n.tr('st_cram_done_title')
                        : l10n.tr('st_session_done_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    totalReviewed > 0
                        ? l10n.tr('st_session_done_count', {'n': totalReviewed})
                        : l10n.tr('st_session_empty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.darkTextSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Gamified XP Award Badge dengan Animasi Angka Berhitung
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: _totalEarnedXP.toDouble()),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOutCubic,
                    builder: (context, animXp, _) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tactileYellow.withValues(
                            alpha: 0.18,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.tactileYellow.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('⭐', style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 8),
                            Text(
                              l10n.tr('st_xp_earned', {'xp': animXp.toInt()}),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.tactileYellow,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 28),
                  if (totalReviewed > 0)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            l10n.tr('st_rating_summary_title'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildSummaryItem(
                                'Again',
                                _sessionRatingCounts[ReviewRating.again] ?? 0,
                                AppColors.ratingAgain,
                              ),
                              _buildSummaryItem(
                                'Hard',
                                _sessionRatingCounts[ReviewRating.hard] ?? 0,
                                AppColors.ratingHard,
                              ),
                              _buildSummaryItem(
                                'Good',
                                _sessionRatingCounts[ReviewRating.good] ?? 0,
                                AppColors.ratingGood,
                              ),
                              _buildSummaryItem(
                                'Easy',
                                _sessionRatingCounts[ReviewRating.easy] ?? 0,
                                AppColors.ratingEasy,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 32),
                  TactileButton.blue(
                    height: 52,
                    width: double.infinity,
                    onPressed: () {
                      context.go('/home');
                    },
                    icon: Icons.home_rounded,
                    text: l10n.tr('st_back_home'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        SizedBox(height: 4),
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

  void _openCardNavigatorSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Group cards in _queue by deck hierarchy
    // Step 1: Map deckId -> List of (index, card)
    final Map<String, List<MapEntry<int, FlashcardEntry>>> deckGroupedCards =
        {};
    for (int i = 0; i < _queue.length; i++) {
      final card = _queue[i];
      deckGroupedCards
          .putIfAbsent(card.deckId, () => [])
          .add(MapEntry(i, card));
    }

    // Step 2: Organize into Root Deck -> SubDecks
    final Map<String, Set<String>> rootToSubDecks = {};
    final Set<String> rootDeckIds = {};

    for (final deckId in deckGroupedCards.keys) {
      final deck = _deckLookup[deckId];
      if (deck == null) {
        rootDeckIds.add(deckId);
      } else if (deck.parentId == null) {
        rootDeckIds.add(deck.id);
        rootToSubDecks.putIfAbsent(deck.id, () => {});
      } else {
        rootDeckIds.add(deck.parentId!);
        rootToSubDecks.putIfAbsent(deck.parentId!, () => {}).add(deck.id);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0C1317) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final sheetL10n = AppLocalizations.of(context);
            final double height = MediaQuery.of(context).size.height * 0.75;

            return SizedBox(
              height: height,
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.account_tree_rounded,
                              size: 20,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              sheetL10n.tr('st_nav_title'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF16252C)
                                : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            sheetL10n.tr('st_nav_done_count', {
                              'done': _reviewedCardIds.length,
                              'total': _queue.length,
                            }),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Tree View List
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      children: [
                        for (final rootId in rootDeckIds) ...[
                          _buildNavigatorRootDeck(
                            rootId: rootId,
                            rootToSubDecks: rootToSubDecks,
                            deckGroupedCards: deckGroupedCards,
                            isDark: isDark,
                            sheetCtx: sheetCtx,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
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

  Widget _buildNavigatorRootDeck({
    required String rootId,
    required Map<String, Set<String>> rootToSubDecks,
    required Map<String, List<MapEntry<int, FlashcardEntry>>> deckGroupedCards,
    required bool isDark,
    required BuildContext sheetCtx,
  }) {
    final rootDeck = _deckLookup[rootId];
    final rootName =
        rootDeck?.name ??
        AppLocalizations.of(sheetCtx).tr('st_nav_default_deck');
    final subDeckIds = rootToSubDecks[rootId] ?? {};
    final directEntries = deckGroupedCards[rootId] ?? [];

    // Calculate total & reviewed in this root
    int rootTotal = directEntries.length;
    int rootReviewed = directEntries
        .where((e) => _reviewedCardIds.contains(e.value.id))
        .length;

    for (final sId in subDeckIds) {
      final sEntries = deckGroupedCards[sId] ?? [];
      rootTotal += sEntries.length;
      rootReviewed += sEntries
          .where((e) => _reviewedCardIds.contains(e.value.id))
          .length;
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Color(0xFF10191F) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E2B32) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          leading: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: rootReviewed == rootTotal && rootTotal > 0
                  ? AppColors.primary
                  : const Color(0xFFFF9500),
              shape: BoxShape.circle,
            ),
          ),
          title: Text(
            rootName.toUpperCase(),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
          trailing: Text(
            '$rootReviewed/$rootTotal',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.darkTextMuted
                  : AppColors.lightTextMuted,
            ),
          ),
          children: [
            // Direct cards under root
            if (directEntries.isNotEmpty)
              for (final entry in directEntries)
                _buildNavigatorCardTile(
                  entry.key,
                  entry.value,
                  isDark,
                  sheetCtx,
                ),

            // Sub-decks under root
            for (final subId in subDeckIds) ...[
              _buildNavigatorSubDeck(
                subId: subId,
                deckGroupedCards: deckGroupedCards,
                isDark: isDark,
                sheetCtx: sheetCtx,
              ),
            ],
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigatorSubDeck({
    required String subId,
    required Map<String, List<MapEntry<int, FlashcardEntry>>> deckGroupedCards,
    required bool isDark,
    required BuildContext sheetCtx,
  }) {
    final subDeck = _deckLookup[subId];
    final subName =
        subDeck?.name ??
        AppLocalizations.of(sheetCtx).tr('st_nav_default_subdeck');
    final entries = deckGroupedCards[subId] ?? [];

    final subTotal = entries.length;
    final subReviewed = entries
        .where((e) => _reviewedCardIds.contains(e.value.id))
        .length;

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? Color(0xFF0A1014) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF19252C) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: Icon(
              Icons.folder_outlined,
              size: 16,
              color: AppColors.accent,
            ),
            title: Text(
              subName.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
                letterSpacing: 0.5,
              ),
            ),
            trailing: Text(
              '$subReviewed/$subTotal',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkTextMuted
                    : AppColors.lightTextMuted,
              ),
            ),
            children: [
              for (final entry in entries)
                _buildNavigatorCardTile(
                  entry.key,
                  entry.value,
                  isDark,
                  sheetCtx,
                ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigatorCardTile(
    int index,
    FlashcardEntry card,
    bool isDark,
    BuildContext sheetCtx,
  ) {
    final sheetL10n = AppLocalizations.of(sheetCtx);
    final isCurrent = index == _currentIndex;
    final isReviewed = _reviewedCardIds.contains(card.id);
    final cleanTitle = MarkdownCardView.plainTextPreview(
      card.front,
      l10n: sheetL10n,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.pop(sheetCtx);
          setState(() {
            _currentIndex = index;
            _isAnswerRevealed = false;
            _answerInputCtrl.clear();
            _aiEvaluation = null;
            _suggestedRating = null;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isCurrent
                ? AppColors.primary.withValues(alpha: 0.15)
                : (isDark ? Color(0xFF131D24) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isCurrent
                  ? AppColors.primary.withValues(alpha: 0.6)
                  : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              // Status Circle / Icon
              if (isReviewed)
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.primary,
                )
              else if (isCurrent)
                Icon(
                  Icons.play_circle_fill_rounded,
                  size: 16,
                  color: AppColors.accent,
                )
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 16,
                  color: isDark
                      ? const Color(0xFF4B5E6B)
                      : const Color(0xFF94A3B8),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  cleanTitle.isNotEmpty
                      ? cleanTitle
                      : sheetL10n.tr('st_nav_card_fallback', {'n': index + 1}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    color: isCurrent
                        ? AppColors.primary
                        : (isReviewed
                              ? (isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary)
                              : (isDark ? Colors.white70 : Colors.black87)),
                  ),
                ),
              ),
              if (isReviewed) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    sheetL10n.tr('st_nav_card_done'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _showExitConfirmation() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dlgL10n = AppLocalizations.of(ctx);
        return AlertDialog(
          title: Text(dlgL10n.tr('st_exit_title')),
          content: Text(dlgL10n.tr('st_exit_body')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(dlgL10n.tr('st_exit_continue')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(dlgL10n.tr('st_exit_leave')),
            ),
          ],
        );
      },
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/flip_card_3d.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/dashboard/presentation/widgets/mascot_video_widget.dart';
import 'package:recall/features/onboarding/data/starter_deck_service.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';

class InteractiveTutorialOverlay extends ConsumerWidget {
  final VoidCallback? onCreateOwnDeck;
  final ValueChanged<DeckEntry>? onStarterDeckReady;

  const InteractiveTutorialOverlay({
    super.key,
    this.onCreateOwnDeck,
    this.onStarterDeckReady,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tutorialState = ref.watch(interactiveTutorialProvider);
    if (!tutorialState.isActive) {
      return const SizedBox.shrink();
    }
    return _ActiveInteractiveTutorialOverlay(
      state: tutorialState,
      onCreateOwnDeck: onCreateOwnDeck,
      onStarterDeckReady: onStarterDeckReady,
    );
  }
}

class _ActiveInteractiveTutorialOverlay extends ConsumerStatefulWidget {
  final InteractiveTutorialState state;
  final VoidCallback? onCreateOwnDeck;
  final ValueChanged<DeckEntry>? onStarterDeckReady;

  const _ActiveInteractiveTutorialOverlay({
    required this.state,
    this.onCreateOwnDeck,
    this.onStarterDeckReady,
  });

  @override
  ConsumerState<_ActiveInteractiveTutorialOverlay> createState() =>
      _ActiveInteractiveTutorialOverlayState();
}

class _ActiveInteractiveTutorialOverlayState
    extends ConsumerState<_ActiveInteractiveTutorialOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  Rect? _targetRect;
  Rect? _previousRect;
  Timer? _remeasureTimer;
  Timer? _postSlideTimer;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _scheduleMeasurements();
  }

  @override
  void didUpdateWidget(
    covariant _ActiveInteractiveTutorialOverlay oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.stepIndex != widget.state.stepIndex) {
      _previousRect = _targetRect;
      _scheduleMeasurements();
    }
  }

  @override
  void dispose() {
    _remeasureTimer?.cancel();
    _postSlideTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _scheduleMeasurements() {
    _remeasureTimer?.cancel();
    _postSlideTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureTargetRect();
    });
    _remeasureTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted) _measureTargetRect();
    });
    _postSlideTimer = Timer(const Duration(milliseconds: 320), () {
      if (mounted) _measureTargetRect();
    });
  }

  void _measureTargetRect() {
    if (!mounted) return;
    final overlayBox = context.findRenderObject() as RenderBox?;
    if (overlayBox == null || !overlayBox.hasSize) return;
    final overlaySize = overlayBox.size;
    final step = widget.state.currentStep;
    final keys = ref.read(tutorialTargetKeysProvider);

    Rect? resolved = _rectForKey(
      keys.primaryKeyForStep(step),
      overlayBox,
      overlaySize,
    );
    resolved ??= _rectForKey(
      keys.fallbackNavKeyForStep(step),
      overlayBox,
      overlaySize,
    );

    if (resolved != _targetRect) {
      setState(() {
        _previousRect = _targetRect;
        _targetRect = resolved;
      });
    }
  }

  Rect? _rectForKey(
    GlobalKey? key,
    RenderBox overlayBox,
    Size overlaySize,
  ) {
    if (key == null) return null;
    final targetCtx = key.currentContext;
    if (targetCtx == null) return null;
    final targetRender = targetCtx.findRenderObject();
    if (targetRender is! RenderBox ||
        !targetRender.attached ||
        !targetRender.hasSize) {
      return null;
    }
    final topLeft = overlayBox.globalToLocal(
      targetRender.localToGlobal(Offset.zero),
    );
    final rawRect = topLeft & targetRender.size;
    final center = rawRect.center;
    if (center.dx < 0 ||
        center.dx > overlaySize.width ||
        center.dy < 0 ||
        center.dy > overlaySize.height) {
      return null;
    }
    return rawRect.inflate(6);
  }

  Color _accentForStep(InteractiveTutorialStepId step) {
    switch (step) {
      case InteractiveTutorialStepId.welcome:
      case InteractiveTutorialStepId.homeOverview:
      case InteractiveTutorialStepId.readyToStart:
        return AppColors.primary;
      case InteractiveTutorialStepId.decksAndAi:
        return AppColors.accent;
      case InteractiveTutorialStepId.practiceFlip:
        return const Color(0xFF10B981);
      case InteractiveTutorialStepId.league:
        return const Color(0xFFF59E0B);
      case InteractiveTutorialStepId.stats:
        return const Color(0xFF38BDF8);
      case InteractiveTutorialStepId.profileSettings:
        return const Color(0xFFA855F7);
    }
  }

  Future<void> _handleStarterDeckTap(AppLocalizations l10n) async {
    final notifier = ref.read(interactiveTutorialProvider.notifier);
    if (widget.state.isCreatingStarterDeck) return;
    notifier.setCreatingStarterDeck(true);
    HapticFeedback.mediumImpact();
    try {
      final deck = await StarterDeckService.ensureStarterDeck(
        decksRepo: ref.read(decksRepositoryProvider),
        cardsRepo: ref.read(flashcardsRepositoryProvider),
        l10n: l10n,
      );
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      await notifier.completeTour();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text(
              l10n.tr('it_starter_created_msg'),
              style: const TextStyle(
                color: Color(0xFF041E15),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      widget.onStarterDeckReady?.call(deck);
    } catch (_) {
      notifier.setCreatingStarterDeck(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.forCode(
      ref.watch(appLocaleProvider).languageCode,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final decksCount = ref.watch(decksStreamProvider).asData?.value.length ?? 0;
    final media = MediaQuery.of(context);
    final screenHeight = media.size.height;
    final topInset = media.padding.top;
    final bottomInset = media.padding.bottom;
    final state = widget.state;
    final step = state.currentStep;
    final accent = _accentForStep(step);
    final isFirst = state.stepIndex == 0;
    final isLast = state.stepIndex == InteractiveTutorialState.totalSteps - 1;

    final targetRect = _targetRect;
    final bool targetIsInTopHalf =
        targetRect != null && targetRect.center.dy < screenHeight * 0.42;
    final bool targetIsNearBottom =
        targetRect != null && targetRect.center.dy >= screenHeight * 0.42;

    final Alignment cardAlignment;
    final EdgeInsets cardOuterPadding;
    if (targetIsInTopHalf) {
      cardAlignment = Alignment.topCenter;
      final topMargin = (targetRect.bottom + 14).clamp(
        topInset + 56.0,
        screenHeight * 0.36,
      );
      cardOuterPadding = EdgeInsets.fromLTRB(
        16,
        topMargin,
        16,
        bottomInset + 84,
      );
    } else if (targetIsNearBottom) {
      cardAlignment = Alignment.bottomCenter;
      final bottomMargin = (screenHeight - targetRect.top + 14).clamp(
        bottomInset + 86.0,
        screenHeight * 0.42,
      );
      cardOuterPadding = EdgeInsets.fromLTRB(
        16,
        topInset + 20,
        16,
        bottomMargin,
      );
    } else {
      cardAlignment = Alignment.center;
      cardOuterPadding = EdgeInsets.fromLTRB(
        16,
        topInset + 20,
        16,
        bottomInset + 24,
      );
    }

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Dimmed spotlight backdrop (blocks unintended background taps)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: targetRect == null
                    ? CustomPaint(
                        painter: _SpotlightPainter(
                          targetRect: null,
                          accentColor: accent,
                          pulseValue: 0,
                        ),
                      )
                    : TweenAnimationBuilder<Rect?>(
                        tween: RectTween(
                          begin: _previousRect ?? targetRect,
                          end: targetRect,
                        ),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        builder: (_, animatedRect, _) {
                          return AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, _) {
                              return CustomPaint(
                                painter: _SpotlightPainter(
                                  targetRect: animatedRect,
                                  accentColor: accent,
                                  pulseValue: _pulseCtrl.value,
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ),

            // Interactive Guide Card
            Positioned.fill(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: cardAlignment,
                child: Padding(
                  padding: cardOuterPadding,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 460,
                      maxHeight: screenHeight * 0.72,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.65),
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                          BoxShadow(
                            color: accent.withValues(alpha: 0.22),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(l10n, accent, isDark),
                              const SizedBox(height: 10),
                              _buildProgressBar(accent, isDark),
                              const SizedBox(height: 14),
                              _buildStepContent(
                                context,
                                l10n: l10n,
                                step: step,
                                accent: accent,
                                isDark: isDark,
                                decksCount: decksCount,
                              ),
                              const SizedBox(height: 16),
                              _buildFooterControls(
                                context,
                                l10n: l10n,
                                step: step,
                                accent: accent,
                                isFirst: isFirst,
                                isLast: isLast,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, Color accent, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.38)),
          ),
          child: Text(
            l10n.tr('it_step_badge', {
              'cur': widget.state.stepIndex + 1,
              'total': InteractiveTutorialState.totalSteps,
            }),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ),
        const Spacer(),
        TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            ref.read(interactiveTutorialProvider.notifier).skipTour();
          },
          child: Text(
            l10n.tr('it_skip'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar(Color accent, bool isDark) {
    final ratio =
        (widget.state.stepIndex + 1) / InteractiveTutorialState.totalSteps;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: ratio,
        minHeight: 5,
        backgroundColor: isDark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFFE2E8F0),
        valueColor: AlwaysStoppedAnimation<Color>(accent),
      ),
    );
  }

  Widget _buildStepContent(
    BuildContext context, {
    required AppLocalizations l10n,
    required InteractiveTutorialStepId step,
    required Color accent,
    required bool isDark,
    required int decksCount,
  }) {
    switch (step) {
      case InteractiveTutorialStepId.welcome:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: const MascotVideoWidget(size: 50),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.tr('it_s1_title'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF132A1E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.tr('it_s1_body'),
              style: _bodyStyle(isDark),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _stepChip('🗂️', l10n.tr('it_s1_chip1'), accent, isDark),
                _stepChip('⚡', l10n.tr('it_s1_chip2'), AppColors.accent, isDark),
                _stepChip(
                  '🏆',
                  l10n.tr('it_s1_chip3'),
                  const Color(0xFFF59E0B),
                  isDark,
                ),
              ],
            ),
          ],
        );

      case InteractiveTutorialStepId.homeOverview:
        return _standardTextStep(
          emoji: '🏠',
          title: l10n.tr('it_s2_title'),
          body: l10n.tr('it_s2_body'),
          accent: accent,
          isDark: isDark,
        );

      case InteractiveTutorialStepId.decksAndAi:
        return _standardTextStep(
          emoji: '✨',
          title: l10n.tr('it_s3_title'),
          body: l10n.tr('it_s3_body'),
          accent: accent,
          isDark: isDark,
        );

      case InteractiveTutorialStepId.practiceFlip:
        return _buildInteractivePracticeStep(l10n, accent, isDark);

      case InteractiveTutorialStepId.league:
        return _standardTextStep(
          emoji: '🏆',
          title: l10n.tr('it_s5_title'),
          body: l10n.tr('it_s5_body'),
          accent: accent,
          isDark: isDark,
        );

      case InteractiveTutorialStepId.stats:
        return _standardTextStep(
          emoji: '📊',
          title: l10n.tr('it_s6_title'),
          body: l10n.tr('it_s6_body'),
          accent: accent,
          isDark: isDark,
        );

      case InteractiveTutorialStepId.profileSettings:
        return _standardTextStep(
          emoji: '⚙️',
          title: l10n.tr('it_s7_title'),
          body: l10n.tr('it_s7_body'),
          accent: accent,
          isDark: isDark,
        );

      case InteractiveTutorialStepId.readyToStart:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _standardTextStep(
              emoji: '🚀',
              title: l10n.tr('it_s8_title'),
              body: decksCount == 0
                  ? l10n.tr('it_s8_body_empty')
                  : l10n.tr('it_s8_body_ready'),
              accent: accent,
              isDark: isDark,
            ),
            if (decksCount == 0) ...[
              const SizedBox(height: 14),
              TactileButton.green(
                height: 46,
                width: double.infinity,
                isCompact: true,
                text: widget.state.isCreatingStarterDeck
                    ? l10n.tr('it_starter_creating')
                    : l10n.tr('it_starter_btn'),
                onPressed: widget.state.isCreatingStarterDeck
                    ? null
                    : () => _handleStarterDeckTap(l10n),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(42),
                    side: BorderSide(
                      color: AppColors.accent.withValues(alpha: 0.7),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: widget.state.isCreatingStarterDeck
                      ? null
                      : () async {
                          HapticFeedback.lightImpact();
                          await ref
                              .read(interactiveTutorialProvider.notifier)
                              .completeTour();
                          widget.onCreateOwnDeck?.call();
                        },
                  child: Text(
                    l10n.tr('it_create_own_btn'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ],
        );
    }
  }

  Widget _buildInteractivePracticeStep(
    AppLocalizations l10n,
    Color accent,
    bool isDark,
  ) {
    final notifier = ref.read(interactiveTutorialProvider.notifier);
    final st = widget.state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _standardTextStep(
          emoji: '🃏',
          title: l10n.tr('it_s4_title'),
          body: l10n.tr('it_s4_body'),
          accent: accent,
          isDark: isDark,
        ),
        const SizedBox(height: 10),

        // Mode switcher: Flip 3D vs AI Typing preview
        Row(
          children: [
            Expanded(
              child: _modeTabButton(
                label: l10n.tr('it_s4_mode_flip'),
                icon: Icons.flip_camera_android_rounded,
                selected: !st.practiceTypingMode,
                accent: accent,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  notifier.setPracticeTypingMode(false);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _modeTabButton(
                label: l10n.tr('it_s4_mode_ai'),
                icon: Icons.auto_awesome_rounded,
                selected: st.practiceTypingMode,
                accent: AppColors.accent,
                isDark: isDark,
                onTap: () {
                  HapticFeedback.selectionClick();
                  notifier.setPracticeTypingMode(true);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (!st.practiceTypingMode) ...[
          SizedBox(
            height: 132,
            child: FlipCard3D(
              isFlipped: st.practiceFlipped,
              onTap: () {
                try {
                  OsIntegrationService.instance.playSoundEffect('flip');
                } catch (_) {}
                notifier.togglePracticeFlip();
              },
              front: Container(
                padding: const EdgeInsets.all(14),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.tr('it_s4_sample_q'),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF132A1E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        l10n.tr('it_s4_tap_to_flip'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              back: Container(
                padding: const EdgeInsets.all(14),
                alignment: Alignment.center,
                child: Text(
                  l10n.tr('it_s4_sample_a'),
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF132A1E),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: st.practiceFlipped ? 1.0 : 0.45,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.tr('it_s4_rate_hint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _miniRatingBtn(
                      label: l10n.tr('st_rating_again'),
                      color: AppColors.ratingAgain,
                      enabled: st.practiceFlipped,
                      onTap: () => _onSelectPracticeRating(
                        l10n.tr('st_rating_again'),
                        isAgain: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _miniRatingBtn(
                      label: l10n.tr('st_rating_hard'),
                      color: AppColors.ratingHard,
                      enabled: st.practiceFlipped,
                      onTap: () =>
                          _onSelectPracticeRating(l10n.tr('st_rating_hard')),
                    ),
                    const SizedBox(width: 6),
                    _miniRatingBtn(
                      label: l10n.tr('st_rating_good'),
                      color: AppColors.ratingGood,
                      enabled: st.practiceFlipped,
                      onTap: () =>
                          _onSelectPracticeRating(l10n.tr('st_rating_good')),
                    ),
                    const SizedBox(width: 6),
                    _miniRatingBtn(
                      label: l10n.tr('st_rating_easy'),
                      color: AppColors.ratingEasy,
                      enabled: st.practiceFlipped,
                      onTap: () =>
                          _onSelectPracticeRating(l10n.tr('st_rating_easy')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (st.practiceRated) ...[
            const SizedBox(height: 10),
            _practiceSuccessBanner(l10n.tr('it_s4_rated_xp'), accent),
          ],
        ] else ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.lightSurfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('it_s4_sample_q'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.tr('it_s4_ai_prompt'),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    l10n.tr('it_s4_ai_sample_user'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TactileButton.blue(
                    height: 38,
                    isCompact: true,
                    text: l10n.tr('it_s4_ai_check_btn'),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      try {
                        OsIntegrationService.instance.playSoundEffect(
                          'correct',
                        );
                      } catch (_) {}
                      notifier.markPracticeAiChecked();
                    },
                  ),
                ),
                if (st.practiceAiChecked) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('it_s4_ai_result_title'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('it_s4_ai_result_body'),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (st.hasPracticed) ...[
          const SizedBox(height: 8),
          Text(
            l10n.tr('it_s4_unlocked'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ],
    );
  }

  void _onSelectPracticeRating(String label, {bool isAgain = false}) {
    HapticFeedback.mediumImpact();
    try {
      OsIntegrationService.instance.playSoundEffect(
        isAgain ? 'flip' : 'correct',
      );
    } catch (_) {}
    ref.read(interactiveTutorialProvider.notifier).markPracticeRated(label);
  }

  Widget _practiceSuccessBanner(String text, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('⭐', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniRatingBtn({
    required String label,
    required Color color,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: enabled ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: color.withValues(alpha: enabled ? 0.65 : 0.25),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTabButton({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.16)
              : (isDark
                    ? AppColors.darkSurfaceElevated
                    : AppColors.lightSurfaceElevated),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accent
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: selected ? accent : null),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? accent : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _standardTextStep({
    required String emoji,
    required String title,
    required String body,
    required Color accent,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF132A1E),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(body, style: _bodyStyle(isDark)),
      ],
    );
  }

  Widget _stepChip(String emoji, String label, Color accent, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        '$emoji $label',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : const Color(0xFF132A1E),
        ),
      ),
    );
  }

  TextStyle _bodyStyle(bool isDark) {
    return TextStyle(
      fontSize: 13,
      height: 1.45,
      color: isDark
          ? AppColors.darkTextSecondary
          : AppColors.lightTextSecondary,
    );
  }

  Widget _buildFooterControls(
    BuildContext context, {
    required AppLocalizations l10n,
    required InteractiveTutorialStepId step,
    required Color accent,
    required bool isFirst,
    required bool isLast,
  }) {
    final notifier = ref.read(interactiveTutorialProvider.notifier);
    final nextLabel = isFirst
        ? l10n.tr('it_start_tour_btn')
        : (isLast ? l10n.tr('it_finish') : l10n.tr('it_next'));
    final shadow = Color.lerp(accent, Colors.black, 0.30) ?? accent;
    final fg = accent.computeLuminance() > 0.32
        ? const Color(0xFF041E15)
        : Colors.white;

    return Row(
      children: [
        if (!isFirst)
          TextButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              notifier.previousStep();
            },
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: Text(l10n.tr('it_prev')),
          )
        else
          const SizedBox(width: 8),
        const Spacer(),
        TactileButton(
          height: 40,
          isCompact: true,
          backgroundColor: accent,
          shadowColor: shadow,
          textColor: fg,
          text: nextLabel,
          icon: isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
          onPressed: widget.state.isCreatingStarterDeck
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  if (isLast) {
                    notifier.completeTour();
                  } else {
                    notifier.nextStep();
                  }
                },
        ),
      ],
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  final Color accentColor;
  final double pulseValue;

  _SpotlightPainter({
    required this.targetRect,
    required this.accentColor,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;

    if (targetRect == null) {
      canvas.drawPath(fullPath, overlayPaint);
      return;
    }

    final holeRRect = RRect.fromRectAndRadius(
      targetRect!,
      const Radius.circular(16),
    );
    final holePath = Path()..addRRect(holeRRect);
    final cutout = Path.combine(
      PathOperation.difference,
      fullPath,
      holePath,
    );
    canvas.drawPath(cutout, overlayPaint);

    // Outer neon pulse ring around highlighted target
    final pulseInflate = 2.0 + pulseValue * 5.0;
    final outerGlowRRect = RRect.fromRectAndRadius(
      targetRect!.inflate(pulseInflate),
      const Radius.circular(19),
    );
    final outerGlowPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45 - pulseValue * 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawRRect(outerGlowRRect, outerGlowPaint);

    final borderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(holeRRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.pulseValue != pulseValue;
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/groq_service.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/league/data/league_repository.dart';

class LeagueExamScreen extends ConsumerStatefulWidget {
  final bool isPreviewMode;

  const LeagueExamScreen({super.key, this.isPreviewMode = false});

  @override
  ConsumerState<LeagueExamScreen> createState() => _LeagueExamScreenState();
}

class _AntiPasteTextInputFormatter extends TextInputFormatter {
  final VoidCallback onPasteBlocked;

  _AntiPasteTextInputFormatter({required this.onPasteBlocked});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length - oldValue.text.length > 2) {
      onPasteBlocked();
      return oldValue;
    }
    return newValue;
  }
}

class _LeagueExamScreenState extends ConsumerState<LeagueExamScreen>
    with WidgetsBindingObserver {
  static const int _secondsPerQuestion = 60;

  bool _isGenerating = true;
  bool _isEvaluating = false;
  bool _isFinished = false;
  bool _evalRetryNeeded = false;
  String? _errorKey;
  String? _errorDetail;

  List<LeagueExamQuestion> _questions = [];
  final List<String> _answers = [];
  List<LeagueExamEvaluationItem> _evaluations = [];
  int _currentIndex = 0;
  int _secondsLeft = _secondsPerQuestion;
  Timer? _questionTimer;

  final TextEditingController _answerCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prepareAndGenerateExam();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _questionTimer?.cancel();
    _answerCtrl.dispose();
    super.dispose();
  }

  bool get _isExamActivelyRunning =>
      !_isGenerating &&
      !_isEvaluating &&
      !_isFinished &&
      !_evalRetryNeeded &&
      _errorKey == null &&
      _questions.isNotEmpty;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isExamActivelyRunning) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _persistProgressNow();
    } else if (state == AppLifecycleState.resumed && mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(
              l10n.tr('ls_exam_warn_leave_app'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
    }
  }

  void _showPasteBlockedWarning() {
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(
            l10n.tr('ls_exam_warn_no_paste'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
  }

  void _persistProgressNow() {
    if (widget.isPreviewMode || _questions.isEmpty) return;
    if (_currentIndex >= 0 && _currentIndex < _answers.length) {
      _answers[_currentIndex] = _answerCtrl.text;
    }
    ref.read(leagueRepositoryProvider).saveExamProgress(
          currentIndex: _currentIndex,
          secondsLeft: _secondsLeft,
          answers: List<String>.from(_answers),
        );
  }

  Future<String?> _getAuthToken() async {
    try {
      return await ref
          .read(authServiceProvider)
          .verifiedCurrentUser
          ?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _prepareAndGenerateExam() async {
    setState(() {
      _isGenerating = true;
      _errorKey = null;
      _errorDetail = null;
      _evalRetryNeeded = false;
    });

    try {
      final leagueRepo = ref.read(leagueRepositoryProvider);

      // Reuse already-generated weekly questions & restore progress to save API quota and prevent reset cheat.
      if (!widget.isPreviewMode) {
        final savedQuestions = leagueRepo.getSavedExamQuestions();
        if (savedQuestions.isNotEmpty) {
          final savedProgress = leagueRepo.getSavedExamProgress();
          final restoredAnswers = List<String>.filled(savedQuestions.length, '');
          var restoredIndex = 0;
          var restoredSeconds = _secondsPerQuestion;

          if (savedProgress != null) {
            for (var i = 0;
                i < savedProgress.answers.length && i < restoredAnswers.length;
                i++) {
              restoredAnswers[i] = savedProgress.answers[i];
            }
            restoredIndex =
                savedProgress.currentIndex.clamp(0, savedQuestions.length - 1);
            restoredSeconds =
                savedProgress.secondsLeft.clamp(1, _secondsPerQuestion);
          }

          setState(() {
            _questions = savedQuestions;
            _answers
              ..clear()
              ..addAll(restoredAnswers);
            _currentIndex = restoredIndex;
            _secondsLeft = restoredSeconds;
            _answerCtrl.text = _answers[restoredIndex];
            _isGenerating = false;
          });
          _startQuestionTimer(initialSeconds: restoredSeconds);
          return;
        }
      }

      final candidateCards = await leagueRepo.getProportionalCandidateCards(
        targetCount: LeagueRepository.examQuestionCount,
      );

      if (candidateCards.isEmpty) {
        setState(() {
          _isGenerating = false;
          _errorKey = 'ls_exam_err_no_cards';
          _errorDetail = null;
        });
        return;
      }

      final settingsRepo = ref.read(settingsRepositoryProvider);
      final isPremium = ref.read(isPremiumProvider);
      final canUseAi = settingsRepo.canUseAi(isPremium: isPremium);
      final authToken = canUseAi ? await _getAuthToken() : null;

      final questions = await GroqService.generateWeeklyLeagueExam(
        candidateCards: candidateCards,
        questionCount: LeagueRepository.examQuestionCount,
        authToken: authToken,
        forceOffline: !canUseAi,
        requireOnlineApi: true,
        languageCode: ref.read(appLocaleProvider).languageCode,
        onRemoteSuccess: () {
          settingsRepo.incrementAiUsage();
        },
      );

      if (!mounted) return;
      if (questions.isEmpty) {
        setState(() {
          _isGenerating = false;
          _errorKey = 'ls_exam_err_offline_api';
          _errorDetail = null;
        });
        return;
      }

      final initialAnswers = List<String>.filled(questions.length, '');
      if (!widget.isPreviewMode) {
        await leagueRepo.saveExamQuestions(questions);
        await leagueRepo.saveExamProgress(
          currentIndex: 0,
          secondsLeft: _secondsPerQuestion,
          answers: initialAnswers,
        );
      }

      setState(() {
        _questions = questions;
        _answers
          ..clear()
          ..addAll(initialAnswers);
        _answerCtrl.text = '';
        _isGenerating = false;
        _currentIndex = 0;
        _secondsLeft = _secondsPerQuestion;
      });
      _startQuestionTimer();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _errorKey = 'ls_exam_err_connect';
        _errorDetail = '$e';
      });
    }
  }

  void _startQuestionTimer({int initialSeconds = _secondsPerQuestion}) {
    _questionTimer?.cancel();
    _secondsLeft = initialSeconds.clamp(1, _secondsPerQuestion);
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        // Automatically submit whatever text is typed even if button was not clicked.
        _submitCurrentAndNext();
      } else {
        setState(() => _secondsLeft--);
        if (_secondsLeft % 5 == 0) {
          _persistProgressNow();
        }
      }
    });
  }

  Future<void> _submitCurrentAndNext() async {
    _questionTimer?.cancel();
    _answers[_currentIndex] = _answerCtrl.text.trim();
    HapticFeedback.selectionClick();

    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _answerCtrl.text = _answers[_currentIndex];
        _secondsLeft = _secondsPerQuestion;
      });
      _persistProgressNow();
      _startQuestionTimer();
      return;
    }

    _persistProgressNow();
    await _finishAndEvaluateAll();
  }

  Future<void> _finishAndEvaluateAll() async {
    setState(() {
      _isEvaluating = true;
      _evalRetryNeeded = false;
    });

    final settingsRepo = ref.read(settingsRepositoryProvider);
    final isPremium = ref.read(isPremiumProvider);
    final canUseAi = settingsRepo.canUseAi(isPremium: isPremium);
    final authToken = canUseAi ? await _getAuthToken() : null;

    final submissions = [
      for (var i = 0; i < _questions.length; i++)
        {
          'number': '${_questions[i].number}',
          'deckName': _questions[i].deckName,
          'question': _questions[i].question,
          'referenceFront': _questions[i].referenceFront,
          'referenceBack': _questions[i].referenceBack,
          'userAnswer': _answers[i],
        },
    ];

    final evaluations = await GroqService.evaluateWeeklyLeagueExamBatch(
      submissions: submissions,
      authToken: authToken,
      forceOffline: !canUseAi,
      requireOnlineApi: true,
      languageCode: ref.read(appLocaleProvider).languageCode,
      onRemoteSuccess: () {
        settingsRepo.incrementAiUsage();
      },
    );

    if (!mounted) return;
    if (evaluations.isEmpty) {
      setState(() {
        _isEvaluating = false;
        _evalRetryNeeded = true;
      });
      return;
    }

    final totalScore = evaluations.fold<int>(0, (sum, e) => sum + e.score);
    final reviewDetails = [
      for (var i = 0; i < _questions.length; i++)
        {
          'number': _questions[i].number,
          'deckName': _questions[i].deckName,
          'question': _questions[i].question,
          'userAnswer': _answers[i],
          'score': i < evaluations.length ? evaluations[i].score : 0,
          'feedback': i < evaluations.length ? evaluations[i].feedback : '',
        },
    ];

    if (!widget.isPreviewMode) {
      await ref
          .read(leagueRepositoryProvider)
          .saveExamScoreThisWeek(totalScore, reviewDetails);
    }

    await OsIntegrationService.instance.playSoundEffect('streak');
    if (!mounted) return;
    setState(() {
      _evaluations = evaluations;
      _isEvaluating = false;
      _isFinished = true;
    });
  }

  String _resolveErrorMessage(AppLocalizations l10n) {
    if (_errorKey == null) return '';
    if (_errorDetail != null) {
      return l10n.tr(_errorKey!, {'err': _errorDetail!});
    }
    return l10n.tr(_errorKey!);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop:
          _isFinished ||
          _errorKey != null ||
          _evalRetryNeeded ||
          widget.isPreviewMode,
      child: Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            widget.isPreviewMode
                ? l10n.tr('ls_exam_title_preview')
                : l10n.tr('ls_exam_title_official'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ),
        body: SafeArea(
          child: _isGenerating
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          l10n.tr('ls_exam_preparing'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : (_errorKey != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.wifi_off_rounded,
                                size: 48,
                                color: AppColors.tactileOrange,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _resolveErrorMessage(l10n),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  TactileButton.blue(
                                    height: 42,
                                    isCompact: true,
                                    text: l10n.tr('ls_btn_back'),
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                  ),
                                  const SizedBox(width: 10),
                                  TactileButton.green(
                                    height: 42,
                                    isCompact: true,
                                    text: l10n.tr('common_retry'),
                                    onPressed: _prepareAndGenerateExam,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )
                    : (_isEvaluating
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const CircularProgressIndicator(),
                                    const SizedBox(height: 16),
                                    Text(
                                      l10n.tr('ls_exam_evaluating'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : (_evalRetryNeeded
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.cloud_off_rounded,
                                            size: 48,
                                            color: AppColors.tactileOrange,
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            l10n.tr('ls_exam_eval_offline'),
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 18),
                                          TactileButton.green(
                                            height: 44,
                                            isCompact: true,
                                            text: l10n.tr('ls_exam_retry_eval'),
                                            onPressed: _finishAndEvaluateAll,
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : (_isFinished
                                      ? _buildResultsView(isDark, l10n)
                                      : _buildQuestionView(isDark, l10n))))),
        ),
      ),
    );
  }

  Widget _buildQuestionView(bool isDark, AppLocalizations l10n) {
    final q = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor:
                  isDark ? AppColors.darkBorder : AppColors.lightBorder,
              valueColor: AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.tr('ls_exam_question_progress', {
                    'cur': _currentIndex + 1,
                    'total': _questions.length,
                  }),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1CB0F6).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    q.deckName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1CB0F6),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (_secondsLeft <= 10
                          ? AppColors.error
                          : AppColors.tactileOrange)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.tr('ls_exam_seconds_left', {'sec': _secondsLeft}),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: _secondsLeft <= 10
                        ? AppColors.error
                        : AppColors.tactileOrange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Prevent copying question text during exam.
          SelectionContainer.disabled(
            child: TactileCard(
              padding: const EdgeInsets.all(18),
              child: Text(
                q.question,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.45,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Actions(
            actions: <Type, Action<Intent>>{
              PasteTextIntent: CallbackAction<PasteTextIntent>(
                onInvoke: (_) {
                  _showPasteBlockedWarning();
                  return null;
                },
              ),
            },
            child: TextField(
              controller: _answerCtrl,
              maxLines: 5,
              minLines: 3,
              contextMenuBuilder: (context, editableTextState) =>
                  const SizedBox.shrink(),
              inputFormatters: [
                _AntiPasteTextInputFormatter(
                  onPasteBlocked: _showPasteBlockedWarning,
                ),
              ],
              onChanged: (value) {
                if (_currentIndex >= 0 && _currentIndex < _answers.length) {
                  _answers[_currentIndex] = value;
                  _persistProgressNow();
                }
              },
              decoration: InputDecoration(
                hintText: l10n.tr('ls_exam_answer_hint'),
                filled: true,
                fillColor: isDark
                    ? AppColors.darkSurfaceElevated
                    : AppColors.lightSurfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          TactileButton.green(
            height: 46,
            icon: _currentIndex == _questions.length - 1
                ? Icons.check_circle_rounded
                : Icons.arrow_forward_rounded,
            text: _currentIndex == _questions.length - 1
                ? l10n.tr('ls_exam_submit_finish')
                : l10n.tr('ls_exam_save_next'),
            onPressed: _submitCurrentAndNext,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsView(bool isDark, AppLocalizations l10n) {
    final totalScore = _evaluations.fold<int>(0, (sum, e) => sum + e.score);
    final avgAccuracy = _evaluations.isEmpty
        ? 0
        : (totalScore / _evaluations.length).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
      children: [
        TactileCard(
          accentColor: AppColors.primary.withValues(alpha: 0.6),
          child: Column(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 42)),
              const SizedBox(height: 6),
              Text(
                widget.isPreviewMode
                    ? l10n.tr('ls_exam_done_preview_title')
                    : l10n.tr('ls_exam_done_official_title'),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tr('ls_exam_total_points', {
                  'score': totalScore,
                  'max': _questions.length * 100,
                }),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tr(
                  widget.isPreviewMode
                      ? 'ls_exam_avg_accuracy_preview'
                      : 'ls_exam_avg_accuracy_official',
                  {'pct': avgAccuracy},
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TactileButton.green(
                height: 44,
                text: l10n.tr('ls_exam_back_to_standings'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          l10n.tr('ls_exam_eval_list_title'),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        ...List.generate(_questions.length, (i) {
          final q = _questions[i];
          final eval = i < _evaluations.length
              ? _evaluations[i]
              : const LeagueExamEvaluationItem(
                  number: 0,
                  score: 0,
                  feedback: '',
                );
          final ans = i < _answers.length ? _answers[i] : '';
          final scoreColor = eval.score >= 70
              ? AppColors.primary
              : (eval.score >= 40
                    ? AppColors.tactileOrange
                    : AppColors.error);

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TactileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.tr('ls_exam_item_header', {
                          'num': q.number,
                          'deck': q.deckName,
                        }),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkTextSecondary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scoreColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${eval.score} / 100',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: scoreColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    q.question,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('ls_exam_your_answer', {
                      'ans': ans.isEmpty
                          ? l10n.tr('ls_exam_empty_answer')
                          : ans,
                    }),
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle:
                          ans.isEmpty ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('ls_exam_ai_feedback', {'feedback': eval.feedback}),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

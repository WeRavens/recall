import 'dart:async';
import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/deck_file_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/deck_transfer_animation_widget.dart';
import 'package:recall/core/widgets/delete_with_cloud_dialog.dart';
import 'package:recall/core/widgets/markdown_card_view.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:recall/features/decks/presentation/deck_editor_dialog.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';
import 'package:recall/core/widgets/tactile_button.dart';

class DeckDetailScreen extends ConsumerStatefulWidget {
  final String deckId;
  final String? highlightCardId;
  final String? highlightSubDeckId;

  const DeckDetailScreen({
    super.key,
    required this.deckId,
    this.highlightCardId,
    this.highlightSubDeckId,
  });

  @override
  ConsumerState<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends ConsumerState<DeckDetailScreen> {
  DeckEntry? _deck;
  bool _isLoadingDeck = true;
  static const int _subDeckCardPageSize = 40;
  final Set<String> _expandedSubDecks = {};
  final Map<String, int> _subDeckVisibleLimits = {};
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inDeckSearchCtrl = TextEditingController();
  final GlobalKey _highlightItemKey = GlobalKey();
  String _inDeckSearchQuery = '';
  bool _showFloatingCollapse = false;
  String? _activeHighlightCardId;
  String? _activeHighlightSubDeckId;
  bool _didScrollToHighlight = false;
  Timer? _highlightClearTimer;

  @override
  void initState() {
    super.initState();
    _activeHighlightCardId = widget.highlightCardId;
    _activeHighlightSubDeckId = widget.highlightSubDeckId;
    if (_activeHighlightSubDeckId != null &&
        _activeHighlightSubDeckId!.isNotEmpty) {
      _expandedSubDecks.add(_activeHighlightSubDeckId!);
    }
    _scrollController.addListener(_onDetailScroll);
    if (_activeHighlightCardId != null || _activeHighlightSubDeckId != null) {
      _highlightClearTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) {
          setState(() {
            _activeHighlightCardId = null;
            _activeHighlightSubDeckId = null;
          });
        }
      });
    }
    DeckEntry? cachedDeck = ref
        .read(singleDeckWithCountProvider(widget.deckId))
        .value
        ?.deck;
    if (cachedDeck == null) {
      final rootDecks = ref.read(decksStreamProvider).value;
      if (rootDecks != null) {
        for (final item in rootDecks) {
          if (item.deck.id == widget.deckId) {
            cachedDeck = item.deck;
            break;
          }
        }
      }
    }
    if (cachedDeck != null) {
      _deck = cachedDeck;
      _isLoadingDeck = false;
    }
    _loadDeck();
  }

  @override
  void dispose() {
    _highlightClearTimer?.cancel();
    _scrollController.removeListener(_onDetailScroll);
    _scrollController.dispose();
    _inDeckSearchCtrl.dispose();
    super.dispose();
  }

  void _onDetailScroll() {
    if (!_scrollController.hasClients) return;
    final shouldShow =
        _scrollController.offset > 160 &&
        _expandedSubDecks.isNotEmpty &&
        _inDeckSearchQuery.isEmpty;
    if (shouldShow != _showFloatingCollapse) {
      setState(() => _showFloatingCollapse = shouldShow);
    }
  }

  void _collapseAllSubDecksAndScrollTop() {
    HapticFeedback.selectionClick();
    setState(() {
      _expandedSubDecks.clear();
      _showFloatingCollapse = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _scheduleHighlightScrollIfNeeded() {
    if (_didScrollToHighlight) return;
    if (_activeHighlightCardId == null && _activeHighlightSubDeckId == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didScrollToHighlight) return;
      final ctx = _highlightItemKey.currentContext;
      if (ctx != null) {
        _didScrollToHighlight = true;
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: 0.12,
        );
      }
    });
  }

  Future<void> _loadDeck() async {
    final d = await ref
        .read(decksRepositoryProvider)
        .getDeckById(widget.deckId);
    if (mounted) {
      setState(() {
        _deck = d;
        _isLoadingDeck = false;
      });
    }
  }

  void _refreshDeckCounts([String? targetDeckId]) {
    ref.invalidate(singleDeckWithCountProvider(widget.deckId));
    ref.invalidate(deckFlashcardsProvider(widget.deckId));
    if (targetDeckId != null && targetDeckId != widget.deckId) {
      ref.invalidate(deckFlashcardsProvider(targetDeckId));
    }
    ref.invalidate(subDecksStreamProvider(widget.deckId));
    ref.invalidate(decksStreamProvider);
    ref.invalidate(statisticsProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingDeck) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_deck == null) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).tr('dd_title')),
        ),
        body: Center(
          child: Text(AppLocalizations.of(context).tr('dd_not_found')),
        ),
      );
    }

    final cardsAsync = ref.watch(deckFlashcardsProvider(widget.deckId));
    final subDecksAsync = ref.watch(subDecksStreamProvider(widget.deckId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final hasContent =
        (cardsAsync.value?.isNotEmpty ?? false) ||
        (subDecksAsync.value?.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(_deck!.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: AppLocalizations.of(context).tr('dd_edit_tooltip'),
            onPressed: () => _editDeck(context),
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: AppLocalizations.of(context).tr('sg_title'),
            onPressed: () async {
              await context.push('/generate?deckId=${widget.deckId}');
              if (mounted) _refreshDeckCounts();
            },
          ),
          IconButton(
            icon: Icon(Icons.share),
            tooltip: AppLocalizations.of(context).tr('dd_export_tooltip'),
            onPressed: () => _exportThisDeck(context),
          ),
        ],
      ),
      floatingActionButton: hasContent
          ? FloatingActionButton(
              heroTag: 'deck_detail_fab',
              onPressed: () => _showQuickAddSheet(context, isDark),
              backgroundColor: AppColors.primary,
              foregroundColor: const Color(0xFF041E15),
              elevation: 4,
              shape: const CircleBorder(),
              tooltip: AppLocalizations.of(context).tr('dd_add_tooltip'),
              child: const Icon(Icons.add_rounded, size: 28),
            )
          : null,
      body: Column(
        children: [
          // Header Card (with cover wallpaper support)
          _buildHeaderCard(context),

          if (hasContent)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: TextField(
                controller: _inDeckSearchCtrl,
                onChanged: (val) => setState(() {
                  _inDeckSearchQuery = val.trim();
                }),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  hintText: AppLocalizations.of(context).tr('dd_search_hint'),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _inDeckSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _inDeckSearchCtrl.clear();
                            setState(() => _inDeckSearchQuery = '');
                          },
                        )
                      : null,
                ),
              ),
            ),

          // Cards & Sub-Deck Navigator Section + Floating Quick-Collapse Pill
          Expanded(
            child: Stack(
              children: [
                _buildNavigatorAndCards(context, cardsAsync),
                if (_expandedSubDecks.isNotEmpty &&
                    _showFloatingCollapse &&
                    _inDeckSearchQuery.isEmpty)
                  Positioned(
                    left: 16,
                    bottom: 18,
                    child: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(24),
                      color: AppColors.accent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: _collapseAllSubDecksAndScrollTop,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.keyboard_arrow_up_rounded,
                                size: 20,
                                color: Color(0xFF041E15),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                AppLocalizations.of(
                                  context,
                                ).tr('dd_close_subdeck'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF041E15),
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
        ],
      ),
    );
  }

  void _showQuickAddSheet(BuildContext context, bool isDark) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppLocalizations.of(context).tr('dd_add_to_deck'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    AppLocalizations.of(context).tr('dd_add_card'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    AppLocalizations.of(context).tr('dd_add_card_sub'),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.darkTextMuted,
                  ),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showAddCardDialog(context);
                  },
                ),
                Divider(height: 16, thickness: 0.8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.create_new_folder_outlined,
                      color: AppColors.accent,
                    ),
                  ),
                  title: Text(
                    AppLocalizations.of(context).tr('dd_add_subdeck'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    AppLocalizations.of(context).tr('dd_add_subdeck_sub'),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.darkTextMuted,
                  ),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _showAddSubDeckDialog(context);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddSubDeckDialog(BuildContext context) {
    DeckEditorDialog.show(
      context: context,
      parentId: widget.deckId,
      onSave:
          ({
            required name,
            groupName,
            required description,
            required coverImagePath,
            parentId,
          }) async {
            await ref
                .read(decksRepositoryProvider)
                .createDeck(
                  name,
                  parentId: parentId,
                  groupName: groupName ?? 'Umum',
                  description: description,
                  coverImagePath: coverImagePath,
                );
            _refreshDeckCounts();
          },
    );
  }

  void _showAddCardDialog(BuildContext context, {String? targetDeckId}) {
    CardEditorDialog.show(
      context: context,
      deckId: targetDeckId ?? widget.deckId,
      onSave:
          ({
            required String deckId,
            required String front,
            required String back,
            required List<String> tags,
          }) async {
            await ref
                .read(flashcardsRepositoryProvider)
                .createFlashcard(
                  deckId: deckId,
                  front: front,
                  back: back,
                  tagNames: tags,
                );
            _refreshDeckCounts(deckId);
          },
    );
  }

  bool _cardMatchesQuery(FlashcardWithTags item, String queryLower) {
    return item.card.front.toLowerCase().contains(queryLower) ||
        item.card.back.toLowerCase().contains(queryLower) ||
        item.tags.any((t) => t.name.toLowerCase().contains(queryLower));
  }

  Widget _buildNavigatorAndCards(
    BuildContext context,
    AsyncValue<List<FlashcardWithTags>> directCardsAsync,
  ) {
    final subDecksAsync = ref.watch(subDecksStreamProvider(widget.deckId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return subDecksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Text(
          AppLocalizations.of(
            context,
          ).tr('common_error_with_msg', {'err': err}),
        ),
      ),
      data: (subDecks) {
        return directCardsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Text(
              AppLocalizations.of(
                context,
              ).tr('common_error_with_msg', {'err': err}),
            ),
          ),
          data: (directCards) {
            final hasSubDecks = subDecks.isNotEmpty;
            final hasDirectCards = directCards.isNotEmpty;

            if (!hasSubDecks && !hasDirectCards) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.account_tree_outlined,
                        size: 54,
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted,
                      ),
                      SizedBox(height: 14),
                      Text(
                        AppLocalizations.of(context).tr('dd_empty_title'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppLocalizations.of(context).tr('dd_empty_sub'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TactileButton.outlinedCyan(
                            height: 42,
                            onPressed: () => _showAddSubDeckDialog(context),
                            icon: Icons.create_new_folder_outlined,
                            text: AppLocalizations.of(
                              context,
                            ).tr('dd_add_sub_short'),
                          ),
                          const SizedBox(width: 12),
                          TactileButton.green(
                            height: 42,
                            onPressed: () => _showAddCardDialog(context),
                            icon: Icons.add,
                            text: AppLocalizations.of(
                              context,
                            ).tr('dd_add_card'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }

            final queryLower = _inDeckSearchQuery.trim().toLowerCase();
            final isSearching = queryLower.isNotEmpty;

            final subCardsMap = <String, AsyncValue<List<FlashcardWithTags>>>{
              for (final sub in subDecks)
                sub.deck.id: ref.watch(deckFlashcardsProvider(sub.deck.id)),
            };

            final visibleDirectCards = isSearching
                ? directCards
                      .where((c) => _cardMatchesQuery(c, queryLower))
                      .toList()
                : List<FlashcardWithTags>.from(directCards);

            final visibleSubDecks = <DeckWithCount>[];
            for (final sub in subDecks) {
              if (!isSearching) {
                visibleSubDecks.add(sub);
                continue;
              }
              final nameMatches = sub.deck.name.toLowerCase().contains(
                queryLower,
              );
              final subCardsAsync = subCardsMap[sub.deck.id];
              final cards = subCardsAsync?.value;
              if (cards == null) {
                // Keep sub-deck visible while its cards load so matches don't flicker.
                visibleSubDecks.add(sub);
              } else if (nameMatches ||
                  cards.any((c) => _cardMatchesQuery(c, queryLower))) {
                visibleSubDecks.add(sub);
              }
            }

            if (_activeHighlightSubDeckId != null &&
                visibleSubDecks.length > 1) {
              final idx = visibleSubDecks.indexWhere(
                (s) => s.deck.id == _activeHighlightSubDeckId,
              );
              if (idx > 0) {
                final target = visibleSubDecks.removeAt(idx);
                visibleSubDecks.insert(0, target);
              }
            }

            if (_activeHighlightCardId != null &&
                visibleDirectCards.length > 1) {
              final idx = visibleDirectCards.indexWhere(
                (c) => c.card.id == _activeHighlightCardId,
              );
              if (idx > 0) {
                final target = visibleDirectCards.removeAt(idx);
                visibleDirectCards.insert(0, target);
              }
            }

            final anySubLoading =
                isSearching && subCardsMap.values.any((a) => a.isLoading);
            if (isSearching &&
                visibleSubDecks.isEmpty &&
                visibleDirectCards.isEmpty &&
                !anySubLoading) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 48,
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppLocalizations.of(context).tr(
                          'dk_dd_no_search_results',
                          {'query': _inDeckSearchQuery},
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            _scheduleHighlightScrollIfNeeded();

            return CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      if (visibleSubDecks.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.account_tree_rounded,
                                      size: 16,
                                      color: AppColors.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppLocalizations.of(
                                        context,
                                      ).tr('dk_dd_section_navigator'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.2,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                GestureDetector(
                                  onTap: () => _showAddSubDeckDialog(context),
                                  child: Text(
                                    AppLocalizations.of(
                                      context,
                                    ).tr('dd_add_sub_short'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverList.builder(
                          itemCount: visibleSubDecks.length,
                          itemBuilder: (context, index) {
                            final subDeckItem = visibleSubDecks[index];
                            return RepaintBoundary(
                              child: _buildSubDeckAccordion(
                                context,
                                subDeckItem,
                                isDark,
                                subCardsAsyncOverride:
                                    subCardsMap[subDeckItem.deck.id],
                                searchQueryLower: queryLower,
                              ),
                            );
                          },
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                      ],
                      if (visibleDirectCards.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.style_outlined,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  hasSubDecks
                                      ? AppLocalizations.of(context).tr(
                                          'dd_general_cards',
                                          {'n': visibleDirectCards.length},
                                        )
                                      : AppLocalizations.of(context).tr(
                                          'dd_all_cards',
                                          {'n': visibleDirectCards.length},
                                        ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverList.builder(
                          itemCount: visibleDirectCards.length,
                          itemBuilder: (context, index) => RepaintBoundary(
                            child: _buildCardTile(
                              context,
                              visibleDirectCards[index],
                              isDark,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSubDeckAccordion(
    BuildContext context,
    DeckWithCount subDeckItem,
    bool isDark, {
    AsyncValue<List<FlashcardWithTags>>? subCardsAsyncOverride,
    String searchQueryLower = '',
  }) {
    final isSearching = searchQueryLower.isNotEmpty;
    final isExpanded =
        isSearching || _expandedSubDecks.contains(subDeckItem.deck.id);
    final isSubHighlighted = _activeHighlightSubDeckId == subDeckItem.deck.id;
    final attachHighlightKeyToSubDeck =
        isSubHighlighted && _activeHighlightCardId == null;
    final AsyncValue<List<FlashcardWithTags>> subCardsAsync =
        subCardsAsyncOverride ??
        ref.watch(deckFlashcardsProvider(subDeckItem.deck.id));

    return Container(
      key: attachHighlightKeyToSubDeck ? _highlightItemKey : null,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSubHighlighted
            ? AppColors.accent.withValues(alpha: isDark ? 0.14 : 0.08)
            : (isDark ? const Color(0xFF0F171C) : Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSubHighlighted
              ? AppColors.accent
              : isExpanded
              ? AppColors.accent.withValues(alpha: 0.5)
              : (isDark ? const Color(0xFF1E2B32) : const Color(0xFFE2E8F0)),
          width: isSubHighlighted ? 1.8 : 1.2,
        ),
      ),
      child: Column(
        children: [
          // Sub-deck Header Row (Accordion Clickable)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (isExpanded) {
                  _expandedSubDecks.remove(subDeckItem.deck.id);
                  if (_expandedSubDecks.isEmpty) {
                    _showFloatingCollapse = false;
                  }
                } else {
                  _expandedSubDecks.add(subDeckItem.deck.id);
                }
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _onDetailScroll();
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    size: 22,
                    color: (isExpanded || isSubHighlighted)
                        ? AppColors.accent
                        : (isDark
                              ? AppColors.darkTextMuted
                              : AppColors.lightTextMuted),
                  ),
                  SizedBox(width: 8),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: subDeckItem.dueCards > 0
                          ? AppColors.accent
                          : const Color(0xFF536974),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      subDeckItem.deck.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: (isExpanded || isSubHighlighted)
                            ? AppColors.accent
                            : (isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary),
                      ),
                    ),
                  ),
                  if (isSubHighlighted) ...[
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        AppLocalizations.of(context).tr('dk_dd_highlighted'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                  Text(
                    '${subDeckItem.dueCards}/${subDeckItem.totalCards}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted,
                    ),
                  ),
                  SizedBox(width: 8),
                  // Study button for this subdeck only
                  IconButton(
                    icon: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 22,
                      color: AppColors.primary,
                    ),
                    tooltip: AppLocalizations.of(
                      context,
                    ).tr('dd_study_section'),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () async {
                      await context.push('/study?deckId=${subDeckItem.deck.id}');
                      if (mounted) _refreshDeckCounts(subDeckItem.deck.id);
                    },
                  ),
                  SizedBox(width: 6),
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 18,
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onSelected: (val) async {
                      if (val == 'add_card') {
                        _showAddCardDialog(
                          context,
                          targetDeckId: subDeckItem.deck.id,
                        );
                      } else if (val == 'delete_subdeck') {
                        final dlgL10n = AppLocalizations.of(context);
                        final res = await showDeleteConfirmationWithCloudOption(
                          context: context,
                          ref: ref,
                          title: dlgL10n.tr('dk_delete_deck_title'),
                          body: dlgL10n.tr('dk_delete_deck_body', {
                            'name': subDeckItem.deck.name,
                          }),
                        );
                        if (res == null || !mounted) return;
                        final decksRepo = ref.read(decksRepositoryProvider);
                        final subtree = res.deleteFromCloud
                            ? await decksRepo.collectDeckSubtreeAndCardIds(
                                subDeckItem.deck.id,
                              )
                            : (deckIds: <String>{}, cardIds: <String>{});
                        await decksRepo.deleteDeck(subDeckItem.deck.id);
                        _refreshDeckCounts(subDeckItem.deck.id);
                        final cloudMsg = await propagateCloudDeletion(
                          ref: ref,
                          deleteFromCloud: res.deleteFromCloud,
                          deckIds: subtree.deckIds,
                          cardIds: subtree.cardIds,
                        );
                        if (cloudMsg != null && mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(cloudMsg)),
                          );
                        }
                      }
                    },
                    itemBuilder: (ctx) {
                      final menuL10n = AppLocalizations.of(ctx);
                      return [
                        PopupMenuItem(
                          value: 'add_card',
                          child: Row(
                            children: [
                              const Icon(Icons.add, size: 16),
                              const SizedBox(width: 8),
                              Text(menuL10n.tr('dd_add_card_here')),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete_subdeck',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete,
                                color: AppColors.error,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                menuL10n.tr('dd_delete_section'),
                                style: TextStyle(color: AppColors.error),
                              ),
                            ],
                          ),
                        ),
                      ];
                    },
                  ),
                ],
              ),
            ),
          ),

          // Sub-deck Children (Cards inside this Sub-Deck)
          if (isExpanded)
            subCardsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  AppLocalizations.of(
                    context,
                  ).tr('dk_load_cards_error', {'err': err}),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              data: (cards) {
                final nameMatches =
                    isSearching &&
                    subDeckItem.deck.name.toLowerCase().contains(
                      searchQueryLower,
                    );
                var displayCards = isSearching
                    ? cards
                          .where((c) => _cardMatchesQuery(c, searchQueryLower))
                          .toList()
                    : List<FlashcardWithTags>.from(cards);
                if (isSearching && displayCards.isEmpty && nameMatches) {
                  displayCards = List<FlashcardWithTags>.from(cards);
                }

                if (_activeHighlightCardId != null && displayCards.length > 1) {
                  final idx = displayCards.indexWhere(
                    (c) => c.card.id == _activeHighlightCardId,
                  );
                  if (idx > 0) {
                    final target = displayCards.removeAt(idx);
                    displayCards.insert(0, target);
                  }
                }

                if (displayCards.isEmpty) {
                  if (isSearching) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Row(
                      children: [
                        Text(
                          AppLocalizations.of(
                            context,
                          ).tr('dk_dd_no_cards_in_section'),
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkTextMuted
                                : AppColors.lightTextMuted,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _showAddCardDialog(
                            context,
                            targetDeckId: subDeckItem.deck.id,
                          ),
                          child: Text(
                            AppLocalizations.of(context).tr('dk_add_short'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final baseLimit =
                    _subDeckVisibleLimits[subDeckItem.deck.id] ??
                    _subDeckCardPageSize;
                var effectiveLimit = baseLimit;
                if (!isSearching && _activeHighlightCardId != null) {
                  final hiIdx = displayCards.indexWhere(
                    (c) => c.card.id == _activeHighlightCardId,
                  );
                  if (hiIdx >= effectiveLimit) {
                    effectiveLimit = hiIdx + 10;
                  }
                }
                final renderedCards = isSearching
                    ? displayCards
                    : displayCards.take(effectiveLimit).toList();
                final remainingCards =
                    displayCards.length - renderedCards.length;

                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    children: [
                      Divider(
                        height: 1,
                        color: isDark
                            ? const Color(0xFF1E2B32)
                            : const Color(0xFFE2E8F0),
                      ),
                      const SizedBox(height: 8),
                      ...renderedCards.map(
                        (cardItem) => RepaintBoundary(
                          child: _buildCardSubItem(context, cardItem, isDark),
                        ),
                      ),
                      if (remainingCards > 0) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _subDeckVisibleLimits[subDeckItem.deck.id] =
                                    effectiveLimit + _subDeckCardPageSize;
                              });
                            },
                            icon: const Icon(
                              Icons.expand_more_rounded,
                              size: 18,
                            ),
                            label: Text(
                              AppLocalizations.of(context).tr(
                                'dk_dd_show_more_cards',
                                {
                                  'n': remainingCards < _subDeckCardPageSize
                                      ? remainingCards
                                      : _subDeckCardPageSize,
                                  'rem': remainingCards,
                                },
                              ),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.accent,
                              side: BorderSide(
                                color: AppColors.accent.withValues(alpha: 0.45),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (!isSearching) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _expandedSubDecks.remove(subDeckItem.deck.id);
                                if (_expandedSubDecks.isEmpty) {
                                  _showFloatingCollapse = false;
                                }
                              });
                            },
                            icon: const Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 18,
                            ),
                            label: Text(
                              AppLocalizations.of(
                                context,
                              ).tr('dk_dd_close_section'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.accent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCardSubItem(
    BuildContext context,
    FlashcardWithTags cardItem,
    bool isDark,
  ) {
    final isDue =
        cardItem.card.nextReviewAt.isBefore(DateTime.now()) ||
        cardItem.card.repetitionCount == 0;
    final isHighlighted = _activeHighlightCardId == cardItem.card.id;

    return Container(
      key: isHighlighted ? _highlightItemKey : null,
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.12)
            : (isDark ? const Color(0xFF131D24) : const Color(0xFFF8FAFC)),
        borderRadius: BorderRadius.circular(8),
        border: isHighlighted
            ? Border.all(color: AppColors.primary, width: 1.6)
            : null,
      ),
      child: Row(
        children: [
          Icon(
            isDue ? Icons.circle : Icons.circle_outlined,
            size: 10,
            color: isDue ? AppColors.primary : const Color(0xFF64748B),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              MarkdownCardView.plainTextPreview(
                cardItem.card.front,
                l10n: AppLocalizations.of(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
          if (isHighlighted)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                AppLocalizations.of(context).tr('dk_dd_highlighted'),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_horiz_rounded,
              size: 16,
              color: isDark
                  ? AppColors.darkTextMuted
                  : AppColors.lightTextMuted,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onSelected: (val) {
              if (val == 'edit') {
                _showEditCardDialog(context, cardItem);
              } else if (val == 'delete') {
                _showDeleteCardDialog(context, cardItem);
              }
            },
            itemBuilder: (ctx) {
              final menuL10n = AppLocalizations.of(ctx);
              return [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(menuL10n.tr('common_edit')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    menuL10n.tr('common_delete'),
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCardTile(
    BuildContext context,
    FlashcardWithTags item,
    bool isDark,
  ) {
    final isHighlighted = _activeHighlightCardId == item.card.id;

    return Card(
      key: isHighlighted ? _highlightItemKey : null,
      margin: const EdgeInsets.only(bottom: 12),
      color: isHighlighted
          ? AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.08)
          : null,
      shape: isHighlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppColors.primary, width: 1.8),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            AppLocalizations.of(
                              context,
                            ).tr('dk_card_question_upper'),
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          if (isHighlighted) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                ).tr('dk_dd_highlighted'),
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
                      const SizedBox(height: 4),
                      MarkdownCardView(
                        content: item.card.front,
                        isRevealed: true,
                        baseStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) async {
                    if (val == 'edit') {
                      _showEditCardDialog(context, item);
                    } else if (val == 'delete') {
                      _showDeleteCardDialog(context, item);
                    } else if (val == 'toggle_active') {
                      await ref
                          .read(flashcardsRepositoryProvider)
                          .setFlashcardActive(
                            item.card.id,
                            item.card.isSuspended,
                          );
                      _refreshDeckCounts(item.card.deckId);
                    }
                  },
                  itemBuilder: (ctx) {
                    final menuL10n = AppLocalizations.of(ctx);
                    return [
                      PopupMenuItem(
                        value: 'toggle_active',
                        child: Row(
                          children: [
                            Icon(
                              item.card.isSuspended
                                  ? Icons.play_circle_outline
                                  : Icons.pause_circle_outline,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              item.card.isSuspended
                                  ? menuL10n.tr('dk_activate_card')
                                  : menuL10n.tr('dk_deactivate_card'),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit, size: 18),
                            const SizedBox(width: 8),
                            Text(menuL10n.tr('common_edit')),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: AppColors.error, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              menuL10n.tr('common_delete'),
                              style: TextStyle(color: AppColors.error),
                            ),
                          ],
                        ),
                      ),
                    ];
                  },
                ),
              ],
            ),
            const Divider(height: 20),
            Text(
              AppLocalizations.of(context).tr('dk_card_answer_upper'),
              style: TextStyle(
                color: AppColors.accent,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            MarkdownCardView(
              content: item.card.back,
              isAnswer: true,
              isRevealed: true,
              baseStyle: TextStyle(
                fontSize: 14,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            if (item.tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: item.tags.map((t) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBackground
                          : Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: Text(
                      '#${t.name}',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  AppLocalizations.of(context).tr('dk_card_srs_meta', {
                    'days': item.card.intervalDays,
                    'reps': item.card.repetitionCount,
                    'ef': item.card.easeFactor,
                  }),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCardDialog(BuildContext context, FlashcardWithTags item) {
    CardEditorDialog.show(
      context: context,
      deckId: widget.deckId,
      initialCard: item,
      onSave:
          ({
            required String deckId,
            required String front,
            required String back,
            required List<String> tags,
          }) async {
            await ref
                .read(flashcardsRepositoryProvider)
                .updateFlashcard(
                  id: item.card.id,
                  front: front,
                  back: back,
                  tagNames: tags,
                );
            _refreshDeckCounts(item.card.deckId);
          },
    );
  }

  Future<void> _showDeleteCardDialog(
    BuildContext context,
    FlashcardWithTags item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final res = await showDeleteConfirmationWithCloudOption(
      context: context,
      ref: ref,
      title: l10n.tr('dk_delete_card_title'),
      body: l10n.tr('dk_delete_card_body'),
    );
    if (res == null || !mounted) return;

    await ref.read(flashcardsRepositoryProvider).deleteFlashcard(item.card.id);
    _refreshDeckCounts(item.card.deckId);

    final cloudMsg = await propagateCloudDeletion(
      ref: ref,
      deleteFromCloud: res.deleteFromCloud,
      cardIds: {item.card.id},
    );
    if (cloudMsg != null && mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text(cloudMsg)),
      );
    }
  }

  Widget _buildAnkiExportOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required bool isDark,
    required bool isExporting,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: isExporting ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.lightSurfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.darkTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.darkTextMuted,
            ),
          ],
        ),
      ),
    );
  }

  void _exportThisDeck(BuildContext context) {
    if (_deck == null) return;
    final deck = _deck!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        bool isExporting = false;

        return StatefulBuilder(
          builder: (bottomSheetCtx, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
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
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.share_rounded,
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
                                l10n.tr('dk_export_deck_title', {
                                  'name': deck.name,
                                }),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.tr('dk_export_deck_sub'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.darkTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Option 1: File .recall (Native Recall format)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: isExporting
                          ? null
                          : () async {
                              setSheetState(() => isExporting = true);
                              try {
                                await DeckFileService.exportDeckAsRecallFile(
                                  deckId: deck.id,
                                  deckName: deck.name,
                                  settingsRepo: ref.read(
                                    settingsRepositoryProvider,
                                  ),
                                );
                                if (bottomSheetCtx.mounted) {
                                  Navigator.pop(bottomSheetCtx);
                                }
                              } catch (e) {
                                setSheetState(() => isExporting = false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.tr('dk_export_error', {'err': e}),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.lightSurfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Color(
                                  0xFF00E599,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.inventory_2_rounded,
                                color: Color(0xFF00E599),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.tr('dk_export_recall_title'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.tr('dk_export_recall_sub'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.darkTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: AppColors.darkTextMuted,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Option 2: File .csv (Spreadsheet format)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: isExporting
                          ? null
                          : () async {
                              setSheetState(() => isExporting = true);
                              try {
                                await DeckFileService.exportDeckAsCsvFile(
                                  deckId: deck.id,
                                  deckName: deck.name,
                                  db: ref.read(databaseProvider),
                                );
                                if (bottomSheetCtx.mounted) {
                                  Navigator.pop(bottomSheetCtx);
                                }
                              } catch (e) {
                                setSheetState(() => isExporting = false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.tr('dk_export_error', {'err': e}),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.lightSurfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Color(
                                  0xFF00C7FF,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.table_chart_rounded,
                                color: Color(0xFF00C7FF),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.tr('dk_export_csv_title'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.tr('dk_export_csv_sub'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.darkTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: AppColors.darkTextMuted,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Option 3: File .apkg (Anki Deck Package)
                    _buildAnkiExportOption(
                      title: l10n.tr('dk_export_apkg_title'),
                      subtitle: l10n.tr('dk_export_apkg_sub'),
                      icon: Icons.layers_rounded,
                      accentColor: const Color(0xFF7C4DFF),
                      isDark: isDark,
                      isExporting: isExporting,
                      onTap: () async {
                        setSheetState(() => isExporting = true);
                        try {
                          await DeckFileService.exportDeckAsApkgFile(
                            deckId: deck.id,
                            deckName: deck.name,
                            db: ref.read(databaseProvider),
                          );
                          if (bottomSheetCtx.mounted) {
                            Navigator.pop(bottomSheetCtx);
                          }
                        } catch (e) {
                          setSheetState(() => isExporting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.tr('dk_export_error', {'err': e}),
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    // Option 4: File .colpkg (Anki Collection Package)
                    _buildAnkiExportOption(
                      title: l10n.tr('dk_export_colpkg_title'),
                      subtitle: l10n.tr('dk_export_colpkg_sub'),
                      icon: Icons.collections_bookmark_rounded,
                      accentColor: const Color(0xFFFF9800),
                      isDark: isDark,
                      isExporting: isExporting,
                      onTap: () async {
                        setSheetState(() => isExporting = true);
                        try {
                          await DeckFileService.exportDeckAsApkgFile(
                            deckId: deck.id,
                            deckName: deck.name,
                            db: ref.read(databaseProvider),
                            asColpkg: true,
                          );
                          if (bottomSheetCtx.mounted) {
                            Navigator.pop(bottomSheetCtx);
                          }
                        } catch (e) {
                          setSheetState(() => isExporting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.tr('dk_export_error', {'err': e}),
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),

                    if (isExporting) ...[
                      const SizedBox(height: 16),
                      DeckTransferAnimationWidget(
                        isExport: true,
                        label: l10n.tr('dk_transfer_export_label'),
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
  }

  Widget _buildHeaderCard(BuildContext context) {
    final deckWithCountAsync = ref.watch(
      singleDeckWithCountProvider(widget.deckId),
    );
    final liveDirectCards =
        ref.watch(deckFlashcardsProvider(widget.deckId)).value ?? const [];
    final liveSubDecks =
        ref.watch(subDecksStreamProvider(widget.deckId)).value ?? const [];
    final deckWithCount = deckWithCountAsync.value;
    final currentDeck = deckWithCount?.deck ?? _deck!;

    final now = DateTime.now();
    final activeDirectCards = liveDirectCards
        .where((item) => !item.card.isArchived)
        .toList();
    final liveDirectDue = currentDeck.isArchived
        ? 0
        : activeDirectCards
              .where(
                (item) =>
                    !item.card.isSuspended &&
                    (item.card.nextReviewAt.isBefore(now) ||
                        item.card.nextReviewAt.isAtSameMomentAs(now) ||
                        item.card.repetitionCount == 0),
              )
              .length;
    final liveSubTotal = liveSubDecks.fold<int>(
      0,
      (sum, item) => sum + item.totalCards,
    );
    final liveSubDue = currentDeck.isArchived
        ? 0
        : liveSubDecks.fold<int>(0, (sum, item) => sum + item.dueCards);
    final liveTotalCards = activeDirectCards.length + liveSubTotal;
    final liveDueCards = liveDirectDue + liveSubDue;

    var totalCards = deckWithCount?.totalCards ?? liveTotalCards;
    var due = deckWithCount?.dueCards ?? liveDueCards;
    if (totalCards == 0 && liveTotalCards > 0) {
      totalCards = liveTotalCards;
      due = liveDueCards;
    }

    final coverPath = currentDeck.coverImagePath?.isNotEmpty == true
        ? currentDeck.coverImagePath!
        : DeckWallpapers.defaultFor(currentDeck.id);
    final hasCover = coverPath.isNotEmpty;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                currentDeck.name,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: hasCover ? Colors.white : null,
                  shadows: hasCover
                      ? [
                          Shadow(
                            color: Colors.black87,
                            offset: Offset(0, 1),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
            if (hasCover)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wallpaper_rounded,
                      size: 12,
                      color: Colors.white70,
                    ),
                    SizedBox(width: 4),
                    Text(
                      AppLocalizations.of(context).tr('dk_active_cover'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (currentDeck.description != null &&
            currentDeck.description!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            currentDeck.description!,
            style: TextStyle(
              color: hasCover
                  ? Colors.white.withValues(alpha: 0.9)
                  : AppColors.darkTextSecondary,
              fontSize: 14,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.style_outlined,
                  size: 16,
                  color: hasCover ? Colors.white70 : AppColors.darkTextMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  AppLocalizations.of(context).tr('dk_dd_header_counts', {
                    'total': totalCards,
                    'due': due,
                  }),
                  style: TextStyle(
                    fontSize: 13,
                    color: hasCover
                        ? Colors.white.withValues(alpha: 0.85)
                        : AppColors.darkTextMuted,
                    fontWeight: hasCover ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TactileButton.neutral(
                    height: 44,
                    onPressed: totalCards == 0
                        ? null
                        : () async {
                            await context.push(
                              '/study?deckId=${currentDeck.id}&cram=true',
                            );
                            if (mounted) _refreshDeckCounts();
                          },
                    icon: Icons.fitness_center_rounded,
                    text: AppLocalizations.of(context).tr('dash_free_practice'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactileButton.green(
                    height: 44,
                    onPressed: totalCards == 0
                        ? null
                        : () async {
                            await context.push(
                              due > 0
                                  ? '/study?deckId=${currentDeck.id}'
                                  : '/study?deckId=${currentDeck.id}&cram=true',
                            );
                            if (mounted) _refreshDeckCounts();
                          },
                    icon: due > 0
                        ? Icons.play_arrow_rounded
                        : Icons.check_circle_outline_rounded,
                    text: due > 0
                        ? AppLocalizations.of(
                            context,
                          ).tr('dk_study_count', {'n': due})
                        : (totalCards > 0
                              ? AppLocalizations.of(
                                  context,
                                ).tr('dk_review_done_check')
                              : AppLocalizations.of(
                                  context,
                                ).tr('dk_study_count', {'n': 0})),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    if (hasCover) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black38,
              offset: Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image(
                image: DeckWallpapers.imageProvider(
                  coverPath,
                  isDark: Theme.of(context).brightness == Brightness.dark,
                ),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    Container(color: AppColors.darkSurface),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.90),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.all(16), child: content),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkBorder, width: 1.2),
      ),
      child: content,
    );
  }

  void _editDeck(BuildContext context) {
    DeckEditorDialog.show(
      context: context,
      initialDeck: _deck,
      onSave:
          ({
            required name,
            groupName,
            required description,
            required coverImagePath,
            parentId,
          }) async {
            await ref
                .read(decksRepositoryProvider)
                .updateDeck(
                  _deck!.id,
                  name,
                  groupName: groupName,
                  description: description,
                  coverImagePath: coverImagePath,
                );
            await _loadDeck();
            _refreshDeckCounts();
          },
    );
  }
}

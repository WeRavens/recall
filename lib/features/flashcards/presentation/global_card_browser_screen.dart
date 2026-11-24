import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/delete_with_cloud_dialog.dart';
import 'package:recall/core/widgets/markdown_card_view.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';

class GlobalCardBrowserScreen extends ConsumerStatefulWidget {
  const GlobalCardBrowserScreen({super.key});

  @override
  ConsumerState<GlobalCardBrowserScreen> createState() =>
      _GlobalCardBrowserScreenState();
}

class _GlobalCardBrowserScreenState
    extends ConsumerState<GlobalCardBrowserScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all';
  String? _selectedDeckId;
  bool _isLoading = true;
  int _loadRequestId = 0;
  List<FlashcardWithTags> _cards = [];
  Map<String, DeckEntry> _deckMap = {};
  final Set<String> _selectedCardIds = {};

  static const List<MapEntry<String, String>> _statusOptions = [
    MapEntry('all', 'st_gcb_filter_all'),
    MapEntry('due', 'st_gcb_filter_due'),
    MapEntry('new', 'st_gcb_filter_new'),
    MapEntry('suspended', 'st_gcb_filter_suspended'),
    MapEntry('leech', 'st_gcb_filter_leech'),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final requestId = ++_loadRequestId;
    setState(() => _isLoading = true);
    final db = ref.read(databaseProvider);
    final cardsRepo = ref.read(flashcardsRepositoryProvider);

    final decks = await (db.select(
      db.decks,
    )..where((d) => d.isArchived.equals(false))).get();
    final deckLookup = {for (final d in decks) d.id: d};

    final cards = await cardsRepo.queryGlobalFlashcards(
      queryText: _searchQuery,
      statusFilter: _statusFilter,
      deckId: _selectedDeckId,
    );

    if (!mounted || requestId != _loadRequestId) return;
    setState(() {
      _deckMap = deckLookup;
      _cards = cards;
      _selectedCardIds.removeWhere(
        (id) => !cards.any((item) => item.card.id == id),
      );
      _isLoading = false;
    });
  }

  void _toggleSelectAll() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedCardIds.length == _cards.length && _cards.isNotEmpty) {
        _selectedCardIds.clear();
      } else {
        _selectedCardIds
          ..clear()
          ..addAll(_cards.map((e) => e.card.id));
      }
    });
  }

  Future<void> _showFindAndReplaceDialog() async {
    final findCtrl = TextEditingController();
    final replaceCtrl = TextEditingController();
    bool caseSensitive = false;
    final onlySelected = _selectedCardIds.isNotEmpty;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dlgL10n = AppLocalizations.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setDlgState) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.find_replace_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(dlgL10n.tr('gcb_find_replace'))),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  onlySelected
                      ? dlgL10n.tr('st_gcb_fr_selected_count', {
                          'n': _selectedCardIds.length,
                        })
                      : dlgL10n.tr('st_gcb_fr_shown_count', {
                          'n': _cards.length,
                        }),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: findCtrl,
                  decoration: InputDecoration(
                    labelText: dlgL10n.tr('st_gcb_find_label'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: replaceCtrl,
                  decoration: InputDecoration(
                    labelText: dlgL10n.tr('st_gcb_replace_label'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: caseSensitive,
                  title: Text(
                    dlgL10n.tr('st_gcb_case_sensitive'),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  onChanged: (val) =>
                      setDlgState(() => caseSensitive = val ?? false),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(dlgL10n.cancel),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(dlgL10n.tr('gcb_replace_all')),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed != true || findCtrl.text.isEmpty || !mounted) return;

    final targetIds = onlySelected
        ? _selectedCardIds.toList()
        : _cards.map((e) => e.card.id).toList();

    final count = await ref
        .read(flashcardsRepositoryProvider)
        .bulkFindAndReplace(
          findText: findCtrl.text,
          replaceText: replaceCtrl.text,
          cardIds: targetIds,
          caseSensitive: caseSensitive,
        );

    ref.invalidate(decksStreamProvider);
    await _loadData();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            ).tr('st_gcb_updated_count', {'n': count}),
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  Future<void> _handleBulkMoveDeck() async {
    if (_selectedCardIds.isEmpty || _deckMap.isEmpty) return;
    final decks = _deckMap.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    String selectedTargetId = decks.first.id;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(AppLocalizations.of(ctx).tr('gcb_move_title')),
          content: DropdownButtonFormField<String>(
            initialValue: selectedTargetId,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: decks
                .map(
                  (d) => DropdownMenuItem<String>(
                    value: d.id,
                    child: Text(d.name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) setDlgState(() => selectedTargetId = val);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppLocalizations.of(ctx).cancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppLocalizations.of(ctx).tr('gcb_move_btn')),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final moved = await ref
        .read(flashcardsRepositoryProvider)
        .bulkMoveFlashcards(_selectedCardIds.toList(), selectedTargetId);
    ref.invalidate(decksStreamProvider);
    _selectedCardIds.clear();
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            ).tr('st_gcb_moved_count', {'n': moved}),
          ),
        ),
      );
    }
  }

  Future<void> _handleBulkAddTag() async {
    if (_selectedCardIds.isEmpty) return;
    final tagCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx).tr('gcb_add_tag_title')),
        content: TextField(
          controller: tagCtrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: AppLocalizations.of(ctx).tr('gcb_add_tag_hint'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(ctx).cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(ctx).tr('gcb_add_btn')),
          ),
        ],
      ),
    );

    final tagName = tagCtrl.text.trim();
    if (confirmed != true || tagName.isEmpty || !mounted) return;

    final updated = await ref
        .read(flashcardsRepositoryProvider)
        .bulkAddTag(_selectedCardIds.toList(), tagName);
    _selectedCardIds.clear();
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            ).tr('st_gcb_tag_added_count', {'tag': tagName, 'n': updated}),
          ),
        ),
      );
    }
  }

  Future<void> _handleBulkToggleSuspend() async {
    if (_selectedCardIds.isEmpty) return;
    final selectedCards = _cards
        .where((e) => _selectedCardIds.contains(e.card.id))
        .toList();
    final hasActiveCards = selectedCards.any((e) => !e.card.isSuspended);
    final suspendTarget = hasActiveCards;

    final count = await ref
        .read(flashcardsRepositoryProvider)
        .bulkSetSuspended(_selectedCardIds.toList(), suspendTarget);
    ref.invalidate(decksStreamProvider);
    _selectedCardIds.clear();
    await _loadData();
    if (mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            suspendTarget
                ? l10n.tr('st_gcb_suspended_count', {'n': count})
                : l10n.tr('st_gcb_unsuspended_count', {'n': count}),
          ),
        ),
      );
    }
  }

  Future<void> _handleBulkDelete() async {
    if (_selectedCardIds.isEmpty) return;
    final dlgL10n = AppLocalizations.of(context);
    final res = await showDeleteConfirmationWithCloudOption(
      context: context,
      ref: ref,
      title: dlgL10n.tr('gcb_delete_title'),
      body: dlgL10n.tr('st_gcb_delete_confirm_body', {
        'n': _selectedCardIds.length,
      }),
    );

    if (res == null || !mounted) return;

    final deletedIds = _selectedCardIds.toSet();
    final deleted = await ref
        .read(flashcardsRepositoryProvider)
        .bulkDeleteFlashcards(deletedIds.toList());
    ref.invalidate(decksStreamProvider);
    _selectedCardIds.clear();
    await _loadData();

    final cloudMsg = await propagateCloudDeletion(
      ref: ref,
      deleteFromCloud: res.deleteFromCloud,
      cardIds: deletedIds,
    );
    if (mounted) {
      final baseMsg = AppLocalizations.of(
        context,
      ).tr('st_gcb_deleted_count', {'n': deleted});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cloudMsg != null ? '$baseMsg • $cloudMsg' : baseMsg),
        ),
      );
    }
  }

  Future<void> _editCard(FlashcardWithTags item) async {
    await CardEditorDialog.show(
      context: context,
      deckId: item.card.deckId,
      initialCard: item,
      onSave: ({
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
        ref.invalidate(decksStreamProvider);
      },
    );
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final decks = _deckMap.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedCardIds.isNotEmpty
              ? l10n.tr('st_gcb_selected_title', {'n': _selectedCardIds.length})
              : l10n.tr('st_gcb_title'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.find_replace_rounded),
            tooltip: l10n.tr('gcb_find_replace'),
            onPressed: _cards.isEmpty ? null : _showFindAndReplaceDialog,
          ),
          IconButton(
            icon: Icon(
              _selectedCardIds.length == _cards.length && _cards.isNotEmpty
                  ? Icons.deselect_rounded
                  : Icons.select_all_rounded,
            ),
            tooltip: l10n.tr('gcb_select_all_tooltip'),
            onPressed: _cards.isEmpty ? null : _toggleSelectAll,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar & Deck Filter
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (val) {
                      _searchQuery = val;
                      _loadData();
                    },
                    decoration: InputDecoration(
                      hintText: l10n.tr('gcb_search_hint'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                _searchQuery = '';
                                _loadData();
                              },
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButtonHideUnderline(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: DropdownButton<String?>(
                      value: _selectedDeckId,
                      hint: Text(
                        l10n.tr('st_gcb_deck_hint'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            l10n.tr('st_gcb_all_decks'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        for (final d in decks)
                          DropdownMenuItem<String?>(
                            value: d.id,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 120),
                              child: Text(
                                d.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                      ],
                      onChanged: (val) {
                        _selectedDeckId = val;
                        _loadData();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Status Filter Chips
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _statusOptions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final opt = _statusOptions[i];
                final isSelected = _statusFilter == opt.key;
                return ChoiceChip(
                  label: Text(
                    l10n.tr(opt.value),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    _statusFilter = opt.key;
                    _loadData();
                  },
                );
              },
            ),
          ),

          // Result Count Banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.tr('st_gcb_found_count', {'n': _cards.length}),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _selectedCardIds.isEmpty
                        ? l10n.tr('st_gcb_hint_longpress')
                        : l10n.tr('st_gcb_hint_tap_select'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkTextMuted
                          : AppColors.lightTextMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Cards List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _cards.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.style_outlined,
                            size: 48,
                            color: AppColors.darkTextMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.tr('st_gcb_empty'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: _cards.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, idx) {
                        final item = _cards[idx];
                        final card = item.card;
                        final isSelected = _selectedCardIds.contains(card.id);
                        final deckName =
                            _deckMap[card.deckId]?.name ??
                            l10n.tr('st_gcb_deck_hint');
                        final isLeech =
                            item.tags.any(
                              (t) => t.name.toLowerCase() == 'leech',
                            ) ||
                            card.easeFactor <= 1.5;
                        final isDue =
                            !card.isSuspended &&
                            (card.nextReviewAt.isBefore(now) ||
                                card.repetitionCount == 0);

                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            setState(() {
                              if (isSelected) {
                                _selectedCardIds.remove(card.id);
                              } else {
                                _selectedCardIds.add(card.id);
                              }
                            });
                          },
                          onTap: () {
                            if (_selectedCardIds.isNotEmpty) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                if (isSelected) {
                                  _selectedCardIds.remove(card.id);
                                } else {
                                  _selectedCardIds.add(card.id);
                                }
                              });
                            } else {
                              _editCard(item);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary.withValues(alpha: 0.12)
                                  : (isDark
                                      ? AppColors.darkSurface
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : (isDark
                                        ? AppColors.darkBorder
                                        : AppColors.lightBorder),
                                width: isSelected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (_selectedCardIds.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: Icon(
                                          isSelected
                                              ? Icons.check_circle_rounded
                                              : Icons.radio_button_unchecked,
                                          size: 18,
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.darkTextMuted,
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.accent.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        deckName,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    if (card.isSuspended)
                                      _buildMiniBadge(
                                        l10n.tr('st_gcb_badge_suspended'),
                                        AppColors.darkTextMuted,
                                      ),
                                    if (isLeech) ...[
                                      const SizedBox(width: 4),
                                      _buildMiniBadge(
                                        l10n.tr('st_gcb_badge_leech'),
                                        AppColors.tactileOrange,
                                      ),
                                    ],
                                    if (isDue) ...[
                                      const SizedBox(width: 4),
                                      _buildMiniBadge(
                                        l10n.tr('st_gcb_badge_due'),
                                        AppColors.tactileGreen,
                                      ),
                                    ],
                                    const Spacer(),
                                    Text(
                                      l10n.tr('st_gcb_card_meta', {
                                        'days': card.intervalDays,
                                        'ease': card.easeFactor.toStringAsFixed(
                                          1,
                                        ),
                                      }),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: isDark
                                            ? AppColors.darkTextMuted
                                            : AppColors.lightTextMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  MarkdownCardView.plainTextPreview(
                                    card.front,
                                    l10n: l10n,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  MarkdownCardView.plainTextPreview(
                                    card.back,
                                    l10n: l10n,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                                if (item.tags.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: item.tags
                                        .map(
                                          (t) => Text(
                                            '#${t.name}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: t.name.toLowerCase() ==
                                                      'leech'
                                                  ? AppColors.tactileOrange
                                                  : AppColors.primary,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),

          // Bulk Action Bottom Bar
          if (_selectedCardIds.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      TactileButton.blue(
                        height: 38,
                        isCompact: true,
                        icon: Icons.drive_file_move_outlined,
                        text: l10n.tr('st_gcb_btn_move'),
                        onPressed: _handleBulkMoveDeck,
                      ),
                      const SizedBox(width: 8),
                      TactileButton.green(
                        height: 38,
                        isCompact: true,
                        icon: Icons.label_outline_rounded,
                        text: l10n.tr('st_gcb_btn_tag'),
                        onPressed: _handleBulkAddTag,
                      ),
                      const SizedBox(width: 8),
                      TactileButton.orange(
                        height: 38,
                        isCompact: true,
                        icon: Icons.pause_circle_outline_rounded,
                        text: l10n.tr('st_gcb_btn_suspend_toggle'),
                        onPressed: _handleBulkToggleSuspend,
                      ),
                      const SizedBox(width: 8),
                      TactileButton.red(
                        height: 38,
                        isCompact: true,
                        icon: Icons.delete_outline_rounded,
                        text: l10n.tr('common_delete'),
                        onPressed: _handleBulkDelete,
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

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}

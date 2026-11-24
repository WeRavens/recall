import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/deck_file_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/bounce_card.dart';
import 'package:recall/core/widgets/deck_transfer_animation_widget.dart';
import 'package:recall/core/widgets/delete_with_cloud_dialog.dart';
import 'package:recall/core/widgets/markdown_card_view.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';
import 'package:recall/features/decks/presentation/deck_editor_dialog.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/onboarding/presentation/interactive_tutorial_controller.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  int _searchRequestId = 0;
  List<FlashcardWithTags> _searchResults = [];
  List<DeckWithCount> _matchingDecks = [];
  Map<String, DeckEntry> _allDecksById = {};
  bool _isSearching = false;
  bool _isGridView = true;
  bool _isFabExpanded = true;
  String _selectedGroup = 'Semua';
  final Set<String> _customEmptyGroups = {};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final isScrollingDown = _scrollController.position.pixels > 30;
    if (isScrollingDown && _isFabExpanded) {
      setState(() => _isFabExpanded = false);
    } else if (!isScrollingDown && !_isFabExpanded) {
      setState(() => _isFabExpanded = true);
    }
  }

  void _onSearchChanged(String val) async {
    final trimmed = val.trim();
    final requestId = ++_searchRequestId;
    setState(() {
      _searchQuery = trimmed;
    });

    if (trimmed.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
        _matchingDecks = [];
      });
      return;
    }

    setState(() => _isSearching = true);
    final results = await ref
        .read(flashcardsRepositoryProvider)
        .searchFlashcards(trimmed);
    if (!mounted || requestId != _searchRequestId) return;

    final allDecks = await ref
        .read(decksRepositoryProvider)
        .watchDecksWithCounts(onlyRootDecks: false)
        .first;
    if (!mounted || requestId != _searchRequestId) return;

    final queryLower = trimmed.toLowerCase();
    final deckLookup = {for (final d in allDecks) d.deck.id: d.deck};
    final matchingDecks = allDecks
        .where((d) => d.deck.name.toLowerCase().contains(queryLower))
        .toList();

    setState(() {
      _allDecksById = deckLookup;
      _searchResults = results;
      _matchingDecks = matchingDecks;
      _isSearching = false;
    });
  }

  ({String rootDeckId, String? subDeckId, String deckLabel}) _resolveDeckTarget(
    String deckId,
  ) {
    final direct = _allDecksById[deckId];
    if (direct == null) {
      return (rootDeckId: deckId, subDeckId: null, deckLabel: '');
    }
    var cursor = direct;
    var safety = 0;
    while (cursor.parentId != null &&
        _allDecksById.containsKey(cursor.parentId) &&
        safety < 6) {
      cursor = _allDecksById[cursor.parentId!]!;
      safety++;
    }
    if (cursor.id == direct.id) {
      return (
        rootDeckId: cursor.id,
        subDeckId: null,
        deckLabel: cursor.name,
      );
    }
    return (
      rootDeckId: cursor.id,
      subDeckId: direct.id,
      deckLabel: '${cursor.name} • ${direct.name}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final decksAsync = ref.watch(decksStreamProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasDisplayedDecks = decksAsync.maybeWhen(
      data: (decks) {
        if (_selectedGroup == 'Semua') return decks.isNotEmpty;
        return decks.any(
          (d) =>
              (d.deck.groupName.trim().isEmpty
                  ? 'Umum'
                  : d.deck.groupName.trim()) ==
              _selectedGroup,
        );
      },
      orElse: () => false,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          AppLocalizations.of(context).navDecks,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isGridView
                  ? Icons.view_agenda_outlined
                  : Icons.grid_view_rounded,
              color: AppColors.primary,
            ),
            tooltip: _isGridView
                ? AppLocalizations.of(context).tr('lib_view_list')
                : AppLocalizations.of(context).tr('lib_view_grid'),
            onPressed: () {
              HapticFeedback.lightImpact();
              setState(() {
                _isGridView = !_isGridView;
              });
            },
          ),
          IconButton(
            key: ref.watch(tutorialTargetKeysProvider).decksAiButtonKey,
            icon: Icon(Icons.auto_awesome, color: AppColors.accent),
            tooltip: AppLocalizations.of(context).tr('sg_title'),
            onPressed: () => context.push('/generate'),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: AppLocalizations.of(context).tr('lib_more_menu'),
            onSelected: (val) {
              if (val == 'card_browser') {
                context.push('/cards-browser');
              } else if (val == 'import_csv') {
                _showImportCsvDialog(context);
              } else if (val == 'import_deck') {
                _showImportDeckDialog(context);
              }
            },
            itemBuilder: (ctx) {
              final l10n = AppLocalizations.of(ctx);
              return [
                PopupMenuItem(
                  value: 'card_browser',
                  child: Row(
                    children: [
                      Icon(
                        Icons.manage_search_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(l10n.tr('lib_card_browser')),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'import_csv',
                  child: Row(
                    children: [
                      const Icon(Icons.table_chart_outlined, size: 18),
                      const SizedBox(width: 10),
                      Text(l10n.tr('lib_import_csv')),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'import_deck',
                  child: Row(
                    children: [
                      const Icon(Icons.file_download_outlined, size: 18),
                      const SizedBox(width: 10),
                      Text(l10n.tr('lib_import_recall')),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      floatingActionButton: !hasDisplayedDecks
          ? null
          : AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: FloatingActionButton.extended(
                backgroundColor: AppColors.primary,
                foregroundColor: const Color(0xFF041E15),
                isExtended: _isFabExpanded,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                onPressed: () => _showCreateDeckDialog(context),
                icon: const Icon(Icons.add_rounded, size: 26),
                label: Text(
                  AppLocalizations.forCode(
                    ref.watch(appLocaleProvider).languageCode,
                  ).newDeck,
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.2),
                ),
              ),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context).searchDecksHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          // Horizontal Group Chips Filter Bar
          if (_searchQuery.isEmpty) _buildGroupFilterChips(decksAsync, isDark),
          Expanded(
            child: _searchQuery.isNotEmpty
                ? _buildSearchResults()
                : _buildDeckList(decksAsync, isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupFilterChips(
    AsyncValue<List<DeckWithCount>> decksAsync,
    bool isDark,
  ) {
    return decksAsync.maybeWhen(
      data: (decks) {
        if (decks.isEmpty) return const SizedBox.shrink();

        // Kumpulkan semua nama grup dan hitung jumlah deck serta due cards-nya
        final groupCounts = <String, int>{};
        final groupDueCounts = <String, int>{};

        for (final item in decks) {
          final g = item.deck.groupName.trim().isEmpty
              ? 'Umum'
              : item.deck.groupName.trim();
          groupCounts[g] = (groupCounts[g] ?? 0) + 1;
          groupDueCounts[g] = (groupDueCounts[g] ?? 0) + item.dueCards;
        }

        // Masukkan grup kosong yang baru dibuat pengguna
        for (final g in _customEmptyGroups) {
          groupCounts.putIfAbsent(g, () => 0);
          groupDueCounts.putIfAbsent(g, () => 0);
        }

        final sortedGroups = groupCounts.keys.toList()..sort();
        // Prioritaskan 'Umum' jika ada
        if (sortedGroups.remove('Umum')) {
          sortedGroups.insert(0, 'Umum');
        }

        final totalAllDue = decks.fold<int>(0, (sum, d) => sum + d.dueCards);

        return Container(
          height: 38,
          margin: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 16, right: 8),
                  children: [
                    // Chip "Semua"
                    _buildFilterChip(
                      label: AppLocalizations.of(context).tr('lib_all'),
                      dueCount: totalAllDue,
                      isSelected: _selectedGroup == 'Semua',
                      icon: Icons.apps_rounded,
                      isDark: isDark,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedGroup = 'Semua');
                      },
                    ),
                    const SizedBox(width: 8),

                    // Chip per Grup
                    ...sortedGroups.map((g) {
                      final dueCount = groupDueCounts[g] ?? 0;
                      final isSelected = _selectedGroup == g;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildFilterChip(
                          label: g == 'Umum'
                              ? AppLocalizations.of(context).tr('lib_general')
                              : g,
                          dueCount: dueCount,
                          isSelected: isSelected,
                          icon: Icons.folder_rounded,
                          isDark: isDark,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedGroup = g);
                          },
                          onLongPress: g == 'Umum'
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  _showRenameGroupDialog(context, g);
                                },
                          onStudyGroup: dueCount > 0
                              ? () {
                                  HapticFeedback.lightImpact();
                                  context.push('/study?group=$g');
                                }
                              : null,
                        ),
                      );
                    }),

                    // Tombol "+ Grup Baru" untuk membuat folder/grup baru
                    GestureDetector(
                      onTap: () => _showCreateGroupOnlyDialog(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Color(0xFF142128)
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              AppLocalizations.of(context).tr('lib_new_group'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Tombol shortcut Grid / Modal Sheet untuk membuka semua grup seketika
              Padding(
                padding: const EdgeInsets.only(right: 16, left: 2),
                child: GestureDetector(
                  onTap: () => _showAllGroupsBottomSheet(
                    context,
                    sortedGroups,
                    groupCounts,
                    groupDueCounts,
                    decks.length,
                    totalAllDue,
                    isDark,
                  ),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F1A1F) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.2 : 0.04,
                          ),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.dashboard_customize_outlined,
                          size: 16,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: isDark
                              ? AppColors.darkTextMuted
                              : AppColors.lightTextMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int dueCount,
    required bool isSelected,
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    VoidCallback? onStudyGroup,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : (isDark ? const Color(0xFF0F1A1F) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? const Color(0xFF041E15)
                  : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                color: isSelected
                    ? const Color(0xFF041E15)
                    : (isDark ? Colors.white : Colors.black87),
              ),
            ),
            if (dueCount > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF4B72),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$dueCount',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Tombol kilat untuk langsung "Review Semua di Grup Ini"
            if (isSelected && onStudyGroup != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onStudyGroup,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Color(0xFF041E15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 13,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAllGroupsBottomSheet(
    BuildContext context,
    List<String> sortedGroups,
    Map<String, int> groupCounts,
    Map<String, int> groupDueCounts,
    int totalAllDecks,
    int totalAllDue,
    bool isDark,
  ) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: isDark ? Color(0xFF0D171C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header Modal
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.folder_copy_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppLocalizations.of(ctx).tr(
                            'dk_select_group_title',
                            {'n': sortedGroups.length},
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        _showCreateGroupOnlyDialog(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 3),
                            Text(
                              AppLocalizations.of(context).tr('lib_new_group'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Grid / List item grup
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  shrinkWrap: true,
                  children: [
                    // Item "Semua"
                    _buildModalGroupTile(
                      label: AppLocalizations.of(context).tr('lib_all'),
                      count: totalAllDecks,
                      dueCount: totalAllDue,
                      isSelected: _selectedGroup == 'Semua',
                      icon: Icons.apps_rounded,
                      isDark: isDark,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedGroup = 'Semua');
                        Navigator.pop(ctx);
                      },
                    ),
                    const SizedBox(height: 8),

                    // List per Grup
                    ...sortedGroups.map((g) {
                      final count = groupCounts[g] ?? 0;
                      final dueCount = groupDueCounts[g] ?? 0;
                      final isSelected = _selectedGroup == g;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildModalGroupTile(
                          label: g == 'Umum'
                              ? AppLocalizations.of(ctx).tr('lib_general')
                              : g,
                          count: count,
                          dueCount: dueCount,
                          isSelected: isSelected,
                          icon: Icons.folder_rounded,
                          isDark: isDark,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedGroup = g);
                            Navigator.pop(ctx);
                          },
                          onRename: g == 'Umum'
                              ? null
                              : () {
                                  Navigator.pop(ctx);
                                  _showRenameGroupDialog(context, g);
                                },
                          onStudyGroup: dueCount > 0
                              ? () {
                                  Navigator.pop(ctx);
                                  HapticFeedback.lightImpact();
                                  context.push('/study?group=$g');
                                }
                              : null,
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModalGroupTile({
    required String label,
    required int count,
    required int dueCount,
    required bool isSelected,
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
    VoidCallback? onRename,
    VoidCallback? onStudyGroup,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.15)
              : (isDark ? Color(0xFF142128) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? AppColors.primary
                  : (isDark ? Colors.white70 : Colors.black87),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? AppColors.primary
                      : (isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.lightTextPrimary),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1A2A33)
                    : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                count == 1
                    ? AppLocalizations.of(
                        context,
                      ).tr('dk_deck_count_one', {'n': count})
                    : AppLocalizations.of(
                        context,
                      ).tr('dk_deck_count', {'n': count}),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ),
            if (dueCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF4B72),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppLocalizations.of(
                    context,
                  ).tr('dk_due_short', {'n': dueCount}),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
            if (onRename != null) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: AppLocalizations.of(
                  context,
                ).tr('dk_rename_group_tooltip'),
                child: InkWell(
                  onTap: onRename,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1A2A33)
                          : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
              ),
            ],
            if (onStudyGroup != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onStudyGroup,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        size: 14,
                        color: Color(0xFF041E15),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        AppLocalizations.of(context).tr('dk_review_btn'),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF041E15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty && _matchingDecks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 48, color: AppColors.darkTextMuted),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(
                context,
              ).tr('dk_search_empty', {'query': _searchQuery}),
              style: TextStyle(color: AppColors.darkTextSecondary),
            ),
          ],
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_matchingDecks.isNotEmpty) ...[
          Text(
            AppLocalizations.of(
              context,
            ).tr('dk_search_decks_found', {'n': _matchingDecks.length}),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.accent,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          ..._matchingDecks.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  width: 1.2,
                ),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.style_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
                ),
                title: Text(
                  item.deck.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${AppLocalizations.of(context).tr('common_cards_count', {'n': item.totalCards})} • ${AppLocalizations.of(context).tr('lib_due_count', {'n': item.dueCards})}',
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () {
                  final target = _resolveDeckTarget(item.deck.id);
                  final uri = Uri(
                    path: '/deck/${target.rootDeckId}',
                    queryParameters: target.subDeckId != null
                        ? {'highlightSubDeckId': target.subDeckId!}
                        : null,
                  );
                  context.push(uri.toString());
                },
              ),
            );
          }),
          const SizedBox(height: 16),
        ],

        if (_searchResults.isNotEmpty) ...[
          Text(
            AppLocalizations.of(
              context,
            ).tr('dk_search_cards_found', {'n': _searchResults.length}),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          ..._searchResults.map((item) {
            final target = _resolveDeckTarget(item.card.deckId);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  width: 1.2,
                ),
              ),
              child: ListTile(
                onTap: () {
                  final queryParams = <String, String>{
                    'highlightCardId': item.card.id,
                  };
                  if (target.subDeckId != null) {
                    queryParams['highlightSubDeckId'] = target.subDeckId!;
                  }
                  final uri = Uri(
                    path: '/deck/${target.rootDeckId}',
                    queryParameters: queryParams,
                  );
                  context.push(uri.toString());
                },
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (target.deckLabel.isNotEmpty) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          target.deckLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                    Text(
                      MarkdownCardView.plainTextPreview(
                        item.card.front,
                        l10n: AppLocalizations.of(context),
                      ),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 4),
                    Text(
                      MarkdownCardView.plainTextPreview(
                        item.card.back,
                        l10n: AppLocalizations.of(context),
                      ),
                      style: TextStyle(color: AppColors.darkTextSecondary),
                    ),
                    if (item.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        children: item.tags.map((t) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '#${t.name}',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildDeckList(
    AsyncValue<List<DeckWithCount>> decksAsync,
    bool isDark,
  ) {
    return decksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Text(
          AppLocalizations.of(
            context,
          ).tr('common_error_with_msg', {'err': err}),
        ),
      ),
      data: (decks) {
        final displayedDecks = _selectedGroup == 'Semua'
            ? decks
            : decks
                  .where(
                    (d) =>
                        (d.deck.groupName.trim().isEmpty
                            ? 'Umum'
                            : d.deck.groupName.trim()) ==
                        _selectedGroup,
                  )
                  .toList();

        if (displayedDecks.isEmpty) {
          final l10n = AppLocalizations.of(context);
          final groupDisplay = _selectedGroup == 'Umum'
              ? l10n.tr('lib_general')
              : _selectedGroup;
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.folder_open,
                  size: 48,
                  color: AppColors.darkTextMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  _selectedGroup == 'Semua'
                      ? l10n.tr('dk_empty_all')
                      : l10n.tr('dk_empty_in_group', {'group': groupDisplay}),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 12),
                TactileButton.blue(
                  height: 44,
                  onPressed: () => _showCreateDeckDialog(
                    context,
                    initialGroup: _selectedGroup == 'Semua'
                        ? 'Umum'
                        : _selectedGroup,
                  ),
                  icon: Icons.add,
                  text: l10n.tr('dlg_create_deck'),
                ),
              ],
            ),
          );
        }

        if (_isGridView) {
          return LayoutBuilder(
            builder: (context, constraints) {
              return GridView.builder(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  ResponsiveLayout.isCompactPhone(context) ? 6 : 8,
                  8,
                  ResponsiveLayout.isCompactPhone(context) ? 6 : 8,
                  88,
                ),
                gridDelegate: ResponsiveLayout.deckGridDelegate(
                  constraints.maxWidth,
                ),
                itemCount: displayedDecks.length,
                itemBuilder: (context, idx) {
                  return _buildGridDeckCard(
                    context,
                    displayedDecks[idx],
                    isDark,
                  );
                },
              );
            },
          );
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
          itemCount: displayedDecks.length,
          itemBuilder: (context, idx) {
            return _buildListDeckCard(context, displayedDecks[idx], isDark);
          },
        );
      },
    );
  }

  String _formatRelativeDate(
    DateTime date,
    AppLocalizations l10n, {
    bool isPast = true,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = target.difference(today).inDays;

    if (diffDays == 0) {
      return l10n.tr('dk_date_today');
    } else if (diffDays == -1) {
      return l10n.tr('dk_date_yesterday');
    } else if (diffDays == 1) {
      return l10n.tr('dk_date_tomorrow');
    } else if (diffDays < -1 && diffDays >= -7) {
      return l10n.tr('dk_date_days_ago', {'n': -diffDays});
    } else if (diffDays > 1 && diffDays <= 7) {
      return l10n.tr('dk_date_days_ahead', {'n': diffDays});
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Widget _buildDeckScheduleInfo(DeckWithCount item, bool isDark) {
    if (item.totalCards == 0) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final hasReviewed = item.lastReviewedAt != null;
    final lastText = hasReviewed
        ? _formatRelativeDate(item.lastReviewedAt!, l10n, isPast: true)
        : l10n.tr('dk_date_never');

    String nextText;
    Color nextColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    if (item.dueCards > 0) {
      nextText = l10n.tr('lib_due_count', {
        'n': item.dueCards,
      });
      nextColor = const Color(0xFFFF5277);
    } else if (item.nextReviewAt != null) {
      nextText = _formatRelativeDate(item.nextReviewAt!, l10n, isPast: false);
      if (nextText == l10n.tr('dk_date_today')) {
        nextColor = const Color(0xFFFF9500);
      } else {
        nextColor = AppColors.primary;
      }
    } else {
      nextText = '-';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 11,
              color: isDark
                  ? AppColors.darkTextMuted
                  : AppColors.lightTextMuted,
            ),
            const SizedBox(width: 4),
            Text(
              '${l10n.tr('dk_last_reviewed_prefix')} ',
              style: TextStyle(
                fontSize: 10,
                color: isDark
                    ? AppColors.darkTextMuted
                    : AppColors.lightTextMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            Expanded(
              child: Text(
                lastText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 10.5, color: nextColor),
            const SizedBox(width: 4),
            Text(
              '${l10n.tr('dk_schedule_prefix')} ',
              style: TextStyle(
                fontSize: 10,
                color: isDark
                    ? AppColors.darkTextMuted
                    : AppColors.lightTextMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            Expanded(
              child: Text(
                nextText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: nextColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGridDeckCard(
    BuildContext context,
    DeckWithCount item,
    bool isDark,
  ) {
    final coverPath = item.deck.coverImagePath?.isNotEmpty == true
        ? item.deck.coverImagePath!
        : DeckWallpapers.defaultFor(item.deck.id);
    // Hitung persentase penguasaan kartu (Mastery Progress)
    final progress = item.totalCards > 0
        ? ((item.totalCards - item.dueCards) / item.totalCards).clamp(0.0, 1.0)
        : 0.0;
    final progressPercent = (progress * 100).toInt();

    // Warna aksen berdasarkan id deck agar dinamis
    final accentColor = _getDeckAccentColor(item.deck.name);

    return BounceCard(
      onTap: () => context.push('/deck/${item.deck.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.05),
              offset: Offset(0, 4),
              blurRadius: 14,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, cardConstraints) {
            final compactCard =
                cardConstraints.maxHeight < 236 ||
                cardConstraints.maxWidth < 160;
            final coverHeight = compactCard ? 88.0 : 108.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Cover Banner
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: coverHeight,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image(
                            image: DeckWallpapers.imageProvider(
                              coverPath,
                              isDark: isDark,
                            ),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _buildCoverPlaceholder(accentColor),
                          ),

                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.03),
                                  Colors.black.withValues(alpha: 0.32),
                                ],
                              ),
                            ),
                          ),

                          Positioned(
                            top: 8,
                            left: 8,
                            child: _buildSrsStatusBadge(item),
                          ),

                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: _buildDeckPopupMenu(item, isDark, true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom Meta Info & Mastery Progress
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compactCard ? 10 : 12,
                      vertical: compactCard ? 6 : 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.deck.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compactCard ? 14 : 15,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppLocalizations.of(context).tr('common_cards_count', {
                            'n': item.totalCards,
                          }),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: compactCard ? 4 : 6),
                        _buildDeckScheduleInfo(item, isDark),
                        const Spacer(),
                        // Mini Progress Bar Tingkat Penguasaan
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 1,
                              margin: EdgeInsets.only(
                                bottom: compactCard ? 4 : 6,
                              ),
                              color: isDark
                                  ? AppColors.darkBorder
                                  : const Color(0xFFEAF0F3),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppLocalizations.of(
                                      context,
                                    ).tr('lib_mastery'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: isDark
                                          ? AppColors.darkTextMuted
                                          : AppColors.lightTextMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$progressPercent%',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: progress == 1.0
                                        ? AppColors.primary
                                        : (isDark
                                              ? AppColors.darkTextPrimary
                                              : AppColors.lightTextPrimary),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor: isDark
                                    ? const Color(0xFF16252C)
                                    : const Color(0xFFE2E8F0),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  progress == 1.0
                                      ? AppColors.primary
                                      : accentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildListDeckCard(
    BuildContext context,
    DeckWithCount item,
    bool isDark,
  ) {
    final coverPath = item.deck.coverImagePath?.isNotEmpty == true
        ? item.deck.coverImagePath!
        : DeckWallpapers.defaultFor(item.deck.id);

    final progress = item.totalCards > 0
        ? ((item.totalCards - item.dueCards) / item.totalCards).clamp(0.0, 1.0)
        : 0.0;
    final progressPercent = (progress * 100).toInt();
    final accentColor = _getDeckAccentColor(item.deck.name);

    return BounceCard(
      onTap: () => context.push('/deck/${item.deck.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.04),
              offset: Offset(0, 3),
              blurRadius: 12,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Cover Thumbnail dengan gradien sesuai deck
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.lightSurfaceElevated,
                ),
                clipBehavior: Clip.antiAlias,
                child: Image(
                  image: DeckWallpapers.imageProvider(
                    coverPath,
                    isDark: isDark,
                  ),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _buildCoverPlaceholder(accentColor),
                ),
              ),
              const SizedBox(width: 14),

              // Title, Badges, and Progress
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.deck.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.lightTextPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildSrsStatusBadge(item),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppLocalizations.of(context).tr('common_cards_count', {'n': item.totalCards})} • $progressPercent% ${AppLocalizations.of(context).tr('lib_mastery')}',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: isDark
                            ? const Color(0xFF16252C)
                            : const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          progress == 1.0 ? AppColors.primary : accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              _buildDeckPopupMenu(item, isDark, false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSrsStatusBadge(DeckWithCount item) {
    final l10n = AppLocalizations.of(context);
    if (item.deck.isArchived) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 0.8,
          ),
        ),
        child: Text(
          l10n.tr('dk_badge_inactive'),
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            color: Colors.white70,
          ),
        ),
      );
    }

    // Jika belum ada kartu sama sekali, jangan tampilkan "Selesai"
    if (item.totalCards == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 10,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 3),
            Text(
              l10n.tr('dk_badge_empty'),
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      );
    }

    if (item.dueCards > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFF4B72),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF4B72).withValues(alpha: 0.4),
              blurRadius: 6,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.alarm_rounded, size: 10, color: Colors.white),
            const SizedBox(width: 3),
            Text(
              l10n.tr('lib_due_count', {'n': item.dueCards}),
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    // Hanya tampilkan 'Selesai' jika totalCards > 0 dan dueCards == 0
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(
          alpha: 0.70,
        ), // Dark scrim glassmorphic pill
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.5),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 10, color: AppColors.primary),
          const SizedBox(width: 3),
          Text(
            l10n.tr('dk_badge_done'),
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Color _getDeckAccentColor(String name) {
    final colors = [
      AppColors.primary,
      AppColors.accent,
      const Color(0xFFB55FE6), // Purple
      const Color(0xFFFF9500), // Flame Orange
      const Color(0xFFFFD600), // Yellow
      const Color(0xFF00E5FF), // Cyan
    ];
    final hash = name.codeUnits.fold<int>(0, (sum, char) => sum + char);
    return colors[hash % colors.length];
  }

  Widget _buildCoverPlaceholder(Color accentColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accentColor.withValues(alpha: 0.3), const Color(0xFF0D161B)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.style_rounded,
          color: accentColor.withValues(alpha: 0.8),
          size: 28,
        ),
      ),
    );
  }

  Widget _buildDeckPopupMenu(DeckWithCount item, bool isDark, bool isGrid) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      icon: Icon(
        Icons.more_vert,
        size: isGrid ? 18 : 20,
        color: isGrid
            ? Colors.white
            : (isDark ? Colors.white70 : Colors.black87),
      ),
      onSelected: (val) async {
        if (val == 'edit') {
          _showEditDeckDialog(context, item.deck);
        } else if (val == 'delete') {
          _showDeleteDeckDialog(context, item.deck);
        } else if (val == 'study') {
          context.push('/study?deckId=${item.deck.id}');
        } else if (val == 'export') {
          _showExportSingleDeckDialog(context, item.deck);
        } else if (val == 'change_group') {
          _showChangeGroupDialog(context, item.deck);
        } else if (val == 'toggle_active') {
          await ref
              .read(decksRepositoryProvider)
              .setDeckActive(item.deck.id, item.deck.isArchived);
          ref.invalidate(decksStreamProvider);
          ref.invalidate(statisticsProvider);
        }
      },
      itemBuilder: (ctx) {
        final menuL10n = AppLocalizations.of(ctx);
        return [
          PopupMenuItem(
            value: 'study',
            child: Row(
              children: [
                const Icon(Icons.play_arrow, size: 18),
                const SizedBox(width: 8),
                Text(menuL10n.tr('dk_menu_study_deck')),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'toggle_active',
            child: Row(
              children: [
                Icon(
                  item.deck.isArchived
                      ? Icons.play_circle_outline
                      : Icons.pause_circle_outline,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  item.deck.isArchived
                      ? menuL10n.tr('dk_menu_activate_deck')
                      : menuL10n.tr('dk_menu_deactivate_deck'),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'export',
            child: Row(
              children: [
                const Icon(Icons.share, size: 18),
                const SizedBox(width: 8),
                Text(menuL10n.tr('dk_menu_export')),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'change_group',
            child: Row(
              children: [
                const Icon(Icons.drive_file_move_outlined, size: 18),
                const SizedBox(width: 8),
                Text(menuL10n.tr('dk_menu_move_group')),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                const Icon(Icons.edit, size: 18),
                const SizedBox(width: 8),
                Text(menuL10n.tr('dd_edit_tooltip')),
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
                  menuL10n.tr('dk_menu_delete_deck'),
                  style: TextStyle(color: AppColors.error),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }

  Future<List<String>> _getAvailableGroups() async {
    final decks = ref.read(decksStreamProvider).value;
    final groups = <String>{'Umum'};
    if (decks != null) {
      for (final d in decks) {
        final g = d.deck.groupName.trim();
        if (g.isNotEmpty) groups.add(g);
      }
    }
    groups.addAll(_customEmptyGroups);
    return groups.toList()..sort();
  }

  void _showCreateGroupOnlyDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final groupCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.create_new_folder_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.tr('dk_create_group_title'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('dk_create_group_desc'),
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: groupCtrl,
                autofocus: true,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  hintText: l10n.tr('dk_create_group_hint'),
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkTextMuted
                        : AppColors.lightTextMuted,
                    fontSize: 13,
                  ),
                  prefixIcon: Icon(
                    Icons.folder_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF0F1A1F)
                      : const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                onSubmitted: (val) {
                  final name = val.trim();
                  if (name.isNotEmpty) {
                    setState(() {
                      _customEmptyGroups.add(name);
                      _selectedGroup = name;
                    });
                    Navigator.of(ctx).pop();
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
              TactileButton.green(
                height: 38,
                isCompact: true,
                onPressed: () {
                  final name = groupCtrl.text.trim();
                  if (name.isNotEmpty) {
                    setState(() {
                      _customEmptyGroups.add(name);
                      _selectedGroup = name;
                    });
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          l10n.tr('dk_group_created_snack', {'name': name}),
                        ),
                        backgroundColor: AppColors.primary,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                text: l10n.tr('dk_create_group_btn'),
              ),
            ],
          );
        },
      );
    }

  Future<void> _showRenameGroupDialog(
    BuildContext context,
    String oldGroupName,
  ) async {
    final l10n = AppLocalizations.of(context);
    final groupCtrl = TextEditingController(text: oldGroupName);

    Future<void> submitRename(BuildContext dialogCtx) async {
      final newName = groupCtrl.text.trim();
      if (newName.isEmpty || newName == oldGroupName) {
        Navigator.of(dialogCtx).pop();
        return;
      }
      final isCustomEmpty = _customEmptyGroups.remove(oldGroupName);
      if (isCustomEmpty) {
        _customEmptyGroups.add(newName);
      }
      await ref.read(decksRepositoryProvider).renameGroup(oldGroupName, newName);
      if (!mounted) return;
      setState(() {
        if (_selectedGroup == oldGroupName) {
          _selectedGroup = newName;
        }
      });
      ref.invalidate(decksStreamProvider);
      if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.tr('dk_group_renamed_snack', {'name': newName}),
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }

    await showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.drive_file_rename_outline_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.tr('dk_rename_group_title'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: TextField(
            controller: groupCtrl,
            autofocus: true,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            decoration: InputDecoration(
              hintText: l10n.tr('dk_create_group_hint'),
              prefixIcon: Icon(
                Icons.folder_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              filled: true,
              fillColor: isDark
                  ? const Color(0xFF0F1A1F)
                  : const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
            onSubmitted: (_) => submitRename(ctx),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            TactileButton.green(
              height: 38,
              isCompact: true,
              onPressed: () => submitRename(ctx),
              text: l10n.tr('dk_rename_group_btn'),
            ),
          ],
        );
      },
    );
  }

  void _showCreateDeckDialog(
    BuildContext context, {
    String? initialGroup,
  }) async {
    final availableGroups = await _getAvailableGroups();
    if (!context.mounted) return;
    DeckEntry? createdDeck;
    await DeckEditorDialog.show(
      context: context,
      initialGroup:
          initialGroup ?? (_selectedGroup == 'Semua' ? 'Umum' : _selectedGroup),
      availableGroups: availableGroups,
      onSave:
          ({
            required name,
            required description,
            required coverImagePath,
            String? groupName,
            parentId,
          }) async {
            createdDeck = await ref
                .read(decksRepositoryProvider)
                .createDeck(
                  name,
                  parentId: parentId,
                  groupName: groupName ?? 'Umum',
                  description: description,
                  coverImagePath: coverImagePath,
                );
            ref.invalidate(decksStreamProvider);
          },
    );
    if (createdDeck != null && context.mounted) {
      await DeckEditorDialog.showOpenCreatedDeckPrompt(context, createdDeck!);
    }
  }

  void _showEditDeckDialog(BuildContext context, DeckEntry deck) async {
    final availableGroups = await _getAvailableGroups();
    if (!context.mounted) return;
    DeckEditorDialog.show(
      context: context,
      initialDeck: deck,
      initialGroup: deck.groupName,
      availableGroups: availableGroups,
      onSave:
          ({
            required name,
            required description,
            required coverImagePath,
            String? groupName,
            parentId,
          }) async {
            await ref
                .read(decksRepositoryProvider)
                .updateDeck(
                  deck.id,
                  name,
                  groupName: groupName,
                  description: description,
                  coverImagePath: coverImagePath,
                );
            ref.invalidate(decksStreamProvider);
          },
    );
  }

  void _showChangeGroupDialog(BuildContext context, DeckEntry deck) async {
    final l10n = AppLocalizations.of(context);
    final availableGroups = await _getAvailableGroups();
    final groupCtrl = TextEditingController(text: deck.groupName);
    String selected = availableGroups.contains(deck.groupName)
        ? deck.groupName
        : 'Umum';
    bool isCustom = false;

    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.drive_file_move_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.tr('dk_menu_move_group'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('dk_move_group_desc', {'name': deck.name}),
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                if (!isCustom) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F1A1F)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selected,
                        dropdownColor: isDark
                            ? AppColors.darkSurface
                            : Colors.white,
                        items: availableGroups.map((g) {
                          return DropdownMenuItem(
                            value: g,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.folder_outlined,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  g == 'Umum' ? l10n.tr('lib_general') : g,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selected = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        setDialogState(() {
                          isCustom = true;
                          groupCtrl.clear();
                        });
                      },
                      icon: Icon(Icons.add, size: 16, color: AppColors.primary),
                      label: Text(
                        l10n.tr('dk_create_group_title'),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: groupCtrl,
                    autofocus: true,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.tr('dk_move_group_new_hint'),
                      hintStyle: TextStyle(
                        color: isDark
                            ? AppColors.darkTextMuted
                            : AppColors.lightTextMuted,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.create_new_folder_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF0F1A1F)
                          : const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setDialogState(() => isCustom = false);
                      },
                      child: Text(
                        l10n.tr('dk_pick_existing_group'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.cancel),
              ),
              TactileButton.blue(
                height: 38,
                isCompact: true,
                onPressed: () async {
                  final targetGroup = isCustom
                      ? groupCtrl.text.trim()
                      : selected;
                  final finalGroup = targetGroup.isEmpty ? 'Umum' : targetGroup;
                  await ref
                      .read(decksRepositoryProvider)
                      .updateDeckGroup(deck.id, finalGroup);
                  ref.invalidate(decksStreamProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                text: l10n.save,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showDeleteDeckDialog(
    BuildContext context,
    DeckEntry deck,
  ) async {
    final l10n = AppLocalizations.of(context);
    final res = await showDeleteConfirmationWithCloudOption(
      context: context,
      ref: ref,
      title: l10n.tr('dk_delete_deck_title'),
      body: l10n.tr('dk_delete_deck_body', {'name': deck.name}),
    );
    if (res == null || !mounted) return;

    final decksRepo = ref.read(decksRepositoryProvider);
    final subtree = res.deleteFromCloud
        ? await decksRepo.collectDeckSubtreeAndCardIds(deck.id)
        : (deckIds: <String>{}, cardIds: <String>{});

    await decksRepo.deleteDeck(deck.id);
    ref.invalidate(decksStreamProvider);
    ref.invalidate(statisticsProvider);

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

  void _showExportSingleDeckDialog(BuildContext context, DeckEntry deck) {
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
                    const SizedBox(height: 16),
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

  void _showImportDeckDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final textCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetCtx) {
        bool isImporting = false;
        bool showManualPaste = false;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SafeArea(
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
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.file_download_rounded,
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
                                  l10n.tr('dk_import_deck_title'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.tr('dk_import_deck_sub'),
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
                        onTap: isImporting
                            ? null
                            : () async {
                                setSheetState(() => isImporting = true);
                                try {
                                  final deckName =
                                      await DeckFileService.pickAndImportRecallFile(
                                        settingsRepo: ref.read(
                                          settingsRepositoryProvider,
                                        ),
                                      );
                                  if (deckName != null) {
                                    ref.invalidate(decksStreamProvider);
                                    ref.invalidate(statisticsProvider);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            l10n.tr('dk_import_deck_success', {
                                              'name': deckName,
                                            }),
                                          ),
                                          backgroundColor: AppColors.primary,
                                        ),
                                      );
                                    }
                                  } else {
                                    setSheetState(() => isImporting = false);
                                  }
                                } catch (e) {
                                  setSheetState(() => isImporting = false);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.tr('dk_import_error', {
                                            'err': e,
                                          }),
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
                                  Icons.file_open_rounded,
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
                                      l10n.tr('dk_import_recall_title'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.tr('dk_import_recall_sub'),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.darkTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.folder_open_rounded,
                                size: 18,
                                color: AppColors.darkTextMuted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Option 2: File .csv / .tsv
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isImporting
                            ? null
                            : () {
                                Navigator.pop(ctx);
                                _showImportCsvDialog(context);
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
                                      l10n.tr('dk_import_csv_option_title'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.tr('dk_import_csv_option_sub'),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.darkTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.folder_open_rounded,
                                size: 18,
                                color: AppColors.darkTextMuted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Option 3: File Anki (.apkg / .colpkg)
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: isImporting
                            ? null
                            : () async {
                                setSheetState(() => isImporting = true);
                                try {
                                  final res =
                                      await DeckFileService.pickAndImportApkgFile(
                                        db: ref.read(databaseProvider),
                                      );
                                  if (res != null) {
                                    ref.invalidate(decksStreamProvider);
                                    ref.invalidate(statisticsProvider);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            l10n.tr('dk_import_apkg_success', {
                                              'cards': res.cardsImported,
                                              'decks': res.decksImported,
                                            }),
                                          ),
                                          backgroundColor: AppColors.primary,
                                        ),
                                      );
                                    }
                                  } else {
                                    setSheetState(() => isImporting = false);
                                  }
                                } catch (e) {
                                  setSheetState(() => isImporting = false);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.tr('dk_import_apkg_error', {
                                            'err': e,
                                          }),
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
                                  color: AppColors.tactileOrange.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.inventory_2_rounded,
                                  color: AppColors.tactileOrange,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.tr('dk_import_apkg_title'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.tr('dk_import_apkg_sub'),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.darkTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.folder_open_rounded,
                                size: 18,
                                color: AppColors.darkTextMuted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Option 4: Manual text paste toggle
                      GestureDetector(
                        onTap: () => setSheetState(
                          () => showManualPaste = !showManualPaste,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                showManualPaste
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 18,
                                color: AppColors.darkTextSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                showManualPaste
                                    ? l10n.tr('dk_import_hide_paste')
                                    : l10n.tr('dk_import_show_paste'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (showManualPaste) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: textCtrl,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: l10n.tr('dk_import_paste_hint'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            contentPadding: const EdgeInsets.all(10),
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TactileButton.green(
                          height: 40,
                          onPressed: () async {
                            final raw = textCtrl.text.trim();
                            if (raw.isEmpty) return;
                            try {
                              final deckName = await ref
                                  .read(settingsRepositoryProvider)
                                  .importSingleDeck(raw);
                              ref.invalidate(decksStreamProvider);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.tr('dk_import_deck_success', {
                                        'name': deckName,
                                      }),
                                    ),
                                    backgroundColor: AppColors.primary,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.tr('dk_import_error', {'err': e}),
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          text: l10n.tr('dk_import_from_text'),
                        ),
                      ],

                      if (isImporting) ...[
                        const SizedBox(height: 16),
                        DeckTransferAnimationWidget(
                          isExport: false,
                          label: l10n.tr('dk_transfer_import_label'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showImportCsvDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textCtrl = TextEditingController();
    String? selectedDeckId;
    List<Map<String, String>> parsedCards = [];
    String? errorMsg;
    bool isImporting = false;

    final decks = ref.read(decksStreamProvider).value ?? [];
    if (decks.isNotEmpty) {
      selectedDeckId = decks.first.deck.id;
    }

    void parseInput(String raw) {
      final lines = raw
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final cards = <Map<String, String>>[];
      for (final line in lines) {
        String delimiter = ',';
        if (line.contains('\t')) {
          delimiter = '\t';
        } else if (line.contains(';')) {
          delimiter = ';';
        }
        final parts = line.split(delimiter);
        if (parts.length >= 2) {
          final q = parts[0].trim();
          final a = parts.sublist(1).join(delimiter).trim();
          if (q.isNotEmpty && a.isNotEmpty) {
            cards.add({'front': q, 'back': a});
          }
        }
      }
      parsedCards = cards;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return Dialog(
            backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            child: SizedBox(
              width: double.infinity,
              height: (MediaQuery.of(context).size.height * 0.8).clamp(
                420.0,
                650.0,
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.table_chart_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.tr('dk_csv_title'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (errorMsg != null) ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.error.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  errorMsg!,
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                            Text(
                              l10n.tr('dk_csv_select_deck_upper'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (decks.isEmpty)
                              Text(
                                l10n.tr('dk_csv_no_decks'),
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontSize: 12,
                                ),
                              )
                            else
                              DropdownButtonFormField<String>(
                                initialValue: selectedDeckId,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                items: decks.map((d) {
                                  return DropdownMenuItem(
                                    value: d.deck.id,
                                    child: Text(
                                      d.deck.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) =>
                                    setDialogState(() => selectedDeckId = val),
                              ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  l10n.tr('dk_csv_text_upper'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accent,
                                  ),
                                ),
                                TextButton.icon(
                                  icon: const Icon(
                                    Icons.folder_open_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    l10n.tr('dk_csv_open_file'),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  onPressed: () async {
                                    final res = await FilePicker.platform
                                        .pickFiles(
                                          type: FileType.custom,
                                          allowedExtensions: [
                                            'csv',
                                            'tsv',
                                            'txt',
                                          ],
                                        );
                                    if (res != null &&
                                        res.files.single.path != null) {
                                      final content = await File(
                                        res.files.single.path!,
                                      ).readAsString();
                                      textCtrl.text = content;
                                      parseInput(content);
                                      setDialogState(() {});
                                    }
                                  },
                                ),
                              ],
                            ),
                            TextField(
                              controller: textCtrl,
                              maxLines: 6,
                              decoration: InputDecoration(
                                hintText: l10n.tr('dk_csv_paste_hint'),
                                hintStyle: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.darkTextMuted,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                              onChanged: (val) {
                                parseInput(val);
                                setDialogState(() {});
                              },
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: parsedCards.isNotEmpty
                                    ? AppColors.tactileGreen.withValues(
                                        alpha: 0.12,
                                      )
                                    : (isDark
                                          ? AppColors.darkSurfaceElevated
                                          : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: parsedCards.isNotEmpty
                                      ? AppColors.tactileGreen.withValues(
                                          alpha: 0.3,
                                        )
                                      : Colors.transparent,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    parsedCards.isNotEmpty
                                        ? Icons.check_circle_rounded
                                        : Icons.info_outline_rounded,
                                    size: 16,
                                    color: parsedCards.isNotEmpty
                                        ? AppColors.tactileGreen
                                        : AppColors.darkTextMuted,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      parsedCards.isNotEmpty
                                          ? l10n.tr('dk_csv_ready_count', {
                                              'n': parsedCards.length,
                                            })
                                          : l10n.tr('dk_csv_format_hint'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: parsedCards.isNotEmpty
                                            ? AppColors.tactileGreen
                                            : (isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors
                                                        .lightTextSecondary),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isImporting) ...[
                              const SizedBox(height: 12),
                              DeckTransferAnimationWidget(
                                isExport: false,
                                label: l10n.tr('dk_transfer_csv_label'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TactileButton.neutral(
                          height: 40,
                          isCompact: true,
                          onPressed: () => Navigator.of(ctx).pop(),
                          text: l10n.cancel,
                        ),
                        const SizedBox(width: 10),
                        TactileButton.green(
                          height: 40,
                          isCompact: true,
                          onPressed:
                              (parsedCards.isEmpty ||
                                  selectedDeckId == null ||
                                  isImporting)
                              ? null
                              : () async {
                                  setDialogState(() {
                                    isImporting = true;
                                    errorMsg = null;
                                  });
                                  try {
                                    int count = 0;
                                    final flashRepo = ref.read(
                                      flashcardsRepositoryProvider,
                                    );
                                    for (final c in parsedCards) {
                                      await flashRepo.createFlashcard(
                                        deckId: selectedDeckId!,
                                        front: c['front']!,
                                        back: c['back']!,
                                        tagNames: ['csv-import'],
                                      );
                                      count++;
                                    }
                                    ref.invalidate(decksStreamProvider);
                                    ref.invalidate(statisticsProvider);
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                    }
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            l10n.tr('dk_csv_import_success', {
                                              'n': count,
                                            }),
                                          ),
                                          backgroundColor: AppColors.primary,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setDialogState(() {
                                      isImporting = false;
                                      errorMsg = l10n.tr('dk_import_error', {
                                        'err': e,
                                      });
                                    });
                                  }
                                },
                          text: isImporting
                              ? l10n.tr('dk_importing')
                              : l10n.tr('dk_import_now'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

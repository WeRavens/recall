import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/cloud_sync_service.dart';
import 'package:recall/core/theme/app_colors.dart';

class CloudSyncManagerScreen extends ConsumerStatefulWidget {
  final String userId;

  const CloudSyncManagerScreen({super.key, required this.userId});

  static Future<void> show(BuildContext context, {required String userId}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CloudSyncManagerScreen(userId: userId),
      ),
    );
  }

  @override
  ConsumerState<CloudSyncManagerScreen> createState() =>
      _CloudSyncManagerScreenState();
}

class _CloudSyncManagerScreenState extends ConsumerState<CloudSyncManagerScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  bool _isLoading = true;
  bool _isBusy = false;
  String? _loadError;

  CloudBackupData _cloudBackup = CloudBackupData.empty();
  CloudBackupData _localBackup = CloudBackupData.empty();

  final Set<String> _selectedCloudDeckIds = {};
  final Set<String> _selectedDeviceDeckIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSnapshot();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSnapshot({bool preserveSelections = false}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final settingsRepo = ref.read(settingsRepositoryProvider);
      final cloudSync = ref.read(cloudSyncServiceProvider);
      final lang = ref.read(appLocaleProvider).languageCode;

      final localJson = await settingsRepo.exportToJson();
      final localParsed = CloudBackupData.fromJsonString(localJson);
      final cloudParsed = await cloudSync.fetchCloudBackup(
        userId: widget.userId,
        languageCode: lang,
      );

      if (!mounted) return;
      final cloudIds = cloudParsed.decks
          .map((d) => d['id'] as String?)
          .whereType<String>()
          .toSet();
      final localIds = localParsed.decks
          .map((d) => d['id'] as String?)
          .whereType<String>()
          .toSet();

      setState(() {
        _localBackup = localParsed;
        _cloudBackup = cloudParsed;
        if (!preserveSelections) {
          _selectedCloudDeckIds.clear();
          _selectedDeviceDeckIds.clear();
        } else {
          _selectedCloudDeckIds.retainAll(cloudIds);
          _selectedDeviceDeckIds.retainAll(localIds);
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = '$e';
        _isLoading = false;
      });
    }
  }

  String _formatDateTime(DateTime dt) {
    final l = dt.toLocal();
    final d = l.day.toString().padLeft(2, '0');
    final m = l.month.toString().padLeft(2, '0');
    final h = l.hour.toString().padLeft(2, '0');
    final min = l.minute.toString().padLeft(2, '0');
    return '$d/$m/${l.year} $h:$min';
  }

  Future<void> _runFullSync() async {
    if (_isBusy) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    HapticFeedback.mediumImpact();
    setState(() => _isBusy = true);
    try {
      final result = await ref.read(cloudSyncServiceProvider).syncWithCloud(
            userId: widget.userId,
            settingsRepo: ref.read(settingsRepositoryProvider),
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      await _loadSnapshot();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(
            result.mergedCards > 0
                ? l10n.tr('sp_sync_done_merged', {'n': result.mergedCards})
                : l10n.tr('sp_sync_done_clean'),
            style: const TextStyle(
              color: Color(0xFF041E15),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sp_sync_failed', {'err': '$e'}))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _downloadSelectedFromCloud() async {
    if (_isBusy || _selectedCloudDeckIds.isEmpty) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    HapticFeedback.lightImpact();
    setState(() => _isBusy = true);
    try {
      final result = await ref
          .read(cloudSyncServiceProvider)
          .downloadSelectedDecksFromCloud(
            userId: widget.userId,
            settingsRepo: ref.read(settingsRepositoryProvider),
            selectedDeckIds: Set<String>.from(_selectedCloudDeckIds),
            cachedCloud: _cloudBackup,
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
      ref.invalidate(decksStreamProvider);
      ref.invalidate(statisticsProvider);
      await _loadSnapshot(preserveSelections: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(
            l10n.tr('cs_downloaded_msg', {'n': result.mergedCards}),
            style: const TextStyle(
              color: Color(0xFF041E15),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sp_sync_failed', {'err': '$e'}))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _uploadSelectedToCloud() async {
    if (_isBusy || _selectedDeviceDeckIds.isEmpty) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    HapticFeedback.lightImpact();
    setState(() => _isBusy = true);
    try {
      final result = await ref
          .read(cloudSyncServiceProvider)
          .uploadSelectedDecksToCloud(
            userId: widget.userId,
            settingsRepo: ref.read(settingsRepositoryProvider),
            selectedDeckIds: Set<String>.from(_selectedDeviceDeckIds),
            cachedCloud: _cloudBackup,
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
      await _loadSnapshot(preserveSelections: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(
            l10n.tr('cs_uploaded_msg', {
              'decks': result.uploadedDecks,
              'cards': result.mergedCards,
            }),
            style: const TextStyle(
              color: Color(0xFF041E15),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sp_sync_failed', {'err': '$e'}))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _confirmDeleteDeckFromCloud(CloudDeckSummary deck) async {
    if (_isBusy) return;
    final l10n = AppLocalizations.forCode(
      ref.read(appLocaleProvider).languageCode,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('cs_delete_deck_cloud_title')),
        content: Text(l10n.tr('cs_delete_deck_cloud_body', {'name': deck.name})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.tr('common_delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final updated = await ref
          .read(cloudSyncServiceProvider)
          .deleteDecksFromCloud(
            userId: widget.userId,
            deckIds: {deck.id},
            cachedCloud: _cloudBackup,
            languageCode: ref.read(appLocaleProvider).languageCode,
          );
      if (!mounted) return;
      setState(() {
        _cloudBackup = updated;
        _selectedCloudDeckIds.remove(deck.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('cs_deleted_from_cloud'))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sp_sync_failed', {'err': '$e'}))),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openCloudDeckCardsSheet(CloudDeckSummary deck) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkSurface
          : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _CloudDeckCardsSheet(
        deck: deck,
        cards: _cloudBackup.cardsForDeck(deck.id),
        onDeleteCards: (cardIds) async {
          if (cardIds.isEmpty) return;
          final updated = await ref
              .read(cloudSyncServiceProvider)
              .deleteFlashcardsFromCloud(
                userId: widget.userId,
                cardIds: cardIds,
                cachedCloud: _cloudBackup,
                languageCode: ref.read(appLocaleProvider).languageCode,
              );
          if (mounted) {
            setState(() => _cloudBackup = updated);
          }
        },
      ),
    );
  }

  ({String label, Color color}) _deckStatusBadge({
    required CloudDeckSummary deck,
    required Map<String, CloudDeckSummary> counterpartById,
    required bool isCloudTab,
    required AppLocalizations l10n,
  }) {
    final other = counterpartById[deck.id];
    if (other == null) {
      return isCloudTab
          ? (label: l10n.tr('cs_status_cloud_only'), color: AppColors.accent)
          : (
              label: l10n.tr('cs_status_device_only'),
              color: AppColors.tactileOrange,
            );
    }
    final diffSec = deck.updatedAt.difference(other.updatedAt).inSeconds;
    if (isCloudTab) {
      if (diffSec > 2 || deck.cardCount != other.cardCount) {
        return (
          label: l10n.tr('cs_status_cloud_newer'),
          color: AppColors.tactileBlue,
        );
      }
      if (diffSec < -2) {
        return (
          label: l10n.tr('cs_status_device_newer'),
          color: AppColors.tactileOrange,
        );
      }
    } else {
      if (diffSec > 2 || deck.cardCount != other.cardCount) {
        return (
          label: l10n.tr('cs_status_device_newer'),
          color: AppColors.tactileOrange,
        );
      }
      if (diffSec < -2) {
        return (
          label: l10n.tr('cs_status_cloud_newer'),
          color: AppColors.tactileBlue,
        );
      }
    }
    return (label: l10n.tr('cs_status_synced'), color: AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cloudDecks = _cloudBackup.summarizeDecks();
    final localDecks = _localBackup.summarizeDecks();
    final cloudById = {for (final d in cloudDecks) d.id: d};
    final localById = {for (final d in localDecks) d.id: d};

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('cs_title')),
        actions: [
          IconButton(
            tooltip: l10n.tr('cs_retry'),
            onPressed: _isLoading || _isBusy ? null : _loadSnapshot,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top Summary & Full 2-Way Sync Bar
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.tr('cs_summary_counts', {
                    'cDecks': cloudDecks.length,
                    'cCards': _cloudBackup.flashcards.length,
                    'lDecks': localDecks.length,
                    'lCards': _localBackup.flashcards.length,
                  }),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: (_isLoading || _isBusy) ? null : _runFullSync,
                  icon: _isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync_rounded, size: 19),
                  label: Text(l10n.tr('cs_full_sync_btn')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: const Color(0xFF041E15),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          TabBar(
            controller: _tabController,
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
            tabs: [
              Tab(
                icon: const Icon(Icons.cloud_download_rounded, size: 18),
                text: l10n.tr('cs_tab_cloud', {'n': cloudDecks.length}),
              ),
              Tab(
                icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                text: l10n.tr('cs_tab_device', {'n': localDecks.length}),
              ),
            ],
          ),

          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(l10n.tr('cs_loading')),
                      ],
                    ),
                  )
                : _loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.cloud_off_rounded,
                                size: 42,
                                color: AppColors.error,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.tr('cs_load_failed', {'err': _loadError!}),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _loadSnapshot,
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(l10n.tr('cs_retry')),
                              ),
                            ],
                          ),
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildDeckSelectionTab(
                            decks: cloudDecks,
                            counterpartById: localById,
                            selectedIds: _selectedCloudDeckIds,
                            isCloudTab: true,
                            isDark: isDark,
                            l10n: l10n,
                            emptyText: l10n.tr('cs_empty_cloud'),
                            actionLabel: l10n.tr('cs_download_selected', {
                              'n': _selectedCloudDeckIds.length,
                            }),
                            actionIcon: Icons.download_rounded,
                            onAction: _downloadSelectedFromCloud,
                          ),
                          _buildDeckSelectionTab(
                            decks: localDecks,
                            counterpartById: cloudById,
                            selectedIds: _selectedDeviceDeckIds,
                            isCloudTab: false,
                            isDark: isDark,
                            l10n: l10n,
                            emptyText: l10n.tr('cs_empty_device'),
                            actionLabel: l10n.tr('cs_upload_selected', {
                              'n': _selectedDeviceDeckIds.length,
                            }),
                            actionIcon: Icons.cloud_upload_rounded,
                            onAction: _uploadSelectedToCloud,
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeckSelectionTab({
    required List<CloudDeckSummary> decks,
    required Map<String, CloudDeckSummary> counterpartById,
    required Set<String> selectedIds,
    required bool isCloudTab,
    required bool isDark,
    required AppLocalizations l10n,
    required String emptyText,
    required String actionLabel,
    required IconData actionIcon,
    required VoidCallback onAction,
  }) {
    if (decks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
              height: 1.45,
            ),
          ),
        ),
      );
    }

    final allSelected =
        decks.isNotEmpty && decks.every((d) => selectedIds.contains(d.id));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              TextButton.icon(
                onPressed: _isBusy
                    ? null
                    : () {
                        setState(() {
                          if (allSelected) {
                            selectedIds.clear();
                          } else {
                            selectedIds
                              ..clear()
                              ..addAll(decks.map((d) => d.id));
                          }
                        });
                      },
                icon: Icon(
                  allSelected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
                label: Text(
                  allSelected
                      ? l10n.tr('cs_unselect_all')
                      : l10n.tr('cs_select_all'),
                ),
              ),
              const Spacer(),
              Text(
                l10n.tr('cs_selected_count', {'n': selectedIds.length}),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: decks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (ctx, idx) {
              final deck = decks[idx];
              final checked = selectedIds.contains(deck.id);
              final status = _deckStatusBadge(
                deck: deck,
                counterpartById: counterpartById,
                isCloudTab: isCloudTab,
                l10n: l10n,
              );

              return Material(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _isBusy
                      ? null
                      : () {
                          setState(() {
                            if (checked) {
                              selectedIds.remove(deck.id);
                            } else {
                              selectedIds.add(deck.id);
                            }
                          });
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: checked
                            ? AppColors.primary
                            : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder),
                        width: checked ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: checked,
                          activeColor: AppColors.primary,
                          onChanged: _isBusy
                              ? null
                              : (val) {
                                  setState(() {
                                    if (val == true) {
                                      selectedIds.add(deck.id);
                                    } else {
                                      selectedIds.remove(deck.id);
                                    }
                                  });
                                },
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      deck.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (deck.isSubDeck) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.tactileBlue
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        l10n.tr('cs_subdeck_of'),
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.tactileBlue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${deck.groupName} • ${l10n.tr('cs_cards_count', {'n': deck.cardCount})} • ${_formatDateTime(deck.updatedAt)}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: status.color
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      status.label,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: status.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (isCloudTab) ...[
                          IconButton(
                            tooltip: l10n.tr('cs_view_cards'),
                            onPressed: _isBusy
                                ? null
                                : () => _openCloudDeckCardsSheet(deck),
                            icon: const Icon(Icons.list_alt_rounded, size: 20),
                          ),
                          IconButton(
                            tooltip: l10n.tr('cs_delete_deck_cloud_title'),
                            onPressed: _isBusy
                                ? null
                                : () => _confirmDeleteDeckFromCloud(deck),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: AppColors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_isBusy || selectedIds.isEmpty) ? null : onAction,
                icon: Icon(actionIcon, size: 19),
                label: Text(actionLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCloudTab
                      ? AppColors.tactileBlue
                      : AppColors.primary,
                  foregroundColor: isCloudTab
                      ? Colors.white
                      : const Color(0xFF041E15),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CloudDeckCardsSheet extends StatefulWidget {
  final CloudDeckSummary deck;
  final List<CloudCardSummary> cards;
  final Future<void> Function(Set<String> cardIds) onDeleteCards;

  const _CloudDeckCardsSheet({
    required this.deck,
    required this.cards,
    required this.onDeleteCards,
  });

  @override
  State<_CloudDeckCardsSheet> createState() => _CloudDeckCardsSheetState();
}

class _CloudDeckCardsSheetState extends State<_CloudDeckCardsSheet> {
  late List<CloudCardSummary> _cards;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _cards = List<CloudCardSummary>.of(widget.cards);
  }

  Future<void> _deleteSingleCard(CloudCardSummary card) async {
    if (_isDeleting) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('cs_delete_card_cloud_title')),
        content: Text(
          l10n.tr('cs_delete_card_cloud_body', {'deck': widget.deck.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.tr('common_delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await widget.onDeleteCards({card.id});
      if (!mounted) return;
      setState(() {
        _cards.removeWhere((c) => c.id == card.id);
        _isDeleting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('cs_deleted_from_cloud'))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('sp_sync_failed', {'err': '$e'}))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('cs_cards_in_cloud_title', {
                        'name': widget.deck.name,
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_isDeleting)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (_cards.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.tr('cs_no_cards_in_cloud'),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  padding: const EdgeInsets.all(14),
                  shrinkWrap: true,
                  itemCount: _cards.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, idx) {
                    final card = _cards[idx];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF142128)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  card.front,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  card.back,
                                  maxLines: 2,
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
                            tooltip: l10n.tr('cs_delete_card_cloud_title'),
                            onPressed: _isDeleting
                                ? null
                                : () => _deleteSingleCard(card),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.error,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

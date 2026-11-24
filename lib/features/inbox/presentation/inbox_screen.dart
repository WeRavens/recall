import 'package:flutter/material.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/os_integration_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/widgets/consistent_ui_components.dart';
import 'package:recall/core/widgets/tactile_button.dart';
import 'package:recall/features/inbox/data/inbox_repository.dart';

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  String _selectedFilter = 'all'; // 'all', 'developer', 'league'
  bool _isSyncing = false;
  List<InboxMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _syncCloudMessages();
  }

  void _loadMessages() {
    final repo = ref.read(inboxRepositoryProvider);
    setState(() {
      _messages = repo.getMessages();
    });
    ref.read(inboxUnreadCountProvider.notifier).refresh();
  }

  Future<void> _syncCloudMessages() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    await ref.read(inboxRepositoryProvider).syncDeveloperBroadcasts();
    if (!mounted) return;
    setState(() => _isSyncing = false);
    _loadMessages();
  }

  List<InboxMessage> get _filteredMessages {
    if (_selectedFilter == 'developer') {
      return _messages.where((m) => m.category == 'developer').toList();
    }
    if (_selectedFilter == 'league') {
      return _messages
          .where((m) => m.category == 'league' || m.category == 'streak')
          .toList();
    }
    return _messages;
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'developer':
        return AppColors.primary;
      case 'league':
        return AppColors.tactileOrange;
      case 'streak':
        return const Color(0xFF1CB0F6);
      default:
        return AppColors.accent;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'developer':
        return Icons.verified_rounded;
      case 'league':
        return Icons.emoji_events_rounded;
      case 'streak':
        return Icons.ac_unit_rounded;
      default:
        return Icons.mail_rounded;
    }
  }

  String _categoryLabel(String category, AppLocalizations l10n) {
    switch (category) {
      case 'developer':
        return l10n.tr('ls_inbox_cat_developer');
      case 'league':
        return l10n.leagueTitle;
      case 'streak':
        return l10n.tr('ls_inbox_cat_streak');
      default:
        return l10n.tr('ls_inbox_cat_system');
    }
  }

  String _formatDate(DateTime dt, AppLocalizations l10n) {
    final month = l10n.tr('ls_month_${dt.month}');
    final time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return l10n.tr('ls_date_dmy_hm', {
      'day': dt.day,
      'month': month,
      'year': dt.year,
      'time': time,
    });
  }

  Future<void> _openMessageDetail(InboxMessage msg) async {
    HapticFeedback.selectionClick();
    await ref.read(inboxRepositoryProvider).markAsRead(msg.id);
    _loadMessages();

    if (!mounted) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _categoryColor(msg.category);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (modalContext, setSheetState) {
          final l10n = AppLocalizations.of(modalContext);
          final latest = _messages.firstWhere(
            (m) => m.id == msg.id,
            orElse: () => msg,
          );
          final hasReward = latest.rewardXp > 0 || latest.rewardFreezes > 0;
          final rewardParts = <String>[
            if (latest.rewardXp > 0) '+${latest.rewardXp} EXP',
            if (latest.rewardFreezes > 0)
              '+${latest.rewardFreezes} ${l10n.tr('ls_inbox_streak_freeze_unit')}',
          ];

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _categoryIcon(latest.category),
                          color: color,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _categoryLabel(latest.category, l10n),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              InboxRepository.localizedSender(latest, l10n),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              _formatDate(latest.createdAt, l10n),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.darkTextMuted
                                    : AppColors.lightTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    InboxRepository.localizedTitle(latest, l10n),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                    ),
                  ),
                  const Divider(height: 24),
                  Text(
                    InboxRepository.localizedBody(latest, l10n),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                    ),
                  ),
                  if (hasReward) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.tactileYellow.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.tactileYellow.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Text('🎁', style: TextStyle(fontSize: 20)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.tr('ls_inbox_reward_attachment', {
                                    'items': rewardParts.join(' '),
                                  }),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.tactileOrange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (latest.isRewardClaimed)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                l10n.tr('ls_inbox_reward_claimed'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else
                            TactileButton.green(
                              height: 44,
                              icon: Icons.card_giftcard_rounded,
                              text: l10n.tr('ls_inbox_claim_now'),
                              onPressed: () async {
                                HapticFeedback.mediumImpact();
                                final res = await ref
                                    .read(inboxRepositoryProvider)
                                    .claimReward(latest.id, l10n: l10n);
                                await OsIntegrationService.instance
                                    .playSoundEffect(
                                      res.ok ? 'correct' : 'wrong',
                                    );
                                ref.invalidate(statisticsProvider);
                                _loadMessages();
                                setSheetState(() {});
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(res.message),
                                    backgroundColor: res.ok
                                        ? AppColors.primary
                                        : AppColors.tactileOrange,
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final unread = _messages.where((m) => !m.isRead).length;
    final items = _filteredMessages;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Text(
              l10n.inboxTooltip,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            if (unread > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.tr('inbox_new_badge', {'n': unread}),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.tr('inbox_check_tooltip'),
            onPressed: _isSyncing ? null : _syncCloudMessages,
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
          if (unread > 0)
            IconButton(
              tooltip: l10n.tr('inbox_mark_all_read'),
              onPressed: () async {
                await ref.read(inboxRepositoryProvider).markAllAsRead();
                _loadMessages();
              },
              icon: const Icon(Icons.done_all_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                _buildFilterChip(
                  'all',
                  l10n.tr('inbox_all_tab', {'n': _messages.length}),
                  isDark,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'developer',
                  l10n.tr('inbox_dev_tab'),
                  isDark,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'league',
                  l10n.tr('inbox_league_tab'),
                  isDark,
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.mark_email_read_outlined,
                            size: 52,
                            color: AppColors.darkTextMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.tr('ls_inbox_empty_category'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final msg = items[index];
                      final color = _categoryColor(msg.category);
                      return GestureDetector(
                        onTap: () => _openMessageDetail(msg),
                        child: TactileCard(
                          accentColor: !msg.isRead
                              ? color.withValues(alpha: 0.55)
                              : null,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _categoryIcon(msg.category),
                                  color: color,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            InboxRepository.localizedSender(
                                              msg,
                                              l10n,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: color,
                                            ),
                                          ),
                                        ),
                                        if (!msg.isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      InboxRepository.localizedTitle(msg, l10n),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: msg.isRead
                                            ? FontWeight.w700
                                            : FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      InboxRepository.localizedBody(msg, l10n),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Text(
                                          _formatDate(msg.createdAt, l10n),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: isDark
                                                ? AppColors.darkTextMuted
                                                : AppColors.lightTextMuted,
                                          ),
                                        ),
                                        const Spacer(),
                                        if (msg.hasUnclaimedReward)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.tactileYellow
                                                  .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: AppColors.tactileYellow
                                                    .withValues(alpha: 0.5),
                                              ),
                                            ),
                                            child: Text(
                                              '🎁 ${l10n.tr('inbox_claim_reward')}',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.tactileOrange,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String id, String label, bool isDark) {
    final selected = _selectedFilter == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.darkSurface : Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.black87),
          ),
        ),
      ),
    );
  }
}

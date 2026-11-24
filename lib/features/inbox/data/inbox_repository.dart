import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InboxMessage {
  final String id;
  final String title;
  final String sender;
  final String category; // 'developer' | 'league' | 'streak' | 'system'
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final int rewardXp;
  final int rewardFreezes;
  final bool isRewardClaimed;
  final Map<String, String> meta;

  const InboxMessage({
    required this.id,
    required this.title,
    required this.sender,
    required this.category,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.rewardXp = 0,
    this.rewardFreezes = 0,
    this.isRewardClaimed = false,
    this.meta = const {},
  });

  bool get hasUnclaimedReward =>
      !isRewardClaimed && (rewardXp > 0 || rewardFreezes > 0);

  InboxMessage copyWith({
    String? id,
    String? title,
    String? sender,
    String? category,
    String? body,
    DateTime? createdAt,
    bool? isRead,
    int? rewardXp,
    int? rewardFreezes,
    bool? isRewardClaimed,
    Map<String, String>? meta,
  }) {
    return InboxMessage(
      id: id ?? this.id,
      title: title ?? this.title,
      sender: sender ?? this.sender,
      category: category ?? this.category,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      rewardXp: rewardXp ?? this.rewardXp,
      rewardFreezes: rewardFreezes ?? this.rewardFreezes,
      isRewardClaimed: isRewardClaimed ?? this.isRewardClaimed,
      meta: meta ?? this.meta,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'sender': sender,
        'category': category,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        'rewardXp': rewardXp,
        'rewardFreezes': rewardFreezes,
        'isRewardClaimed': isRewardClaimed,
        if (meta.isNotEmpty) 'meta': meta,
      };

  factory InboxMessage.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['meta'];
    final parsedMeta = rawMeta is Map
        ? rawMeta.map((k, v) => MapEntry(k.toString(), v.toString()))
        : const <String, String>{};
    return InboxMessage(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Pesan Recall').toString(),
      sender: (json['sender'] ?? 'Sistem Recall').toString(),
      category: (json['category'] ?? 'system').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      isRead: json['isRead'] == true,
      rewardXp: (json['rewardXp'] as num?)?.toInt() ?? 0,
      rewardFreezes: (json['rewardFreezes'] as num?)?.toInt() ?? 0,
      isRewardClaimed: json['isRewardClaimed'] == true,
      meta: parsedMeta,
    );
  }
}

class InboxRepository {
  final SharedPreferences _prefs;
  final SettingsRepository _settingsRepo;

  static const String _keyMessages = 'recall_inbox_messages_v1';
  static const String _keySeeded = 'recall_inbox_seeded_v1';

  InboxRepository(this._prefs, this._settingsRepo);

  List<InboxMessage> _readRawList() {
    final raw = _prefs.getString(_keyMessages);
    if (raw == null || raw.trim().isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => InboxMessage.fromJson(Map<String, dynamic>.from(e)))
          .where((m) => m.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<InboxMessage> _ensureSeeded() {
    final existing = _readRawList();
    if (_prefs.getBool(_keySeeded) == true && existing.isNotEmpty) {
      return existing;
    }

    if (existing.isEmpty && _prefs.getBool(_keySeeded) != true) {
      final now = DateTime.now();
      final l10n = AppLocalizations.forCode(_settingsRepo.getLanguage());
      final starter = [
        InboxMessage(
          id: 'welcome_dev_v1',
          title: l10n.tr('ls_inbox_welcome_title'),
          sender: l10n.tr('ls_inbox_sender_dev'),
          category: 'developer',
          body: l10n.tr('ls_inbox_welcome_body'),
          createdAt: now,
          rewardXp: 100,
        ),
        InboxMessage(
          id: 'league_guide_v1',
          title: l10n.tr('ls_inbox_guide_title'),
          sender: l10n.tr('ls_inbox_sender_league'),
          category: 'league',
          body: l10n.tr('ls_inbox_guide_body'),
          createdAt: now.subtract(const Duration(minutes: 5)),
        ),
      ];
      _saveListSync(starter);
      _prefs.setBool(_keySeeded, true);
      return starter;
    }

    return existing;
  }

  void _saveListSync(List<InboxMessage> items) {
    final sorted = [...items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _prefs.setString(
      _keyMessages,
      jsonEncode(sorted.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> _saveList(List<InboxMessage> items) async {
    final sorted = [...items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _prefs.setString(
      _keyMessages,
      jsonEncode(sorted.map((m) => m.toJson()).toList()),
    );
  }

  List<InboxMessage> getMessages() {
    final list = _ensureSeeded();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int getUnreadCount() {
    return getMessages().where((m) => !m.isRead).length;
  }

  Future<void> addMessage(InboxMessage msg) async {
    if (msg.id.trim().isEmpty) return;
    final current = getMessages();
    if (current.any((m) => m.id == msg.id)) return;
    current.add(msg);
    await _saveList(current);
  }

  Future<void> markAsRead(String id) async {
    final current = getMessages();
    bool changed = false;
    final updated = current.map((m) {
      if (m.id == id && !m.isRead) {
        changed = true;
        return m.copyWith(isRead: true);
      }
      return m;
    }).toList();
    if (changed) {
      await _saveList(updated);
    }
  }

  Future<void> markAllAsRead() async {
    final current = getMessages();
    final updated = current.map((m) => m.copyWith(isRead: true)).toList();
    await _saveList(updated);
  }

  Future<({bool ok, String message})> claimReward(
    String id, {
    AppLocalizations? l10n,
  }) async {
    final loc = l10n ?? AppLocalizations.forCode(_settingsRepo.getLanguage());
    final current = getMessages();
    final idx = current.indexWhere((m) => m.id == id);
    if (idx == -1) {
      return (ok: false, message: loc.tr('ls_inbox_claim_not_found'));
    }

    final target = current[idx];
    if (target.rewardXp <= 0 && target.rewardFreezes <= 0) {
      return (ok: false, message: loc.tr('ls_inbox_claim_no_reward'));
    }
    if (target.isRewardClaimed) {
      return (ok: false, message: loc.tr('ls_inbox_claim_already'));
    }

    if (target.rewardXp > 0) {
      await _settingsRepo.addBonusXp(target.rewardXp);
    }
    if (target.rewardFreezes > 0) {
      final nextFreezes =
          (_settingsRepo.getStreakFreezes() + target.rewardFreezes).clamp(
        0,
        SettingsRepository.maxStreakFreezes,
      );
      await _settingsRepo.setStreakFreezes(nextFreezes);
    }

    current[idx] = target.copyWith(isRead: true, isRewardClaimed: true);
    await _saveList(current);

    final parts = <String>[];
    if (target.rewardXp > 0) parts.add('+${target.rewardXp} EXP');
    if (target.rewardFreezes > 0) {
      parts.add(
        '+${target.rewardFreezes} ${loc.tr('ls_inbox_streak_freeze_unit')}',
      );
    }
    return (
      ok: true,
      message: loc.tr('ls_inbox_claim_success', {'reward': parts.join(' & ')}),
    );
  }

  static String localizedSender(InboxMessage msg, AppLocalizations l10n) {
    if (msg.id == 'welcome_dev_v1') {
      return l10n.tr('ls_inbox_sender_dev');
    }
    if (msg.id == 'league_guide_v1' ||
        msg.id.startsWith('league_open_') ||
        msg.id.startsWith('league_result_')) {
      return l10n.tr('ls_inbox_sender_league');
    }
    switch (msg.sender) {
      case 'Developer Recall (Official)':
        return l10n.tr('ls_inbox_sender_dev');
      case 'Panitia Liga Recall':
        return l10n.tr('ls_inbox_sender_league');
      case 'Sistem Recall':
        return l10n.tr('ls_inbox_sender_system');
      default:
        return msg.sender;
    }
  }

  static String localizedTitle(InboxMessage msg, AppLocalizations l10n) {
    if (msg.id == 'welcome_dev_v1') {
      return l10n.tr('ls_inbox_welcome_title');
    }
    if (msg.id == 'league_guide_v1') {
      return l10n.tr('ls_inbox_guide_title');
    }
    if (msg.id.startsWith('league_open_')) {
      final week = msg.meta['week'] ?? msg.id.substring('league_open_'.length);
      if (week.isNotEmpty) {
        return l10n.tr('ls_notif_league_open_inbox_title', {'week': week});
      }
    }
    if (msg.id.startsWith('league_result_')) {
      final rank = msg.meta['rank'];
      if (rank != null && rank.isNotEmpty) {
        return l10n.tr('ls_notif_league_result_inbox_title', {'rank': rank});
      }
    }
    switch (msg.title) {
      case 'Pesan Recall':
        return l10n.tr('ls_inbox_default_msg_title');
      case 'Pengumuman Resmi Recall':
        return l10n.tr('ls_inbox_default_broadcast_title');
      default:
        return msg.title;
    }
  }

  static String localizedBody(InboxMessage msg, AppLocalizations l10n) {
    if (msg.id == 'welcome_dev_v1') {
      return l10n.tr('ls_inbox_welcome_body');
    }
    if (msg.id == 'league_guide_v1') {
      return l10n.tr('ls_inbox_guide_body');
    }
    if (msg.id.startsWith('league_open_')) {
      return l10n.tr('ls_notif_league_open_inbox_body');
    }
    if (msg.id.startsWith('league_result_')) {
      final week = msg.meta['week'];
      final rank = msg.meta['rank'];
      final total = msg.meta['total'];
      final score = msg.meta['score'];
      if (week != null && rank != null && total != null && score != null) {
        return l10n.tr('ls_notif_league_result_inbox_body', {
          'week': week,
          'rank': rank,
          'total': total,
          'score': score,
        });
      }
    }
    return msg.body;
  }

  /// Syncs official developer broadcasts from Firestore collection `app_announcements`.
  Future<void> syncDeveloperBroadcasts() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final l10n = AppLocalizations.forCode(_settingsRepo.getLanguage());
      final snap = await FirebaseFirestore.instance
          .collection('app_announcements')
          .where('active', isEqualTo: true)
          .limit(20)
          .get()
          .timeout(const Duration(seconds: 5));

      for (final doc in snap.docs) {
        final data = doc.data();
        final id = 'broadcast_${doc.id}';
        final ts = data['createdAt'];
        DateTime createdAt = DateTime.now();
        if (ts is Timestamp) {
          createdAt = ts.toDate();
        } else if (ts is String) {
          createdAt = DateTime.tryParse(ts) ?? DateTime.now();
        }
        await addMessage(
          InboxMessage(
            id: id,
            title:
                (data['title'] ?? l10n.tr('ls_inbox_default_broadcast_title'))
                    .toString(),
            sender: (data['sender'] ?? l10n.tr('ls_inbox_sender_dev'))
                .toString(),
            category: (data['category'] ?? 'developer').toString(),
            body: (data['body'] ?? '').toString(),
            createdAt: createdAt,
            rewardXp: (data['rewardXp'] as num?)?.toInt() ?? 0,
            rewardFreezes: (data['rewardFreezes'] as num?)?.toInt() ?? 0,
          ),
        );
      }
    } catch (e) {
      debugPrint('[InboxRepository] Cloud broadcast sync skipped: $e');
    }
  }
}

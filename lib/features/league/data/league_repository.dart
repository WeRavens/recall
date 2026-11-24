import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/localization/country_flags.dart';
import 'package:recall/core/services/groq_service.dart';
import 'package:recall/core/services/notification_service.dart';
import 'package:recall/features/inbox/data/inbox_repository.dart';
import 'package:recall/features/league/data/league_bot_profiles.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LeaguePhase {
  registrationAndPrep,
  examOpen,
  examClosedWaiting,
  standingsBlurred,
  resultsAnnounced,
}

class LeagueParticipant {
  final String id;
  final String name;
  final String bio;
  final int avatarIndex;
  final String tierName;
  final int streakDays;
  final int masteredCards;
  final int prepPoints;
  final int examPoints;
  final bool isCurrentUser;
  final bool isBot;
  final bool hasCompletedExam;
  final bool isBeingEvaluated;
  final String countryCode;
  final String? profession;

  const LeagueParticipant({
    required this.id,
    required this.name,
    required this.bio,
    required this.avatarIndex,
    required this.tierName,
    required this.streakDays,
    required this.masteredCards,
    required this.prepPoints,
    required this.examPoints,
    required this.isCurrentUser,
    required this.isBot,
    this.hasCompletedExam = false,
    this.isBeingEvaluated = false,
    this.countryCode = 'ID',
    this.profession,
  });

  int get totalScore => prepPoints + examPoints;
}

class LeagueRepository {
  final AppDatabase _db;
  final SharedPreferences _prefs;
  final SettingsRepository _settingsRepo;
  final InboxRepository _inboxRepo;
  final String? Function()? _uidProvider;
  final bool _requireAccount;
  final Future<Map<String, dynamic>?> Function(String uid, String weekKey)?
      _cloudFetchLeagueDoc;
  final Future<void> Function(
    String uid,
    String weekKey,
    Map<String, dynamic> data,
  )? _cloudSaveLeagueDoc;

  static const int minEligibleCards = 5;
  static const int examQuestionCount = 20;
  static const int groupCapacity = 20;
  static const int fairChampionThreshold = 1200;

  static const _keyJoinedWeek = 'league_joined_week_key';
  static const _keyExamDoneWeek = 'league_exam_done_week_key';

  LeagueRepository(
    this._db,
    this._prefs,
    this._settingsRepo,
    this._inboxRepo, {
    this._uidProvider,
    this._requireAccount = false,
    this._cloudFetchLeagueDoc,
    this._cloudSaveLeagueDoc,
  });

  /// Active signed-in account UID, or null if guest / logged out.
  String? get activeUid {
    final uid = _uidProvider?.call()?.trim();
    if (uid == null || uid.isEmpty) return null;
    return uid;
  }

  /// Whether an authenticated account is currently active.
  bool get isAccountLoggedIn => activeUid != null;

  bool get _isLoggedOutLocked => _requireAccount && activeUid == null;

  String _scopedKey(String baseKey) {
    final uid = activeUid;
    return uid == null ? baseKey : '${baseKey}_$uid';
  }

  /// Weekly schedule (all automatic via ISO week key):
  /// - Mon–Fri: registration & prep
  /// - Sat 00:00 – Sun 15:29: 20-question AI exam open
  /// - Sun 15:30 – Sun 15:49: exam closed, waiting before final lock
  /// - Sun 15:50 – Sun 15:59: standings blurred while preparing champion & rewards
  /// - Sun 16:00+: final rankings & rewards announced
  LeaguePhase getCurrentPhase([DateTime? now]) {
    final dt = now ?? DateTime.now();
    if (dt.weekday <= DateTime.friday) {
      return LeaguePhase.registrationAndPrep;
    }
    if (dt.weekday == DateTime.saturday) {
      return LeaguePhase.examOpen;
    }
    final totalMinutes = dt.hour * 60 + dt.minute;
    if (totalMinutes < 15 * 60 + 30) {
      return LeaguePhase.examOpen;
    }
    if (totalMinutes < 15 * 60 + 50) {
      return LeaguePhase.examClosedWaiting;
    }
    if (totalMinutes < 16 * 60) {
      return LeaguePhase.standingsBlurred;
    }
    return LeaguePhase.resultsAnnounced;
  }

  String _weekKey([DateTime? now]) => SettingsRepository.isoWeekKey(now);

  DateTime _saturdayStartOfCurrentWeek([DateTime? now]) {
    final dt = now ?? DateTime.now();
    return DateTime(dt.year, dt.month, dt.day - (dt.weekday - 1) + 5);
  }

  bool isJoinedThisWeek([DateTime? now]) {
    if (_isLoggedOutLocked) return false;
    return _prefs.getString(_scopedKey(_keyJoinedWeek)) == _weekKey(now);
  }

  Future<void> setJoinedThisWeek(bool joined, [DateTime? now]) async {
    final week = _weekKey(now);
    if (joined) {
      if (_isLoggedOutLocked) return;
      await _prefs.setString(_scopedKey(_keyJoinedWeek), week);
      if (getSavedCandidateCardsSnapshot(now).isEmpty) {
        await getProportionalCandidateCards(
          targetCount: examQuestionCount,
          now: now,
        );
      }
      unawaited(pushLeagueStateToCloud(now));
    } else if (_prefs.getString(_scopedKey(_keyJoinedWeek)) == week) {
      await _prefs.remove(_scopedKey(_keyJoinedWeek));
    }
  }

  String? getGivenCheerThisWeek(String participantId, [DateTime? now]) {
    final week = _weekKey(now);
    return _prefs.getString(_scopedKey('league_cheer_${week}_$participantId'));
  }

  Future<void> setGivenCheerThisWeek(
    String participantId,
    String? reactionKey, [
    DateTime? now,
  ]) async {
    final week = _weekKey(now);
    final key = _scopedKey('league_cheer_${week}_$participantId');
    if (reactionKey == null || reactionKey.isEmpty) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, reactionKey);
    }
  }

  int getCheerCountForParticipant(LeagueParticipant p, [DateTime? now]) {
    final week = _weekKey(now);
    final base = p.isBot
        ? (('${week}_${p.id}'.hashCode.abs() % 5) + (p.hasCompletedExam ? 2 : 0))
        : (p.hasCompletedExam ? 2 : 1);
    final myCheer = getGivenCheerThisWeek(p.id, now);
    return base + (myCheer != null ? 1 : 0);
  }

  bool hasCompletedExamThisWeek([DateTime? now]) {
    if (_isLoggedOutLocked) return false;
    return _prefs.getString(_scopedKey(_keyExamDoneWeek)) == _weekKey(now);
  }

  int getExamScoreThisWeek([DateTime? now]) {
    if (_isLoggedOutLocked) return 0;
    final week = _weekKey(now);
    if (!hasCompletedExamThisWeek(now)) return 0;
    return (_prefs.getInt(_scopedKey('league_exam_score_$week')) ?? 0).clamp(
      0,
      2000,
    );
  }

  List<Map<String, dynamic>> getExamDetailsThisWeek([DateTime? now]) {
    if (_isLoggedOutLocked) return [];
    final week = _weekKey(now);
    final raw = _prefs.getString(_scopedKey('league_exam_details_$week'));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  List<LeagueExamQuestion> getSavedExamQuestions([DateTime? now]) {
    if (_isLoggedOutLocked) return [];
    final week = _weekKey(now);
    final raw = _prefs.getString(_scopedKey('league_exam_questions_$week'));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => LeagueExamQuestion.fromJson(Map<String, dynamic>.from(e)))
            .where((q) => q.question.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveExamQuestions(
    List<LeagueExamQuestion> questions, [
    DateTime? now,
  ]) async {
    if (_isLoggedOutLocked) return;
    final week = _weekKey(now);
    await _prefs.setString(
      _scopedKey('league_exam_questions_$week'),
      jsonEncode(questions.map((q) => q.toJson()).toList()),
    );
    await _prefs.remove(_scopedKey('league_candidate_cards_$week'));
    unawaited(pushLeagueStateToCloud(now));
  }

  ({int currentIndex, int secondsLeft, List<String> answers})?
      getSavedExamProgress([DateTime? now]) {
    if (_isLoggedOutLocked) return null;
    final week = _weekKey(now);
    final raw = _prefs.getString(_scopedKey('league_exam_state_$week'));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final idx = (decoded['currentIndex'] as num?)?.toInt() ?? 0;
        final sec = (decoded['secondsLeft'] as num?)?.toInt() ?? 60;
        final rawAnswers = decoded['answers'];
        final answers = rawAnswers is List
            ? rawAnswers.map((e) => e.toString()).toList()
            : <String>[];
        return (
          currentIndex: idx.clamp(0, 100),
          secondsLeft: sec.clamp(1, 60),
          answers: answers,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveExamProgress({
    required int currentIndex,
    required int secondsLeft,
    required List<String> answers,
    DateTime? now,
  }) async {
    if (_isLoggedOutLocked) return;
    final week = _weekKey(now);
    await _prefs.setString(
      _scopedKey('league_exam_state_$week'),
      jsonEncode({
        'currentIndex': currentIndex,
        'secondsLeft': secondsLeft,
        'answers': answers,
      }),
    );
    unawaited(pushLeagueStateToCloud(now));
  }

  Future<void> clearExamProgress([DateTime? now]) async {
    final week = _weekKey(now);
    await _prefs.remove(_scopedKey('league_exam_state_$week'));
  }

  bool consumeRecentEvaluationFlag([DateTime? now]) {
    if (_isLoggedOutLocked) return false;
    final week = _weekKey(now);
    final key = _scopedKey('league_recent_eval_$week');
    final val = _prefs.getBool(key) ?? false;
    if (val) {
      unawaited(_prefs.remove(key));
    }
    return val;
  }

  Future<void> saveExamScoreThisWeek(
    int score,
    List<Map<String, dynamic>> reviewDetails, [
    DateTime? now,
  ]) async {
    if (_isLoggedOutLocked) return;
    final week = _weekKey(now);
    await _prefs.setString(_scopedKey(_keyJoinedWeek), week);
    await _prefs.setString(_scopedKey(_keyExamDoneWeek), week);
    await _prefs.setInt(
      _scopedKey('league_exam_score_$week'),
      score.clamp(0, 2000),
    );
    await _prefs.setString(
      _scopedKey('league_exam_details_$week'),
      jsonEncode(reviewDetails),
    );
    await clearExamProgress(now);
    await _prefs.remove(_scopedKey('league_exam_questions_$week'));
    await _prefs.remove(_scopedKey('league_candidate_cards_$week'));
    await _prefs.setBool(_scopedKey('league_recent_eval_$week'), true);
    unawaited(pushLeagueStateToCloud(now));
  }

  List<Map<String, String>> getSavedCandidateCardsSnapshot([DateTime? now]) {
    if (_isLoggedOutLocked) return [];
    final week = _weekKey(now);
    final raw = _prefs.getString(_scopedKey('league_candidate_cards_$week'));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (e) => e.map((k, v) => MapEntry(k.toString(), v.toString())),
            )
            .where(
              (m) =>
                  (m['front'] ?? '').trim().isNotEmpty &&
                  (m['back'] ?? '').trim().isNotEmpty,
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveCandidateCardsSnapshot(
    List<Map<String, String>> cards, [
    DateTime? now,
  ]) async {
    if (_isLoggedOutLocked || cards.isEmpty) return;
    final week = _weekKey(now);
    await _prefs.setString(
      _scopedKey('league_candidate_cards_$week'),
      jsonEncode(cards),
    );
  }

  Future<Map<String, dynamic>?> _defaultFetchLeagueDoc(
    String uid,
    String week,
  ) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('league_weeks')
          .doc(week)
          .get()
          .timeout(const Duration(seconds: 6));
      return snap.data();
    } catch (_) {
      return null;
    }
  }

  Future<void> _defaultSaveLeagueDoc(
    String uid,
    String week,
    Map<String, dynamic> data,
  ) async {
    try {
      final sanitized = Map<String, dynamic>.from(data);
      if (sanitized['examCompleted'] == true) {
        for (final field in const [
          'examQuestionsJson',
          'examStateJson',
          'candidateCardsJson',
          'examDetailsJson',
        ]) {
          final val = sanitized[field];
          if (val is String && val.isEmpty) {
            sanitized[field] = FieldValue.delete();
          }
        }
      }
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('league_weeks')
          .doc(week)
          .set(sanitized, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  /// Backs up current user's weekly league registration, scores, and exam snapshot to Cloud Firestore.
  Future<void> pushLeagueStateToCloud([DateTime? now]) async {
    final uid = activeUid;
    if (uid == null || !isJoinedThisWeek(now)) return;
    final week = _weekKey(now);
    final examCompleted = hasCompletedExamThisWeek(now);
    final payload = <String, dynamic>{
      'weekKey': week,
      'joined': true,
      'prepPoints': _settingsRepo.getWeeklyPrepPoints(now),
      'examCompleted': examCompleted,
      'examScore': getExamScoreThisWeek(now),
      'examDetailsJson': examCompleted
          ? ''
          : (_prefs.getString(_scopedKey('league_exam_details_$week')) ?? ''),
      'examQuestionsJson': examCompleted
          ? ''
          : (_prefs.getString(_scopedKey('league_exam_questions_$week')) ?? ''),
      'examStateJson': examCompleted
          ? ''
          : (_prefs.getString(_scopedKey('league_exam_state_$week')) ?? ''),
      'candidateCardsJson': examCompleted
          ? ''
          : (_prefs.getString(_scopedKey('league_candidate_cards_$week')) ??
                ''),
      'profileName': _settingsRepo.getProfileDisplayName(),
      'profileBio': _settingsRepo.getProfileBio(),
      'avatarIndex': _settingsRepo.getProfileAvatarIndex(),
      'countryCode': _settingsRepo.getProfileCountryCode(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
    final writer = _cloudSaveLeagueDoc ?? _defaultSaveLeagueDoc;
    await writer(uid, week, payload);
  }

  /// Restores the active user's weekly league state from Cloud Firestore (e.g. after clearing app data).
  Future<void> syncLeagueStateFromCloud([DateTime? now]) async {
    final uid = activeUid;
    if (uid == null) return;
    final week = _weekKey(now);
    final fetcher = _cloudFetchLeagueDoc ?? _defaultFetchLeagueDoc;
    final data = await fetcher(uid, week);

    if (data != null && data['joined'] == true) {
      await _prefs.setString(_scopedKey(_keyJoinedWeek), week);

      final cloudPrep = (data['prepPoints'] as num?)?.toInt() ?? 0;
      final localPrep = _settingsRepo.getWeeklyPrepPoints(now);
      if (cloudPrep > localPrep) {
        await _settingsRepo.setWeeklyPrepPointsFromCloud(cloudPrep, now);
      }

      final cloudExamDone = data['examCompleted'] == true;
      final localExamDone = hasCompletedExamThisWeek(now);
      if (cloudExamDone) {
        final cloudScore = ((data['examScore'] as num?)?.toInt() ?? 0).clamp(
          0,
          2000,
        );
        if (!localExamDone) {
          await _prefs.setString(_scopedKey(_keyExamDoneWeek), week);
          await _prefs.setInt(
            _scopedKey('league_exam_score_$week'),
            cloudScore,
          );
        } else if (cloudScore > getExamScoreThisWeek(now)) {
          await _prefs.setInt(
            _scopedKey('league_exam_score_$week'),
            cloudScore,
          );
        }
        final detailsJson = data['examDetailsJson'] as String? ?? '';
        if (detailsJson.isNotEmpty &&
            (_prefs.getString(_scopedKey('league_exam_details_$week')) ?? '')
                .isEmpty) {
          await _prefs.setString(
            _scopedKey('league_exam_details_$week'),
            detailsJson,
          );
        }
        await clearExamProgress(now);
      }

      final questionsJson = data['examQuestionsJson'] as String? ?? '';
      if (questionsJson.isNotEmpty && getSavedExamQuestions(now).isEmpty) {
        await _prefs.setString(
          _scopedKey('league_exam_questions_$week'),
          questionsJson,
        );
      }

      final stateJson = data['examStateJson'] as String? ?? '';
      if (stateJson.isNotEmpty &&
          !hasCompletedExamThisWeek(now) &&
          getSavedExamProgress(now) == null) {
        await _prefs.setString(
          _scopedKey('league_exam_state_$week'),
          stateJson,
        );
      }

      final candidateCardsJson = data['candidateCardsJson'] as String? ?? '';
      if (candidateCardsJson.isNotEmpty &&
          getSavedCandidateCardsSnapshot(now).isEmpty) {
        await _prefs.setString(
          _scopedKey('league_candidate_cards_$week'),
          candidateCardsJson,
        );
      }

      await _settingsRepo.restoreProfileFromCloud(
        name: data['profileName'] as String?,
        bio: data['profileBio'] as String?,
        avatarIndex: (data['avatarIndex'] as num?)?.toInt(),
        countryCode: data['countryCode'] as String?,
      );

      final localAhead =
          localPrep > cloudPrep || (localExamDone && !cloudExamDone);
      if (localAhead) {
        await pushLeagueStateToCloud(now);
      }
    } else if (isJoinedThisWeek(now)) {
      await pushLeagueStateToCloud(now);
    }
  }

  String getTierNameForXp(int availableXp) {
    if (availableXp >= 3000) return 'Berlian';
    if (availableXp >= 1500) return 'Emas';
    if (availableXp >= 500) return 'Perak';
    return 'Perunggu';
  }

  static String localizedTierName(String tierName, AppLocalizations l10n) {
    switch (tierName) {
      case 'Berlian':
        return l10n.tr('ls_tier_diamond');
      case 'Emas':
        return l10n.tr('ls_tier_gold');
      case 'Perak':
        return l10n.tr('ls_tier_silver');
      case 'Perunggu':
        return l10n.tr('ls_tier_bronze');
      case 'Safir':
        return l10n.tr('ls_tier_sapphire');
      case 'Rubi':
        return l10n.tr('ls_tier_ruby');
      case 'Zamrud':
        return l10n.tr('ls_tier_emerald');
      default:
        return tierName;
    }
  }

  static String localizedBotBio(LeagueParticipant p, AppLocalizations l10n) {
    if (p.isBot && p.profession != null && p.bio.trim().isNotEmpty) {
      return p.bio;
    }
    if (p.isBot && p.avatarIndex >= 0 && p.avatarIndex < 12) {
      return l10n.tr('ls_bot_bio_${p.avatarIndex}');
    }
    if (p.bio == 'Belajar konsisten setiap hari di Recall.') {
      return l10n.tr('ls_default_profile_bio');
    }
    return p.bio;
  }

  /// Collects up to [targetCount] valid study cards distributed evenly round-robin across all non-archived decks.
  Future<List<Map<String, String>>> getProportionalCandidateCards({
    int targetCount = 20,
    DateTime? now,
  }) async {
    final allDecks = await _db.select(_db.decks).get();
    final activeDecksById = {
      for (final d in allDecks)
        if (!d.isArchived) d.id: d,
    };

    // Map subdecks to their root deck name for balanced subject grouping.
    String resolveGroupDeckId(DeckEntry deck) {
      var cursor = deck;
      var safety = 0;
      while (cursor.parentId != null &&
          activeDecksById.containsKey(cursor.parentId) &&
          safety < 6) {
        cursor = activeDecksById[cursor.parentId!]!;
        safety++;
      }
      return cursor.id;
    }

    final selected = <Map<String, String>>[];
    if (activeDecksById.isNotEmpty) {
      final saturdayStart = _saturdayStartOfCurrentWeek(now);
      final allReviews = await _db.select(_db.reviewLogs).get();
      final reviewedCardIds = {for (final r in allReviews) r.flashcardId};
      final allCards = await _db.select(_db.flashcards).get();
      final tierBuckets = <String, List<List<Map<String, String>>>>{};
      final seed = _weekKey(now).hashCode;

      for (final card in allCards) {
        if (card.isArchived || card.isSuspended) continue;
        // Exclude brand-new Saturday/Sunday cards so exam covers prior-week study.
        if (!card.createdAt.isBefore(saturdayStart)) continue;
        final isReviewed =
            card.repetitionCount > 0 ||
            card.lastReviewAt != null ||
            reviewedCardIds.contains(card.id);
        if (!isReviewed) continue;

        final deck = activeDecksById[card.deckId];
        if (deck == null) continue;
        if (SettingsRepository.isPersonalOrTrivialCard(card.front, card.back)) {
          continue;
        }

        final rootId = resolveGroupDeckId(deck);
        final rootDeck = activeDecksById[rootId] ?? deck;
        final tiers = tierBuckets.putIfAbsent(rootId, () => [[], [], []]);
        final tierIdx = (card.repetitionCount >= 4 || card.intervalDays >= 7)
            ? 0
            : (card.repetitionCount >= 2 ? 1 : 2);
        tiers[tierIdx].add({
          'cardId': card.id,
          'deckId': rootId,
          'deckName': rootDeck.name,
          'front': card.front.trim(),
          'back': card.back.trim(),
        });
      }

      if (tierBuckets.isNotEmpty) {
        final deckIds = tierBuckets.keys.toList()..sort();
        final buckets = <String, List<Map<String, String>>>{};
        for (var i = 0; i < deckIds.length; i++) {
          final id = deckIds[i];
          final tiers = tierBuckets[id]!;
          for (var t = 0; t < tiers.length; t++) {
            tiers[t].sort(
              (a, b) => (a['cardId'] ?? '').compareTo(b['cardId'] ?? ''),
            );
            tiers[t].shuffle(Random(seed + i * 31 + t * 7));
          }
          // Interleave frequent, medium, and rarely reviewed cards per deck.
          final interleaved = <Map<String, String>>[];
          final tierIdx = [0, 0, 0];
          while (true) {
            var added = false;
            for (var t = 0; t < tiers.length; t++) {
              if (tierIdx[t] < tiers[t].length) {
                interleaved.add(tiers[t][tierIdx[t]++]);
                added = true;
              }
            }
            if (!added) break;
          }
          buckets[id] = interleaved;
        }

        final bucketIndexes = {for (final id in deckIds) id: 0};

        while (selected.length < targetCount) {
          bool addedInRound = false;
          for (final id in deckIds) {
            if (selected.length >= targetCount) break;
            final list = buckets[id]!;
            final idx = bucketIndexes[id]!;
            if (idx < list.length) {
              selected.add(list[idx]);
              bucketIndexes[id] = idx + 1;
              addedInRound = true;
            }
          }
          if (!addedInRound) break;
        }
      }
    }

    if (selected.length >= minEligibleCards) {
      if (!hasCompletedExamThisWeek(now) &&
          getSavedExamQuestions(now).isEmpty) {
        await saveCandidateCardsSnapshot(
          selected.take(examQuestionCount).toList(),
          now,
        );
      }
      return selected;
    }

    final snapshot = getSavedCandidateCardsSnapshot(now);
    if (snapshot.isNotEmpty && snapshot.length >= selected.length) {
      return snapshot.take(targetCount).toList();
    }

    return selected;
  }

  Future<({int eligibleCardCount, int eligibleDeckCount, List<String> deckNames})>
      getMaterialReadiness([DateTime? now]) async {
    final cards = await getProportionalCandidateCards(
      targetCount: 500,
      now: now,
    );
    final deckNames = <String>{};
    for (final c in cards) {
      final name = (c['deckName'] ?? '').trim();
      if (name.isNotEmpty) deckNames.add(name);
    }
    final sortedNames = deckNames.toList()..sort();
    return (
      eligibleCardCount: cards.length,
      eligibleDeckCount: sortedNames.length,
      deckNames: sortedNames,
    );
  }

  Future<List<LeagueParticipant>> getWeeklyStandings({
    DateTime? now,
    List<LeagueParticipant> extraHumanParticipants = const [],
  }) async {
    final dt = now ?? DateTime.now();
    final week = _weekKey(dt);
    final phase = getCurrentPhase(dt);
    final rng = Random(week.hashCode ^ 0x5EED);

    final availableXp = await _settingsRepo.getAvailableXp();
    final allCards = await _db.select(_db.flashcards).get();
    final userMastered =
        allCards.where((c) => !c.isArchived && c.intervalDays >= 7).length;
    final userReviews = await _db.select(_db.reviewLogs).get();
    final userStreak = _computeApproximateRecentStreak(userReviews, dt);

    final userJoined = isJoinedThisWeek(dt);
    final userPrep = userJoined ? _settingsRepo.getWeeklyPrepPoints(dt) : 0;
    final userExamDone = userJoined && hasCompletedExamThisWeek(dt);
    final userExam = userExamDone ? getExamScoreThisWeek(dt) : 0;
    final userTier = getTierNameForXp(availableXp);

    final humanParticipants = <LeagueParticipant>[
      if (userJoined)
        LeagueParticipant(
          id: 'current_user',
          name: _settingsRepo.getProfileDisplayName(),
          bio: _settingsRepo.getProfileBio(),
          avatarIndex: _settingsRepo.getProfileAvatarIndex(),
          tierName: userTier,
          streakDays: userStreak,
          masteredCards: userMastered,
          prepPoints: userPrep,
          examPoints: userExam,
          isCurrentUser: true,
          isBot: false,
          hasCompletedExam: userExamDone,
          countryCode: _settingsRepo.getProfileCountryCode(),
        ),
      ...extraHumanParticipants,
    ];

    final botCount =
        (groupCapacity - humanParticipants.length).clamp(0, groupCapacity);
    final languageCode = _settingsRepo.getLanguage();
    final cachedAiBots = _loadCachedAiBots(week, languageCode);
    final fallbackBots = LeagueBotFallbackPool.generate(
      count: botCount,
      rng: rng,
    );

    final topHumanScore = humanParticipants.isEmpty
        ? 0
        : humanParticipants
            .map((p) => p.totalScore)
            .reduce((a, b) => a > b ? a : b);

    // Progression ratio inside the week so bot scores climb naturally day by day.
    final prepProgress = (dt.weekday.clamp(1, 5) / 5.0);
    final examFactor = phase == LeaguePhase.registrationAndPrep
        ? 0.0
        : (phase == LeaguePhase.examOpen && dt.weekday == DateTime.saturday
            ? (dt.hour >= 18 ? 0.85 : 0.65)
            : 1.0);

    final l10n = AppLocalizations.forCode(languageCode);
    final participants = <LeagueParticipant>[...humanParticipants];

    for (var i = 0; i < botCount; i++) {
      final basePrepTarget = 140 + rng.nextInt(340);
      final botPrep = (basePrepTarget * prepProgress).round().clamp(30, 480);

      // ~80% of bots complete exam once weekend phase opens.
      final botHasCompletedExam =
          phase != LeaguePhase.registrationAndPrep && rng.nextDouble() < 0.80;
      var botExam = 0;
      if (botHasCompletedExam) {
        final rawExam = 650 + rng.nextInt(580);
        botExam = (rawExam * examFactor).round();
        // Adaptive Bot Ceiling:
        // If a real participant scores >= 1200, cap all bots below (topHumanScore - 35)
        // so real top performers win rank #1. Otherwise keep bots in 750–1250 range
        // so very low scores (e.g. 500) cannot win rank #1 for free.
        final totalCeiling = topHumanScore >= fairChampionThreshold
            ? (topHumanScore - 35)
            : 1250;
        final maxAllowedExam = (totalCeiling - botPrep).clamp(0, 2000);
        if (botExam > maxAllowedExam) {
          botExam = maxAllowedExam;
        }
      }

      final botIdentity = i < cachedAiBots.length
          ? cachedAiBots[i]
          : fallbackBots[i];
      final safeAvatarIdx = botIdentity.avatarIndex.clamp(
        0,
        ProfilePersonas.maxIndex,
      );
      final botBio = botIdentity.bio.isNotEmpty
          ? botIdentity.bio
          : l10n.tr('ls_bot_bio_$safeAvatarIdx');
      participants.add(
        LeagueParticipant(
          id: 'bot_${week}_$i',
          name: botIdentity.name,
          bio: botBio,
          avatarIndex: safeAvatarIdx,
          tierName: userTier,
          streakDays: 2 + rng.nextInt(25),
          masteredCards: 35 + rng.nextInt(380),
          prepPoints: botPrep,
          examPoints: botExam,
          isCurrentUser: false,
          isBot: true,
          hasCompletedExam: botHasCompletedExam,
          countryCode: botIdentity.countryCode,
          profession: botIdentity.profession.isNotEmpty
              ? botIdentity.profession
              : null,
        ),
      );
    }

    if (phase == LeaguePhase.resultsAnnounced) {
      participants.sort((a, b) {
        final scoreCmp = b.totalScore.compareTo(a.totalScore);
        if (scoreCmp != 0) return scoreCmp;
        if (a.isCurrentUser != b.isCurrentUser) {
          return a.isCurrentUser ? -1 : 1;
        }
        return b.masteredCards.compareTo(a.masteredCards);
      });
    } else {
      // Sebelum Minggu 16:00, urutan peserta diacak agar peringkat tidak bisa ditebak.
      final shuffleRng = Random('mystery_order_$week'.hashCode);
      participants.shuffle(shuffleRng);
    }

    return participants;
  }

  int _computeApproximateRecentStreak(
    List<ReviewLogEntry> reviews,
    DateTime now,
  ) {
    final dates = <String>{};
    for (final r in reviews) {
      final d = r.reviewedAt.toLocal();
      dates.add(
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      );
    }
    var streak = 0;
    var cursor = DateTime(now.year, now.month, now.day);
    final todayKey =
        '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}-${cursor.day.toString().padLeft(2, '0')}';
    if (!dates.contains(todayKey)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (true) {
      final key =
          '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}-${cursor.day.toString().padLeft(2, '0')}';
      if (!dates.contains(key)) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static String _aiBotsCacheKey(String weekKey, String languageCode) =>
      'league_ai_bots_${weekKey}_$languageCode';

  List<LeagueBotProfile> _loadCachedAiBots(
    String weekKey,
    String languageCode,
  ) {
    try {
      final raw = _prefs.getString(_aiBotsCacheKey(weekKey, languageCode));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => LeagueBotProfile.fromJson(Map<String, dynamic>.from(m)))
          .where((b) => b.name.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Generates & caches AI-crafted weekly league bots once per week & language.
  /// Returns true if new bots were fetched and cached.
  Future<bool> ensureAiWeeklyBotsCached({
    DateTime? now,
    String? authToken,
  }) async {
    final dt = now ?? DateTime.now();
    final week = _weekKey(dt);
    final languageCode = _settingsRepo.getLanguage();
    final existing = _loadCachedAiBots(week, languageCode);
    if (existing.length >= 15) return false;

    final generated = await GroqService.generateWeeklyLeagueBots(
      weekKey: week,
      allowedCountryCodes: CountryFlags.all.map((c) => c.code).toList(),
      count: groupCapacity,
      languageCode: languageCode,
      authToken: authToken,
    );
    if (generated.length < 10) return false;

    await _prefs.setString(
      _aiBotsCacheKey(week, languageCode),
      jsonEncode(generated),
    );
    return true;
  }

  /// Sends once-per-week notifications & Inbox letters when Saturday Exam opens or Sunday 16:00 results arrive.
  Future<void> checkAndDeliverLeagueNotifications([DateTime? now]) async {
    final dt = now ?? DateTime.now();
    final week = _weekKey(dt);
    final phase = getCurrentPhase(dt);
    final l10n = AppLocalizations.forCode(_settingsRepo.getLanguage());

    if (phase == LeaguePhase.examOpen) {
      final key = 'league_open_notified_$week';
      if (_prefs.getBool(key) != true) {
        await _prefs.setBool(key, true);
        await _inboxRepo.addMessage(
          InboxMessage(
            id: 'league_open_$week',
            title: l10n.tr('ls_notif_league_open_inbox_title', {'week': week}),
            sender: l10n.tr('ls_inbox_sender_league'),
            category: 'league',
            body: l10n.tr('ls_notif_league_open_inbox_body'),
            createdAt: dt,
            meta: {'week': week},
          ),
        );
        await NotificationService.instance.showLeagueNotification(
          title: l10n.tr('ls_notif_league_open_push_title'),
          body: l10n.tr('ls_notif_league_open_push_body'),
          languageCode: l10n.languageCode,
        );
      }
    } else if (phase == LeaguePhase.resultsAnnounced) {
      final key = _scopedKey('league_result_notified_$week');
      if (_prefs.getBool(key) != true && isJoinedThisWeek(dt)) {
        await _prefs.setBool(key, true);
        final standings = await getWeeklyStandings(now: dt);
        final rankIndex = standings.indexWhere((p) => p.isCurrentUser);
        final rank = rankIndex == -1 ? 20 : rankIndex + 1;
        final myScore =
            rankIndex == -1 ? 0 : standings[rankIndex].totalScore;

        final rewardXp = rank <= 3 ? 250 : (rank <= 10 ? 150 : 75);
        final rewardFreezes = rank <= 3 ? 1 : 0;

        await _inboxRepo.addMessage(
          InboxMessage(
            id: 'league_result_$week',
            title: l10n.tr('ls_notif_league_result_inbox_title', {
              'rank': rank,
            }),
            sender: l10n.tr('ls_inbox_sender_league'),
            category: 'league',
            body: l10n.tr('ls_notif_league_result_inbox_body', {
              'week': week,
              'rank': rank,
              'total': standings.length,
              'score': myScore,
            }),
            createdAt: dt,
            rewardXp: rewardXp,
            rewardFreezes: rewardFreezes,
            meta: {
              'week': week,
              'rank': '$rank',
              'total': '${standings.length}',
              'score': '$myScore',
            },
          ),
        );
        await NotificationService.instance.showLeagueNotification(
          title: l10n.tr('ls_notif_league_result_push_title'),
          body: l10n.tr('ls_notif_league_result_push_body', {'rank': rank}),
          languageCode: l10n.languageCode,
        );
      }
    }
  }
}

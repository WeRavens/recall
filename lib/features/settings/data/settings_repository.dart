import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/localization/country_flags.dart';
import 'package:recall/core/services/security_integrity_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
  final AppDatabase _db;
  final SharedPreferences _prefs;
  final String? Function()? _uidProvider;
  final String? Function()? _defaultDisplayNameProvider;
  final Locale? Function()? _deviceLocaleProvider;
  final Future<void> Function(String uid, String date, int used, int bonus)?
      _onAiQuotaChanged;

  static const _keyTheme = 'theme_mode';
  static const _keyPalette = 'theme_palette';
  static const _keyLang = 'language_code';
  static const _keyOnboarding = 'onboarding_completed';
  static const _keyInteractiveTutorialCompleted =
      'interactive_tutorial_completed';
  static const _keyPendingInteractiveTour = 'pending_interactive_tour';

  SettingsRepository(
    this._db,
    this._prefs, {
    this._uidProvider,
    this._defaultDisplayNameProvider,
    this._deviceLocaleProvider,
    this._onAiQuotaChanged,
  });

  /// Active account UID if signed in, otherwise null.
  String? get activeUid {
    final uid = _uidProvider?.call()?.trim();
    if (uid == null || uid.isEmpty) return null;
    return uid;
  }

  String _scopedKey(String baseKey) {
    final uid = activeUid;
    return uid == null ? baseKey : '${baseKey}_$uid';
  }

  String getThemePalette() {
    return 'nature';
  }

  Future<void> setThemePalette() async {
    await _prefs.setString(_keyPalette, 'nature');
  }

  AppVisualTheme getVisualTheme() {
    final val = _prefs.getString(_keyTheme);
    if (val == 'twilight') {
      return AppVisualTheme.twilight;
    }
    if (val == 'dark') {
      return AppVisualTheme.dark;
    }
    if (val == 'auto_time') {
      return AppVisualTheme.autoTime;
    }
    if (val == 'system') {
      return AppVisualTheme.system;
    }
    if (val == 'light') {
      return AppVisualTheme.light;
    }
    return AppVisualTheme.autoTime;
  }

  Future<void> setVisualTheme(AppVisualTheme theme) async {
    final str = switch (theme) {
      AppVisualTheme.light => 'light',
      AppVisualTheme.twilight => 'twilight',
      AppVisualTheme.dark => 'dark',
      AppVisualTheme.autoTime => 'auto_time',
      AppVisualTheme.system => 'system',
    };
    AppColors.applyVisualTheme(theme);
    await _prefs.setString(_keyTheme, str);
  }

  ThemeMode getThemeMode({DateTime? now}) {
    final visual = getVisualTheme();
    AppColors.applyVisualTheme(visual, now: now);
    return AppColors.toFlutterThemeMode(visual, now: now);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final visual = switch (mode) {
      ThemeMode.light => AppVisualTheme.light,
      ThemeMode.dark => AppVisualTheme.dark,
      ThemeMode.system => AppVisualTheme.system,
    };
    await setVisualTheme(visual);
  }

  String getLanguage() {
    if (_prefs.containsKey(_keyLang)) {
      return AppLocalizations.normalizeCode(_prefs.getString(_keyLang));
    }
    final deviceLocale = _deviceLocaleProvider?.call();
    if (deviceLocale != null) {
      return AppLocalizations.inferLanguageFromLocale(deviceLocale);
    }
    return 'id';
  }

  Future<void> setLanguage(String lang) async {
    await _prefs.setString(_keyLang, AppLocalizations.normalizeCode(lang));
  }

  bool isOnboardingCompleted() {
    return _prefs.getBool(_keyOnboarding) ?? false;
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    await _prefs.setBool(_keyOnboarding, completed);
  }

  bool isInteractiveTutorialCompleted() {
    return _prefs.getBool(_keyInteractiveTutorialCompleted) ?? false;
  }

  Future<void> setInteractiveTutorialCompleted(bool completed) async {
    await _prefs.setBool(_keyInteractiveTutorialCompleted, completed);
  }

  bool isPendingInteractiveTour() {
    return _prefs.getBool(_keyPendingInteractiveTour) ?? false;
  }

  Future<void> setPendingInteractiveTour(bool pending) async {
    await _prefs.setBool(_keyPendingInteractiveTour, pending);
  }

  static const _keyAlgorithm = 'srs_algorithm';
  static const _keyReminderEnabled = 'reminder_enabled';
  static const _keyReminderTime = 'reminder_time';
  static const _keyDailyGoal = 'daily_review_goal';
  static const _keyAutoTts = 'auto_tts_on_flip';
  static const _keyStreakFreezes = 'streak_freezes_count';
  static const _keyFrozenDates = 'streak_frozen_dates';
  static const _keyAiQuotaDate = 'ai_quota_date';
  static const _keyAiQuotaUsed = 'ai_quota_used_today';
  static const _keyAiQuotaSig = 'ai_quota_sig';
  static const _keyAiBonusDate = 'ai_bonus_date';
  static const _keyAiBonusAmount = 'ai_bonus_amount';
  static const _keyAiBonusSig = 'ai_bonus_sig';
  static const _keyBonusXp = 'user_bonus_xp';
  static const _keySpentXp = 'user_spent_xp';
  static const _keyWalletSig = 'user_wallet_sig';
  static const _keyProfileName = 'user_profile_display_name';
  static const _keyProfileBio = 'user_profile_bio';
  static const _keyProfileAvatar = 'user_profile_avatar_idx';
  static const _keyProfileCountry = 'user_profile_country_code';
  static const _keyWeeklyPrepWeek = 'league_prep_week_key';
  static const _keyWeeklyPrepPoints = 'league_prep_points';
  static const _keyDailyCramDate = 'league_cram_date';
  static const _keyDailyCramPoints = 'league_cram_points_today';
  static const _keyDeletedDeckTombstones = 'cloud_deleted_deck_tombstones';
  static const _keyDeletedCardTombstones = 'cloud_deleted_card_tombstones';
  static const int _maxTombstoneEntries = 2000;

  static const int freeDailyAiQuota = 5;
  static const int proDailyAiQuota = 50;
  static const int rewardedAdAiQuotaBonus = 5;
  static const int maxRewardedAiBonusPerDay = 10;
  static const int maxFreeDailyAiQuota =
      freeDailyAiQuota + maxRewardedAiBonusPerDay;
  static const int maxStreakFreezes = 5;
  static const int streakFreezeXpCost = 500;
  static const int maxWeeklyPrepPoints = 500;
  static const int maxDailyCramLeaguePoints = 150;

  static final RegExp _cjkOrMathRegex = RegExp(
    r'[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uac00-\ud7af∑∫√πΔ]',
  );

  static String _normalizeCardText(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'''[\*\_`~\{\}\[\]\(\)\.,!?\-:;"']'''), ' ')
        .trim()
        .toLowerCase();
    return cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Silently detects low-effort or spammy cards so they yield 0 XP/league points.
  static bool isLowEffortCard(String front, String back) {
    final normFront = _normalizeCardText(front);
    final normBack = _normalizeCardText(back);
    if (normFront.isEmpty || normBack.isEmpty) return true;
    if (normFront == normBack) return true;

    final hasRichSymbol =
        _cjkOrMathRegex.hasMatch(front) || _cjkOrMathRegex.hasMatch(back);
    if (!hasRichSymbol && (normFront.length < 3 || normBack.length < 3)) {
      return true;
    }

    final repeatRegex = RegExp(r'^([a-z0-9])\1{2,}$');
    if (repeatRegex.hasMatch(normFront) || repeatRegex.hasMatch(normBack)) {
      return true;
    }

    final trivialPlaceholderRegex = RegExp(
      r'^(yes|no|ya|tidak|ok|oke|tes|test|asdf|qwer|zxcv|123|1234|abc|abcd)$',
    );
    if (trivialPlaceholderRegex.hasMatch(normFront) ||
        trivialPlaceholderRegex.hasMatch(normBack)) {
      return true;
    }
    return false;
  }

  /// Filters out low-effort and personal household notes from League AI exams.
  static bool isPersonalOrTrivialCard(String front, String back) {
    if (isLowEffortCard(front, back)) return true;
    final combined = '${front.toLowerCase()} ${back.toLowerCase()}';
    final personalNoteRegex = RegExp(
      r'(kunci\s+kamar|bawah\s+karpet|letak\s+kunci|taruh\s+dimana|password\s+wifi|pin\s+atm|daftar\s+belanja|nomor\s+hp|no\s+hp|tempat\s+menyimpan)',
    );
    return personalNoteRegex.hasMatch(combined);
  }

  static String isoWeekKey([DateTime? now]) {
    final local = now ?? DateTime.now();
    final dateOnly = DateTime(local.year, local.month, local.day);
    final thursday = dateOnly.add(
      Duration(days: DateTime.thursday - dateOnly.weekday),
    );
    final firstJan = DateTime(thursday.year, 1, 1);
    final dayOfYear = thursday.difference(firstJan).inDays + 1;
    final weekNum = ((dayOfYear - 1) ~/ 7) + 1;
    return '${thursday.year}-W${weekNum.toString().padLeft(2, '0')}';
  }

  static int xpForRating(int rating) {
    if (rating == 3) return 20; // Easy
    if (rating == 2) return 15; // Good
    if (rating == 1) return 10; // Hard
    return 5; // Again
  }

  static String sanitizeApiKey(String raw) {
    var cleaned = raw.trim();
    cleaned = cleaned.replaceAll(RegExp(r'''^['"]+|['"]+$'''), '').trim();
    cleaned = cleaned.replaceFirst(RegExp(r'^bearer\s+', caseSensitive: false), '');
    cleaned = cleaned.replaceAll(RegExp(r'''[\s'"]'''), '');
    return cleaned;
  }

  String _todayDateKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  int getAiUsedToday([DateTime? now]) {
    final today = _todayDateKey(now);
    final storedDate = _prefs.getString(_scopedKey(_keyAiQuotaDate));
    if (storedDate != today) {
      return 0;
    }
    final rawUsed = _prefs.getInt(_scopedKey(_keyAiQuotaUsed)) ?? 0;
    final sig = _prefs.getString(_scopedKey(_keyAiQuotaSig));
    if (rawUsed > 0 || sig != null) {
      final valid = SecurityIntegrityService.verifyQuota(
        date: today,
        used: rawUsed,
        signature: sig,
      );
      if (!valid) {
        // Tampered SharedPreferences XML detected: lock local quota for today.
        return 999999;
      }
    }
    return rawUsed.clamp(0, 999999);
  }

  /// Returns the extra AI quota earned today via rewarded ads (0 if none or tampered).
  int getRewardedAiBonusToday([DateTime? now]) {
    final today = _todayDateKey(now);
    final storedDate = _prefs.getString(_scopedKey(_keyAiBonusDate));
    if (storedDate != today) {
      return 0;
    }
    final rawBonus = _prefs.getInt(_scopedKey(_keyAiBonusAmount)) ?? 0;
    if (rawBonus <= 0) return 0;
    final sig = _prefs.getString(_scopedKey(_keyAiBonusSig));
    final valid = SecurityIntegrityService.verifyRewardedAiBonus(
      date: today,
      bonus: rawBonus,
      signature: sig,
    );
    if (!valid) {
      return 0;
    }
    return rawBonus.clamp(0, maxRewardedAiBonusPerDay);
  }

  Future<void> _saveAiUsedToday(String today, int used) async {
    final safeUsed = used.clamp(0, 999999);
    await _prefs.setString(_scopedKey(_keyAiQuotaDate), today);
    await _prefs.setInt(_scopedKey(_keyAiQuotaUsed), safeUsed);
    await _prefs.setString(
      _scopedKey(_keyAiQuotaSig),
      SecurityIntegrityService.signQuota(date: today, used: safeUsed),
    );
  }

  Future<void> _saveRewardedAiBonusToday(String today, int bonus) async {
    final safeBonus = bonus.clamp(0, maxRewardedAiBonusPerDay);
    await _prefs.setString(_scopedKey(_keyAiBonusDate), today);
    await _prefs.setInt(_scopedKey(_keyAiBonusAmount), safeBonus);
    await _prefs.setString(
      _scopedKey(_keyAiBonusSig),
      SecurityIntegrityService.signRewardedAiBonus(
        date: today,
        bonus: safeBonus,
      ),
    );
  }

  Future<void> _notifyAiQuotaChanged(DateTime? now) async {
    final uid = activeUid;
    final callback = _onAiQuotaChanged;
    if (uid == null || callback == null) return;
    final used = getAiUsedToday(now);
    if (used >= 999999) return;
    final bonus = getRewardedAiBonusToday(now);
    await callback(uid, _todayDateKey(now), used, bonus);
  }

  /// Remaining rewarded-ad AI bonus quota that can still be earned today.
  int getRemainingRewardedAiBonusQuota([DateTime? now]) =>
      (maxRewardedAiBonusPerDay - getRewardedAiBonusToday(now))
          .clamp(0, maxRewardedAiBonusPerDay);

  /// Whether a free user can still earn rewarded-ad AI quota today (max 15 total).
  bool canClaimRewardedAiQuota([DateTime? now]) =>
      getRemainingRewardedAiBonusQuota(now) > 0;

  /// Grants extra AI quota for today after watching a rewarded ad.
  /// Capped so daily bonus never exceeds [maxRewardedAiBonusPerDay] (15 total).
  Future<int> grantRewardedAiQuota({
    int amount = rewardedAdAiQuotaBonus,
    DateTime? now,
  }) async {
    final safeAmount = amount.clamp(1, maxRewardedAiBonusPerDay);
    final today = _todayDateKey(now);
    final currentBonus = getRewardedAiBonusToday(now);
    if (currentBonus >= maxRewardedAiBonusPerDay) {
      return currentBonus;
    }
    final nextBonus =
        (currentBonus + safeAmount).clamp(0, maxRewardedAiBonusPerDay);
    await _saveRewardedAiBonusToday(today, nextBonus);
    await _notifyAiQuotaChanged(now);
    return nextBonus;
  }

  int getDailyAiLimit({required bool isPremium}) =>
      isPremium ? proDailyAiQuota : freeDailyAiQuota;

  int getEffectiveDailyAiLimit({required bool isPremium, DateTime? now}) =>
      getDailyAiLimit(isPremium: isPremium) + getRewardedAiBonusToday(now);

  int getRemainingAiQuota({required bool isPremium, DateTime? now}) {
    return (getEffectiveDailyAiLimit(isPremium: isPremium, now: now) -
            getAiUsedToday(now))
        .clamp(0, 999999);
  }

  bool canUseAi({required bool isPremium, DateTime? now}) {
    return getRemainingAiQuota(isPremium: isPremium, now: now) > 0;
  }

  Future<void> incrementAiUsage([DateTime? now]) async {
    final today = _todayDateKey(now);
    final used = getAiUsedToday(now);
    if (used >= 999999) return;
    final nextUsed = used + 1;
    await _saveAiUsedToday(today, nextUsed);
    await _notifyAiQuotaChanged(now);
  }

  /// Merges cloud AI usage & rewarded bonus for today with local state,
  /// preserving the higher values so clearing app data restores earned bonus
  /// and cannot reset daily usage.
  Future<({bool needsCloudPush, String date, int used, int bonus})>
      mergeCloudAiQuota({
    required String quotaDate,
    required int cloudUsed,
    required String bonusDate,
    required int cloudBonus,
    DateTime? now,
  }) async {
    final today = _todayDateKey(now);
    final localUsed = getAiUsedToday(now);
    final localBonus = getRewardedAiBonusToday(now);

    final effectiveCloudUsed = quotaDate == today ? cloudUsed.clamp(0, 999999) : 0;
    final effectiveCloudBonus =
        bonusDate == today ? cloudBonus.clamp(0, maxRewardedAiBonusPerDay) : 0;

    final int mergedUsed;
    if (localUsed >= 999999) {
      mergedUsed = localUsed;
    } else {
      mergedUsed =
          localUsed > effectiveCloudUsed ? localUsed : effectiveCloudUsed;
      if (mergedUsed > localUsed) {
        await _saveAiUsedToday(today, mergedUsed);
      }
    }

    final mergedBonus =
        localBonus > effectiveCloudBonus ? localBonus : effectiveCloudBonus;
    if (mergedBonus > localBonus) {
      await _saveRewardedAiBonusToday(today, mergedBonus);
    }

    final needsCloudPush = (localUsed < 999999 && localUsed > effectiveCloudUsed) ||
        localBonus > effectiveCloudBonus;
    return (
      needsCloudPush: needsCloudPush,
      date: today,
      used: mergedUsed >= 999999 ? effectiveCloudUsed : mergedUsed,
      bonus: mergedBonus,
    );
  }

  bool isAutoTtsEnabled() => _prefs.getBool(_keyAutoTts) ?? false;

  Future<void> setAutoTtsEnabled(bool enabled) async {
    await _prefs.setBool(_keyAutoTts, enabled);
  }

  bool _isWalletTampered() {
    final rawBonus = _prefs.getInt(_keyBonusXp) ?? 0;
    final rawSpent = _prefs.getInt(_keySpentXp) ?? 0;
    final rawFreezes =
        (_prefs.getInt(_keyStreakFreezes) ?? 2).clamp(0, maxStreakFreezes);
    final sig = _prefs.getString(_keyWalletSig);
    if (sig == null) {
      // Unsigned XML tampering check for legacy/fresh installs
      return rawBonus > 0 || rawSpent > 0 || rawFreezes > 2;
    }
    return !SecurityIntegrityService.verifyWalletState(
      bonusXp: rawBonus,
      spentXp: rawSpent,
      freezes: rawFreezes,
      signature: sig,
    );
  }

  Future<void> _saveWalletState({
    required int bonusXp,
    required int spentXp,
    required int freezes,
  }) async {
    final safeBonus = bonusXp.clamp(0, 999999999);
    final safeSpent = spentXp.clamp(0, 999999999);
    final safeFreezes = freezes.clamp(0, maxStreakFreezes);
    await _prefs.setInt(_keyBonusXp, safeBonus);
    await _prefs.setInt(_keySpentXp, safeSpent);
    await _prefs.setInt(_keyStreakFreezes, safeFreezes);
    await _prefs.setString(
      _keyWalletSig,
      SecurityIntegrityService.signWalletState(
        bonusXp: safeBonus,
        spentXp: safeSpent,
        freezes: safeFreezes,
      ),
    );
  }

  int getStreakFreezes() {
    final raw = (_prefs.getInt(_keyStreakFreezes) ?? 2).clamp(
      0,
      maxStreakFreezes,
    );
    if (_isWalletTampered()) {
      return raw.clamp(0, 2);
    }
    return raw;
  }

  Future<void> setStreakFreezes(int count) async {
    final safeBonus = getBonusXp();
    final safeSpent = getSpentXp();
    await _saveWalletState(
      bonusXp: safeBonus,
      spentXp: safeSpent,
      freezes: count.clamp(0, maxStreakFreezes),
    );
  }

  Future<bool> useStreakFreeze() async {
    final current = getStreakFreezes();
    if (current > 0) {
      await setStreakFreezes(current - 1);
      return true;
    }
    return false;
  }

  Set<String> getFrozenDates() {
    final list = _prefs.getStringList(_keyFrozenDates) ?? const <String>[];
    return list.toSet();
  }

  Future<void> addFrozenDate(String dateKey) async {
    final updated = getFrozenDates()..add(dateKey);
    final sorted = updated.toList()..sort();
    await _prefs.setStringList(_keyFrozenDates, sorted);
  }

  int getBonusXp() {
    if (_isWalletTampered()) return 0;
    return (_prefs.getInt(_keyBonusXp) ?? 0).clamp(0, 999999999);
  }

  int getSpentXp() {
    if (_isWalletTampered()) return 0;
    return (_prefs.getInt(_keySpentXp) ?? 0).clamp(0, 999999999);
  }

  Future<void> addBonusXp(int delta) async {
    final nextBonus = (getBonusXp() + delta).clamp(0, 999999999);
    await _saveWalletState(
      bonusXp: nextBonus,
      spentXp: getSpentXp(),
      freezes: getStreakFreezes(),
    );
  }

  Future<int> calculateHistoricalReviewXp() async {
    final allReviews = await _db.select(_db.reviewLogs).get();
    var total = 0;
    for (final r in allReviews) {
      total += xpForRating(r.rating);
    }
    return total;
  }

  Future<int> getAvailableXp() async {
    final historical = await calculateHistoricalReviewXp();
    return (historical + getBonusXp() - getSpentXp()).clamp(0, 999999999);
  }

  Future<({bool ok, String message, int remainingXp, int freezes})>
      buyStreakFreezeWithXp() async {
    final currentFreezes = getStreakFreezes();
    final availableXp = await getAvailableXp();
    if (currentFreezes >= maxStreakFreezes) {
      return (
        ok: false,
        message:
            'Kapasitas Pembeku Streak sudah penuh ($maxStreakFreezes/$maxStreakFreezes).',
        remainingXp: availableXp,
        freezes: currentFreezes,
      );
    }
    if (availableXp < streakFreezeXpCost) {
      return (
        ok: false,
        message:
            'EXP belum cukup! Kamu butuh $streakFreezeXpCost EXP (tersedia $availableXp EXP).',
        remainingXp: availableXp,
        freezes: currentFreezes,
      );
    }

    final nextSpent = getSpentXp() + streakFreezeXpCost;
    final nextFreezes = (currentFreezes + 1).clamp(0, maxStreakFreezes);
    await _saveWalletState(
      bonusXp: getBonusXp(),
      spentXp: nextSpent,
      freezes: nextFreezes,
    );
    return (
      ok: true,
      message:
          'Berhasil menukar $streakFreezeXpCost EXP menjadi 1 Pembeku Streak!',
      remainingXp: (availableXp - streakFreezeXpCost).clamp(0, 999999999),
      freezes: nextFreezes,
    );
  }

  String getProfileDisplayName() {
    final saved = (_prefs.getString(_scopedKey(_keyProfileName)) ?? '').trim();
    if (saved.isNotEmpty) return saved;
    final defaultName = _defaultDisplayNameProvider?.call()?.trim();
    if (defaultName != null && defaultName.isNotEmpty) {
      return defaultName;
    }
    return 'Pembelajar Recall';
  }

  Future<void> setProfileDisplayName(String name) async {
    final trimmed = name.trim();
    await _prefs.setString(
      _scopedKey(_keyProfileName),
      trimmed.isEmpty ? 'Pembelajar Recall' : trimmed,
    );
  }

  String getProfileBio() {
    final saved = (_prefs.getString(_scopedKey(_keyProfileBio)) ?? '').trim();
    return saved.isEmpty ? 'Belajar konsisten setiap hari di Recall.' : saved;
  }

  Future<void> setProfileBio(String bio) async {
    final trimmed = bio.trim();
    await _prefs.setString(
      _scopedKey(_keyProfileBio),
      trimmed.isEmpty ? 'Belajar konsisten setiap hari di Recall.' : trimmed,
    );
  }

  int getProfileAvatarIndex() {
    return (_prefs.getInt(_scopedKey(_keyProfileAvatar)) ?? 0).clamp(
      0,
      ProfilePersonas.maxIndex,
    );
  }

  Future<void> setProfileAvatarIndex(int index) async {
    await _prefs.setInt(
      _scopedKey(_keyProfileAvatar),
      index.clamp(0, ProfilePersonas.maxIndex),
    );
  }

  String getProfileCountryCode() {
    final key = _scopedKey(_keyProfileCountry);
    if (_prefs.containsKey(key)) {
      return CountryFlags.normalize(_prefs.getString(key));
    }
    final deviceLocale = _deviceLocaleProvider?.call();
    if (deviceLocale != null) {
      return CountryFlags.inferCountryFromLocale(deviceLocale);
    }
    return 'ID';
  }

  Future<void> setProfileCountryCode(String code) async {
    await _prefs.setString(
      _scopedKey(_keyProfileCountry),
      CountryFlags.normalize(code),
    );
  }

  /// Detects and persists country flag & UI language from the device locale.
  Future<({String languageCode, String countryCode})>
  detectAndApplyDeviceLocale([Locale? fallbackLocale]) async {
    final locale = _deviceLocaleProvider?.call() ?? fallbackLocale;
    final country = CountryFlags.inferCountryFromLocale(locale);
    final lang = AppLocalizations.inferLanguageFromLocale(locale);
    await setProfileCountryCode(country);
    await setLanguage(lang);
    return (languageCode: lang, countryCode: country);
  }

  /// Restores public profile fields from cloud when local overrides are absent.
  Future<void> restoreProfileFromCloud({
    String? name,
    String? bio,
    int? avatarIndex,
    String? countryCode,
  }) async {
    final trimmedName = name?.trim() ?? '';
    if (trimmedName.isNotEmpty &&
        (_prefs.getString(_scopedKey(_keyProfileName)) ?? '').trim().isEmpty) {
      await _prefs.setString(_scopedKey(_keyProfileName), trimmedName);
    }
    final trimmedBio = bio?.trim() ?? '';
    if (trimmedBio.isNotEmpty &&
        (_prefs.getString(_scopedKey(_keyProfileBio)) ?? '').trim().isEmpty) {
      await _prefs.setString(_scopedKey(_keyProfileBio), trimmedBio);
    }
    if (avatarIndex != null && !_prefs.containsKey(_scopedKey(_keyProfileAvatar))) {
      await _prefs.setInt(
        _scopedKey(_keyProfileAvatar),
        avatarIndex.clamp(0, ProfilePersonas.maxIndex),
      );
    }
    final trimmedCountry = countryCode?.trim() ?? '';
    if (trimmedCountry.isNotEmpty &&
        !_prefs.containsKey(_scopedKey(_keyProfileCountry))) {
      await _prefs.setString(
        _scopedKey(_keyProfileCountry),
        CountryFlags.normalize(trimmedCountry),
      );
    }
  }

  int getWeeklyPrepPoints([DateTime? now]) {
    final week = isoWeekKey(now);
    if (_prefs.getString(_scopedKey(_keyWeeklyPrepWeek)) != week) return 0;
    return (_prefs.getInt(_scopedKey(_keyWeeklyPrepPoints)) ?? 0).clamp(
      0,
      maxWeeklyPrepPoints,
    );
  }

  /// Restores higher cloud-synced weekly prep points after app data reset.
  Future<void> setWeeklyPrepPointsFromCloud(int points, [DateTime? now]) async {
    final week = isoWeekKey(now);
    final safePoints = points.clamp(0, maxWeeklyPrepPoints);
    if (safePoints > getWeeklyPrepPoints(now)) {
      await _prefs.setString(_scopedKey(_keyWeeklyPrepWeek), week);
      await _prefs.setInt(_scopedKey(_keyWeeklyPrepPoints), safePoints);
    }
  }

  int getDailyCramLeaguePoints([DateTime? now]) {
    final today = _todayDateKey(now);
    if (_prefs.getString(_scopedKey(_keyDailyCramDate)) != today) return 0;
    return (_prefs.getInt(_scopedKey(_keyDailyCramPoints)) ?? 0).clamp(
      0,
      maxDailyCramLeaguePoints,
    );
  }

  Future<int> addWeeklyPrepPoints(
    int rawPoints, {
    bool isCram = false,
    DateTime? now,
  }) async {
    if (rawPoints <= 0) return 0;

    var allowed = rawPoints;
    final today = _todayDateKey(now);
    final currentDailyCram = getDailyCramLeaguePoints(now);
    if (isCram) {
      final remainingDailyCram =
          (maxDailyCramLeaguePoints - currentDailyCram).clamp(0, rawPoints);
      if (remainingDailyCram <= 0) return 0;
      allowed = remainingDailyCram;
    }

    final week = isoWeekKey(now);
    final currentWeekly = getWeeklyPrepPoints(now);
    final remainingWeekly = (maxWeeklyPrepPoints - currentWeekly).clamp(
      0,
      allowed,
    );
    if (remainingWeekly <= 0) return 0;

    if (isCram) {
      await _prefs.setString(_scopedKey(_keyDailyCramDate), today);
      await _prefs.setInt(
        _scopedKey(_keyDailyCramPoints),
        (currentDailyCram + remainingWeekly).clamp(0, maxDailyCramLeaguePoints),
      );
    }

    await _prefs.setString(_scopedKey(_keyWeeklyPrepWeek), week);
    await _prefs.setInt(
      _scopedKey(_keyWeeklyPrepPoints),
      (currentWeekly + remainingWeekly).clamp(0, maxWeeklyPrepPoints),
    );
    return remainingWeekly;
  }

  String getAlgorithm() {
    return _prefs.getString(_keyAlgorithm) ?? 'sm2';
  }

  Future<void> setAlgorithm(String alg) async {
    await _prefs.setString(_keyAlgorithm, alg);
  }

  bool isReminderEnabled() {
    return _prefs.getBool(_keyReminderEnabled) ?? false;
  }

  Future<void> setReminderEnabled(bool enabled) async {
    await _prefs.setBool(_keyReminderEnabled, enabled);
  }

  String getReminderTime() {
    return _prefs.getString(_keyReminderTime) ?? '20:00';
  }

  Future<void> setReminderTime(String time) async {
    await _prefs.setString(_keyReminderTime, time);
  }

  int getDailyReviewGoal() => _prefs.getInt(_keyDailyGoal) ?? 20;

  Future<void> setDailyReviewGoal(int goal) async {
    if (goal < 0) {
      throw ArgumentError('Target tidak boleh kurang dari nol');
    }
    await _prefs.setInt(_keyDailyGoal, goal);
  }

  /// Exports a single deck and its flashcards to a standalone .recall JSON string
  Future<String> exportSingleDeck(String deckId) async {
    final deck = await (_db.select(
      _db.decks,
    )..where((d) => d.id.equals(deckId))).getSingle();
    final cards =
        await (_db.select(_db.flashcards)..where(
              (f) => f.deckId.equals(deckId) & f.isArchived.equals(false),
            ))
            .get();

    final data = {
      'type': 'recall_deck_export',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'deck': {
        'id': deck.id,
        'name': deck.name,
        'description': deck.description,
        'coverImagePath': deck.coverImagePath,
        'parentId': deck.parentId,
        'groupName': deck.groupName,
        'createdAt': deck.createdAt.toIso8601String(),
        'updatedAt': deck.updatedAt.toIso8601String(),
        'isArchived': deck.isArchived,
      },
      'flashcards': cards
          .map(
            (c) => {
              'id': c.id,
              'front': c.front,
              'back': c.back,
              'repetitionCount': c.repetitionCount,
              'intervalDays': c.intervalDays,
              'easeFactor': c.easeFactor,
              'nextReviewAt': c.nextReviewAt.toIso8601String(),
              'lastReviewAt': c.lastReviewAt?.toIso8601String(),
              'isSuspended': c.isSuspended,
              'isArchived': c.isArchived,
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Imports a single .recall deck package
  Future<String> importSingleDeck(String jsonStr) async {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic> || decoded['deck'] == null) {
      throw const FormatException('Format deck .recall tidak valid');
    }

    final d = decoded['deck'] as Map<String, dynamic>;
    final rawCards = decoded['flashcards'] as List<dynamic>? ?? [];

    final deckId = d['id'] as String;
    final deckName = d['name'] as String;
    final deckDesc = d['description'] as String?;
    final coverImagePath = d['coverImagePath'] as String?;

    await _db.transaction(() async {
      await _db
          .into(_db.decks)
          .insertOnConflictUpdate(
            DeckEntry(
              id: deckId,
              parentId: d['parentId'] as String?,
              groupName: (d['groupName'] as String?)?.isNotEmpty == true
                  ? d['groupName'] as String
                  : 'Umum',
              name: deckName,
              description: deckDesc,
              coverImagePath: coverImagePath,
              createdAt:
                  DateTime.tryParse(d['createdAt'] as String? ?? '') ??
                  DateTime.now(),
              updatedAt: DateTime.now(),
              isArchived: d['isArchived'] as bool? ?? false,
            ),
          );

      for (final c in rawCards) {
        await _db
            .into(_db.flashcards)
            .insertOnConflictUpdate(
              FlashcardEntry(
                id: c['id'] as String,
                deckId: deckId,
                front: c['front'] as String,
                back: c['back'] as String,
                createdAt:
                    DateTime.tryParse(c['createdAt'] as String? ?? '') ??
                    DateTime.now(),
                updatedAt: DateTime.now(),
                nextReviewAt:
                    DateTime.tryParse(c['nextReviewAt'] as String? ?? '') ??
                    DateTime.now(),
                lastReviewAt: DateTime.tryParse(
                  c['lastReviewAt'] as String? ?? '',
                ),
                repetitionCount: c['repetitionCount'] as int? ?? 0,
                intervalDays: c['intervalDays'] as int? ?? 0,
                easeFactor: (c['easeFactor'] as num?)?.toDouble() ?? 2.5,
                isSuspended: c['isSuspended'] as bool? ?? false,
                isArchived: c['isArchived'] as bool? ?? false,
              ),
            );
      }
    });

    return deckName;
  }

  /// Exports all learning data to a structured JSON backup.
  Future<String> exportToJson() async {
    final decks = await _db.select(_db.decks).get();
    final cards = await _db.select(_db.flashcards).get();
    final tags = await _db.select(_db.tags).get();
    final cardTags = await _db.select(_db.flashcardTags).get();
    final sessions = await _db.select(_db.studySessions).get();
    final reviewLogs = await _db.select(_db.reviewLogs).get();

    final data = {
      'version': 2,
      'exported_at': DateTime.now().toIso8601String(),
      'decks': decks
          .map(
            (d) => {
              'id': d.id,
              'parentId': d.parentId,
              'groupName': d.groupName,
              'name': d.name,
              'description': d.description,
              'coverImagePath': d.coverImagePath,
              'createdAt': d.createdAt.toIso8601String(),
              'updatedAt': d.updatedAt.toIso8601String(),
              'isArchived': d.isArchived,
            },
          )
          .toList(),
      'flashcards': cards
          .map(
            (c) => {
              'id': c.id,
              'deckId': c.deckId,
              'front': c.front,
              'back': c.back,
              'repetitionCount': c.repetitionCount,
              'intervalDays': c.intervalDays,
              'easeFactor': c.easeFactor,
              'nextReviewAt': c.nextReviewAt.toIso8601String(),
              'lastReviewAt': c.lastReviewAt?.toIso8601String(),
              'createdAt': c.createdAt.toIso8601String(),
              'updatedAt': c.updatedAt.toIso8601String(),
              'isSuspended': c.isSuspended,
              'isArchived': c.isArchived,
            },
          )
          .toList(),
      'tags': tags
          .map(
            (t) => {
              'id': t.id,
              'name': t.name,
              'createdAt': t.createdAt.toIso8601String(),
            },
          )
          .toList(),
      'flashcard_tags': cardTags
          .map((ct) => {'flashcardId': ct.flashcardId, 'tagId': ct.tagId})
          .toList(),
      'study_sessions': sessions
          .map(
            (s) => {
              'id': s.id,
              'deckId': s.deckId,
              'startedAt': s.startedAt.toIso8601String(),
              'completedAt': s.completedAt?.toIso8601String(),
              'cardsReviewed': s.cardsReviewed,
              'isCompleted': s.isCompleted,
            },
          )
          .toList(),
      'review_logs': reviewLogs
          .map(
            (r) => {
              'id': r.id,
              'flashcardId': r.flashcardId,
              'sessionId': r.sessionId,
              'reviewedAt': r.reviewedAt.toIso8601String(),
              'rating': r.rating,
              'previousIntervalDays': r.previousIntervalDays,
              'nextIntervalDays': r.nextIntervalDays,
              'previousEaseFactor': r.previousEaseFactor,
              'nextEaseFactor': r.nextEaseFactor,
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Validates and imports JSON data into database
  Future<int> importFromJson(
    String jsonStr, {
    bool preferNewerUpdatedAt = false,
    bool clearMatchingTombstones = true,
  }) async {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format JSON tidak valid');
    }

    final version = decoded['version'];
    if (version is int && version > 3) {
      throw const FormatException(
        'Versi cadangan ini lebih baru dan tidak didukung aplikasi.',
      );
    }
    if (decoded['decks'] is! List || decoded['flashcards'] is! List) {
      throw const FormatException('Format cadangan Recall tidak valid');
    }

    final rawDecks = decoded['decks'] as List<dynamic>;
    final rawCards = decoded['flashcards'] as List<dynamic>;
    final rawTags = decoded['tags'] as List<dynamic>? ?? [];
    final rawCardTags = decoded['flashcard_tags'] as List<dynamic>? ?? [];
    final rawSessions = decoded['study_sessions'] as List<dynamic>? ?? [];
    final rawReviewLogs = decoded['review_logs'] as List<dynamic>? ?? [];
    DateTime parseDate(Object? value, {DateTime? fallback}) {
      if (value is String) {
        return DateTime.tryParse(value) ?? fallback ?? DateTime.now();
      }
      return fallback ?? DateTime.now();
    }

    int importedCount = 0;
    final touchedDeckIds = <String>[];
    final touchedCardIds = <String>[];

    await _db.transaction(() async {
      final pendingDecks = rawDecks
          .map((item) => item as Map<String, dynamic>)
          .toList();
      final importedDeckIds = <String>{};
      while (pendingDecks.isNotEmpty) {
        var insertedAny = false;
        for (final d in List<Map<String, dynamic>>.of(pendingDecks)) {
          final parentId = d['parentId'] as String?;
          if (parentId != null &&
              !importedDeckIds.contains(parentId) &&
              await (_db.select(_db.decks)
                        ..where((deck) => deck.id.equals(parentId)))
                      .getSingleOrNull() ==
                  null) {
            continue;
          }
          final id = d['id'] as String;
          final name = d['name'] as String;
          final desc = d['description'] as String?;
          final createdAt = parseDate(d['createdAt']);
          final remoteUpdatedAt = parseDate(d['updatedAt']);

          if (preferNewerUpdatedAt) {
            final existingDeck = await (_db.select(_db.decks)
                  ..where((deck) => deck.id.equals(id)))
                .getSingleOrNull();
            if (existingDeck != null &&
                existingDeck.updatedAt.isAfter(remoteUpdatedAt)) {
              importedDeckIds.add(id);
              pendingDecks.remove(d);
              insertedAny = true;
              continue;
            }
          }

          await _db
              .into(_db.decks)
              .insertOnConflictUpdate(
                DeckEntry(
                  id: id,
                  parentId: parentId,
                  groupName: (d['groupName'] as String?)?.isNotEmpty == true
                      ? d['groupName'] as String
                      : 'Umum',
                  name: name,
                  description: desc,
                  coverImagePath: d['coverImagePath'] as String?,
                  createdAt: createdAt,
                  updatedAt: remoteUpdatedAt,
                  isArchived: d['isArchived'] as bool? ?? false,
                ),
              );
          importedDeckIds.add(id);
          touchedDeckIds.add(id);
          pendingDecks.remove(d);
          insertedAny = true;
        }
        if (!insertedAny) {
          throw const FormatException(
            'Cadangan berisi deck dengan relasi induk yang tidak valid.',
          );
        }
      }

      for (final c in rawCards) {
        final id = c['id'] as String;
        final deckId = c['deckId'] as String;
        final front = c['front'] as String;
        final back = c['back'] as String;
        final reps = c['repetitionCount'] as int? ?? 0;
        final interval = c['intervalDays'] as int? ?? 0;
        final ease = (c['easeFactor'] as num?)?.toDouble() ?? 2.5;
        final nextReview = parseDate(c['nextReviewAt']);
        final createdAt = parseDate(c['createdAt']);
        final remoteUpdatedAt = parseDate(c['updatedAt']);

        if (preferNewerUpdatedAt) {
          final existingCard = await (_db.select(_db.flashcards)
                ..where((card) => card.id.equals(id)))
              .getSingleOrNull();
          if (existingCard != null &&
              existingCard.updatedAt.isAfter(remoteUpdatedAt)) {
            continue;
          }
        }

        await _db
            .into(_db.flashcards)
            .insertOnConflictUpdate(
              FlashcardEntry(
                id: id,
                deckId: deckId,
                front: front,
                back: back,
                createdAt: createdAt,
                updatedAt: remoteUpdatedAt,
                nextReviewAt: nextReview,
                lastReviewAt: c['lastReviewAt'] == null
                    ? null
                    : parseDate(c['lastReviewAt']),
                repetitionCount: reps,
                intervalDays: interval,
                easeFactor: ease,
                isSuspended: c['isSuspended'] as bool? ?? false,
                isArchived: c['isArchived'] as bool? ?? false,
              ),
            );
        touchedCardIds.add(id);
        importedCount++;
      }

      for (final item in rawTags) {
        final tag = item as Map<String, dynamic>;
        await _db
            .into(_db.tags)
            .insertOnConflictUpdate(
              TagEntry(
                id: tag['id'] as String,
                name: tag['name'] as String,
                createdAt: parseDate(tag['createdAt']),
              ),
            );
      }

      for (final item in rawCardTags) {
        final relation = item as Map<String, dynamic>;
        await _db
            .into(_db.flashcardTags)
            .insertOnConflictUpdate(
              FlashcardTagEntry(
                flashcardId: relation['flashcardId'] as String,
                tagId: relation['tagId'] as String,
              ),
            );
      }

      for (final item in rawSessions) {
        final session = item as Map<String, dynamic>;
        await _db
            .into(_db.studySessions)
            .insertOnConflictUpdate(
              StudySessionEntry(
                id: session['id'] as String,
                deckId: session['deckId'] as String?,
                startedAt: parseDate(session['startedAt']),
                completedAt: session['completedAt'] == null
                    ? null
                    : parseDate(session['completedAt']),
                cardsReviewed: session['cardsReviewed'] as int? ?? 0,
                isCompleted: session['isCompleted'] as bool? ?? false,
              ),
            );
      }

      for (final item in rawReviewLogs) {
        final log = item as Map<String, dynamic>;
        await _db
            .into(_db.reviewLogs)
            .insertOnConflictUpdate(
              ReviewLogEntry(
                id: log['id'] as String,
                flashcardId: log['flashcardId'] as String,
                sessionId: log['sessionId'] as String?,
                reviewedAt: parseDate(log['reviewedAt']),
                rating: log['rating'] as int,
                previousIntervalDays: log['previousIntervalDays'] as int? ?? 0,
                nextIntervalDays: log['nextIntervalDays'] as int? ?? 0,
                previousEaseFactor:
                    (log['previousEaseFactor'] as num?)?.toDouble() ?? 2.5,
                nextEaseFactor:
                    (log['nextEaseFactor'] as num?)?.toDouble() ?? 2.5,
              ),
            );
      }
    });

    if (clearMatchingTombstones) {
      await clearDeletedDecks(touchedDeckIds);
      await clearDeletedFlashcards(touchedCardIds);
    }

    return importedCount;
  }

  Map<String, String> _readTombstoneMap(String key) {
    final raw = _prefs.getString(_scopedKey(key));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, String>{};
      for (final entry in decoded.entries) {
        if (entry.key is String && entry.value is String) {
          result[entry.key as String] = entry.value as String;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeTombstoneMap(
    String key,
    Map<String, String> map,
  ) async {
    if (map.isEmpty) {
      await _prefs.remove(_scopedKey(key));
      return;
    }
    var trimmed = map;
    if (map.length > _maxTombstoneEntries) {
      final sorted = map.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      trimmed = Map<String, String>.fromEntries(
        sorted.take(_maxTombstoneEntries),
      );
    }
    await _prefs.setString(_scopedKey(key), jsonEncode(trimmed));
  }

  /// Map of locally deleted deck ID -> deletion ISO timestamp (used to propagate deletions to Cloud).
  Map<String, String> getDeletedDeckTombstones() =>
      _readTombstoneMap(_keyDeletedDeckTombstones);

  /// Map of locally deleted flashcard ID -> deletion ISO timestamp.
  Map<String, String> getDeletedCardTombstones() =>
      _readTombstoneMap(_keyDeletedCardTombstones);

  Future<void> recordDeletedDecks(
    Iterable<String> deckIds, [
    DateTime? now,
  ]) async {
    final ids = deckIds.where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return;
    final current = getDeletedDeckTombstones();
    final ts = (now ?? DateTime.now()).toIso8601String();
    for (final id in ids) {
      current[id] = ts;
    }
    await _writeTombstoneMap(_keyDeletedDeckTombstones, current);
  }

  Future<void> recordDeletedFlashcards(
    Iterable<String> cardIds, [
    DateTime? now,
  ]) async {
    final ids = cardIds.where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return;
    final current = getDeletedCardTombstones();
    final ts = (now ?? DateTime.now()).toIso8601String();
    for (final id in ids) {
      current[id] = ts;
    }
    await _writeTombstoneMap(_keyDeletedCardTombstones, current);
  }

  Future<void> clearDeletedDecks(Iterable<String> deckIds) async {
    final ids = deckIds.toSet();
    if (ids.isEmpty) return;
    final current = getDeletedDeckTombstones();
    var changed = false;
    for (final id in ids) {
      if (current.remove(id) != null) changed = true;
    }
    if (changed) {
      await _writeTombstoneMap(_keyDeletedDeckTombstones, current);
    }
  }

  Future<void> clearDeletedFlashcards(Iterable<String> cardIds) async {
    final ids = cardIds.toSet();
    if (ids.isEmpty) return;
    final current = getDeletedCardTombstones();
    var changed = false;
    for (final id in ids) {
      if (current.remove(id) != null) changed = true;
    }
    if (changed) {
      await _writeTombstoneMap(_keyDeletedCardTombstones, current);
    }
  }

  /// Deletes local decks/cards that were explicitly deleted on another device
  /// when the remote tombstone timestamp is newer than the local row's updatedAt.
  Future<void> applyRemoteTombstones({
    required Map<String, String> deletedDecks,
    required Map<String, String> deletedCards,
  }) async {
    if (deletedDecks.isEmpty && deletedCards.isEmpty) return;
    await _db.transaction(() async {
      for (final entry in deletedDecks.entries) {
        final deletedAt = DateTime.tryParse(entry.value);
        if (deletedAt == null) continue;
        final existing = await (_db.select(
          _db.decks,
        )..where((d) => d.id.equals(entry.key))).getSingleOrNull();
        if (existing != null && !existing.updatedAt.isAfter(deletedAt)) {
          await (_db.delete(
            _db.decks,
          )..where((d) => d.id.equals(entry.key))).go();
        }
      }
      for (final entry in deletedCards.entries) {
        final deletedAt = DateTime.tryParse(entry.value);
        if (deletedAt == null) continue;
        final existing = await (_db.select(
          _db.flashcards,
        )..where((c) => c.id.equals(entry.key))).getSingleOrNull();
        if (existing != null && !existing.updatedAt.isAfter(deletedAt)) {
          await (_db.delete(
            _db.flashcards,
          )..where((c) => c.id.equals(entry.key))).go();
        }
      }
    });
  }

  /// Deletes learning content and its statistics while retaining app preferences.
  Future<void> deleteAllLearningData() async {
    await _db.transaction(() async {
      await _db.delete(_db.reviewLogs).go();
      await _db.delete(_db.studySessions).go();
      await _db.delete(_db.flashcardTags).go();
      await _db.delete(_db.flashcards).go();
      await _db.delete(_db.tags).go();
      await _db.delete(_db.decks).go();
      await _db.delete(_db.appSettings).go();
    });
    await _prefs.remove(_scopedKey(_keyDeletedDeckTombstones));
    await _prefs.remove(_scopedKey(_keyDeletedCardTombstones));
  }
}

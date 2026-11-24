import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/localization/country_flags.dart';
import 'package:recall/core/services/auth_service.dart';
import 'package:recall/core/services/cloud_sync_service.dart';
import 'package:recall/core/services/premium_service.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/inbox/data/inbox_repository.dart';
import 'package:recall/features/league/data/league_repository.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/statistics/data/statistics_repository.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'SharedPreferences must be initialized before runApp',
  );
});

final decksRepositoryProvider = Provider<DecksRepository>((ref) {
  return DecksRepository(ref.watch(databaseProvider));
});

final flashcardsRepositoryProvider = Provider<FlashcardsRepository>((ref) {
  return FlashcardsRepository(ref.watch(databaseProvider));
});

final studyRepositoryProvider = Provider<StudyRepository>((ref) {
  return StudyRepository(ref.watch(databaseProvider));
});

final statisticsRepositoryProvider = Provider<StatisticsRepository>((ref) {
  return StatisticsRepository(
    ref.watch(databaseProvider),
    settingsRepo: ref.watch(settingsRepositoryProvider),
    isPremium: () => ref.read(isPremiumProvider),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final authUser = ref.watch(authStateProvider).asData?.value;
  return SettingsRepository(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
    uidProvider: () =>
        authUser?.uid ??
        ref.read(authServiceProvider).verifiedCurrentUser?.uid,
    defaultDisplayNameProvider: () {
      final user =
          authUser ?? ref.read(authServiceProvider).verifiedCurrentUser;
      final display = user?.displayName?.trim();
      if (display != null && display.isNotEmpty) return display;
      final emailPrefix = user?.email?.split('@').first.trim();
      if (emailPrefix != null && emailPrefix.isNotEmpty) return emailPrefix;
      return null;
    },
    deviceLocaleProvider: () => WidgetsBinding.instance.platformDispatcher.locale,
    onAiQuotaChanged: (uid, date, used, bonus) => ref
        .read(premiumServiceProvider)
        .syncAiQuotaToCloud(
          userId: uid,
          date: date,
          used: used,
          bonus: bonus,
        ),
  );
});

// Stream of Decks with review count (Root decks for Dashboard & Library)
final decksStreamProvider = StreamProvider<List<DeckWithCount>>((ref) {
  return ref
      .watch(decksRepositoryProvider)
      .watchDecksWithCounts(onlyRootDecks: true);
});

// Stream of SubDecks with review count for a parent deck
final subDecksStreamProvider =
    StreamProvider.family<List<DeckWithCount>, String>((ref, parentDeckId) {
      return ref
          .watch(decksRepositoryProvider)
          .watchSubDecksWithCounts(parentDeckId);
    });

// Stream of a Single Deck with complete recursive hierarchy counts (all subdecks included)
final singleDeckWithCountProvider =
    StreamProvider.family<DeckWithCount?, String>((ref, deckId) {
      return ref.watch(decksRepositoryProvider).watchDeckWithCount(deckId);
    });

// Stream of Flashcards for a Deck
final deckFlashcardsProvider =
    StreamProvider.family<List<FlashcardWithTags>, String>((ref, deckId) {
      return ref
          .watch(flashcardsRepositoryProvider)
          .watchFlashcardsForDeck(deckId);
    });

class VisualThemeNotifier extends Notifier<AppVisualTheme> {
  @override
  AppVisualTheme build() {
    try {
      final visual = ref.read(settingsRepositoryProvider).getVisualTheme();
      AppColors.applyVisualTheme(visual);
      return visual;
    } catch (_) {
      AppColors.applyVisualTheme(AppVisualTheme.autoTime);
      return AppVisualTheme.autoTime;
    }
  }

  void setVisualTheme(AppVisualTheme theme) {
    AppColors.applyVisualTheme(theme);
    state = theme;
    try {
      ref.read(settingsRepositoryProvider).setVisualTheme(theme);
    } catch (_) {}
  }
}

final visualThemeProvider =
    NotifierProvider<VisualThemeNotifier, AppVisualTheme>(
      VisualThemeNotifier.new,
    );

// Theme Mode Notifier using Riverpod 3.x Notifier
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final visual = ref.watch(visualThemeProvider);
    AppColors.applyVisualTheme(visual);
    return AppColors.toFlutterThemeMode(visual);
  }

  void setTheme(ThemeMode mode) {
    final visual = switch (mode) {
      ThemeMode.light => AppVisualTheme.light,
      ThemeMode.dark => AppVisualTheme.dark,
      ThemeMode.system => AppVisualTheme.system,
    };
    ref.read(visualThemeProvider.notifier).setVisualTheme(visual);
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Notifier for the app's single supported color palette.
class ThemePaletteNotifier extends Notifier<String> {
  @override
  String build() {
    return ref.watch(settingsRepositoryProvider).getThemePalette();
  }

  void setPalette() {
    state = 'nature';
    ref.read(settingsRepositoryProvider).setThemePalette();
  }
}

final themePaletteProvider = NotifierProvider<ThemePaletteNotifier, String>(
  ThemePaletteNotifier.new,
);

/// A reactive, in-memory value. It is persisted by SettingsRepository.
class DailyGoalNotifier extends Notifier<int> {
  @override
  int build() => 20;

  void setGoal(int goal) => state = goal;
}

final dailyGoalProvider = NotifierProvider<DailyGoalNotifier, int>(
  DailyGoalNotifier.new,
);

// Statistics Future Provider
final statisticsProvider = FutureProvider<StatisticsSummary>((ref) {
  // Recompute when Pro status changes (unlimited Streak Freeze for Pro).
  ref.watch(isPremiumProvider);
  return ref.watch(statisticsRepositoryProvider).getSummary();
});

// Authentication Providers
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

final authStateProvider = StreamProvider<User?>((ref) {
  try {
    return ref.watch(authServiceProvider).authStateChanges;
  } catch (_) {
    return Stream.value(null);
  }
});

// Pro / Premium service & notifier
final premiumServiceProvider = Provider<PremiumService>((ref) {
  return PremiumService(ref.watch(sharedPreferencesProvider));
});

// Cloud Sync service for decks, cards, tags & review logs
final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return CloudSyncService(ref.watch(sharedPreferencesProvider));
});

class PremiumNotifier extends Notifier<bool> {
  @override
  bool build() {
    try {
      final premiumService = ref.watch(premiumServiceProvider);
      final user = ref.watch(authStateProvider).asData?.value;

      // Guest users are strictly NOT premium
      if (user == null) {
        return false;
      }

      // Refresh from Firestore asynchronously on auth state change
      Future.microtask(() async {
        await _syncEntitlement(user);
        await premiumService.restoreAndSyncAiQuota(
          userId: user.uid,
          settingsRepo: ref.read(settingsRepositoryProvider),
        );
        ref.read(aiQuotaRevisionProvider.notifier).bump();
      });

      return premiumService.getCachedPremiumStatus(user.uid);
    } catch (_) {
      return false;
    }
  }

  Future<void> _syncEntitlement(User user) async {
    final premiumService = ref.read(premiumServiceProvider);
    var isPro = await premiumService.checkUserPremiumStatus(user.uid);
    if (!isPro && premiumService.lastCheckFoundExpiredSubscription) {
      // Subscription period elapsed: try to pick up a Google Play
      // auto-renewal before downgrading the user to Free.
      String? idToken;
      try {
        idToken = await user.getIdToken();
      } catch (_) {}
      isPro = await premiumService.tryRestoreActiveSubscription(
        userId: user.uid,
        userEmail: user.email ?? '',
        idToken: idToken,
      );
      if (!isPro) {
        await premiumService.deactivateExpiredPremium(user.uid);
      }
    }
    if (state != isPro) {
      state = isPro;
    }
  }

  /// Re-validates Pro status (e.g. on app resume) so expired subscriptions
  /// downgrade promptly even if the app remained open in the background.
  Future<void> refreshPremiumStatus() async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) {
      if (state) state = false;
      return;
    }
    if (!ref.read(premiumServiceProvider).getCachedPremiumStatus(user.uid) &&
        state) {
      state = false;
    }
    await _syncEntitlement(user);
  }

  /// Returns the cached Pro expiry timestamp, or null for lifetime Pro.
  DateTime? get currentExpiry {
    try {
      return ref.read(premiumServiceProvider).getCachedPremiumExpiry();
    } catch (_) {
      return null;
    }
  }

  /// Updates the in-memory Pro flag. Activation paths in [PremiumService]
  /// already persist the signed cache (including subscription expiry), so
  /// only a downgrade needs to touch the cache here.
  Future<void> setPremium(bool value) async {
    state = value;
    if (!value) {
      final user = ref.read(authStateProvider).asData?.value;
      await ref.read(premiumServiceProvider).setCachedPremiumStatus(
            user?.uid,
            false,
          );
    }
  }
}

final isPremiumProvider = NotifierProvider<PremiumNotifier, bool>(
  PremiumNotifier.new,
);

class AiQuotaRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final aiQuotaRevisionProvider = NotifierProvider<AiQuotaRevisionNotifier, int>(
  AiQuotaRevisionNotifier.new,
);

// Active navigation tab index (0: Home, 1: Decks, 2: League, 3: Stats, 4: Profile)
class ActiveTabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) => state = index;
}

final activeTabIndexProvider = NotifierProvider<ActiveTabIndexNotifier, int>(
  ActiveTabIndexNotifier.new,
);

final inboxRepositoryProvider = Provider<InboxRepository>((ref) {
  return InboxRepository(
    ref.watch(sharedPreferencesProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

class InboxUnreadCountNotifier extends Notifier<int> {
  @override
  int build() {
    try {
      return ref.watch(inboxRepositoryProvider).getUnreadCount();
    } catch (_) {
      return 0;
    }
  }

  void refresh() {
    try {
      state = ref.read(inboxRepositoryProvider).getUnreadCount();
    } catch (_) {}
  }
}

final inboxUnreadCountProvider = NotifierProvider<InboxUnreadCountNotifier, int>(
  InboxUnreadCountNotifier.new,
);

class ProfileAvatarNotifier extends Notifier<int> {
  @override
  int build() {
    try {
      return ref.watch(settingsRepositoryProvider).getProfileAvatarIndex();
    } catch (_) {
      return 0;
    }
  }

  Future<void> setAvatarIndex(int index) async {
    final safe = index.clamp(0, ProfilePersonas.maxIndex);
    state = safe;
    try {
      await ref.read(settingsRepositoryProvider).setProfileAvatarIndex(safe);
    } catch (_) {}
  }

  void refresh() {
    try {
      state = ref.read(settingsRepositoryProvider).getProfileAvatarIndex();
    } catch (_) {}
  }
}

final profileAvatarIndexProvider =
    NotifierProvider<ProfileAvatarNotifier, int>(ProfileAvatarNotifier.new);

class ProfileCountryNotifier extends Notifier<String> {
  @override
  String build() {
    try {
      return ref.watch(settingsRepositoryProvider).getProfileCountryCode();
    } catch (_) {
      return 'ID';
    }
  }

  Future<void> setCountryCode(String code) async {
    final safe = CountryFlags.normalize(code);
    state = safe;
    try {
      await ref.read(settingsRepositoryProvider).setProfileCountryCode(safe);
    } catch (_) {}
  }

  void refresh() {
    try {
      state = ref.read(settingsRepositoryProvider).getProfileCountryCode();
    } catch (_) {}
  }
}

final profileCountryCodeProvider =
    NotifierProvider<ProfileCountryNotifier, String>(
      ProfileCountryNotifier.new,
    );

class AppLocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    try {
      final code = ref.watch(settingsRepositoryProvider).getLanguage();
      return Locale(AppLocalizations.normalizeCode(code));
    } catch (_) {
      return const Locale('id');
    }
  }

  Future<void> setLanguageCode(String code) async {
    final safe = AppLocalizations.normalizeCode(code);
    state = Locale(safe);
    try {
      await ref.read(settingsRepositoryProvider).setLanguage(safe);
    } catch (_) {}
  }

  void refresh() {
    try {
      final code = ref.read(settingsRepositoryProvider).getLanguage();
      state = Locale(AppLocalizations.normalizeCode(code));
    } catch (_) {}
  }
}

final appLocaleProvider = NotifierProvider<AppLocaleNotifier, Locale>(
  AppLocaleNotifier.new,
);

final leagueRepositoryProvider = Provider<LeagueRepository>((ref) {
  final authUser = ref.watch(authStateProvider).asData?.value;
  return LeagueRepository(
    ref.watch(databaseProvider),
    ref.watch(sharedPreferencesProvider),
    ref.watch(settingsRepositoryProvider),
    ref.watch(inboxRepositoryProvider),
    uidProvider: () =>
        authUser?.uid ??
        ref.read(authServiceProvider).verifiedCurrentUser?.uid,
    requireAccount: true,
  );
});

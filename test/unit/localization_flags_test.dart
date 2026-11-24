import 'dart:ui' show Locale;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/localization/country_flags.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CountryFlags & AppLocalizations', () {
    test('CountryFlags provides at least 20 countries and normalizes codes', () {
      expect(CountryFlags.all.length, greaterThanOrEqualTo(20));
      expect(CountryFlags.byCode('jp').flag, '🇯🇵');
      expect(CountryFlags.byCode('  us ').code, 'US');
      expect(CountryFlags.byCode('unknown').code, 'ID');
    });

    test('AppLocalizations supports 8 languages with complete core translations', () {
      expect(AppLocalizations.supportedLanguages.length, 8);
      final expectedCodes = {'id', 'en', 'ja', 'ko', 'ar', 'zh', 'es', 'de'};
      expect(
        AppLocalizations.supportedLanguages.map((e) => e.code).toSet(),
        expectedCodes,
      );

      for (final code in expectedCodes) {
        final l10n = AppLocalizations.forCode(code);
        expect(l10n.navHome, isNotEmpty);
        expect(l10n.navDecks, isNotEmpty);
        expect(l10n.navLeague, isNotEmpty);
        expect(l10n.navStats, isNotEmpty);
        expect(l10n.navProfile, isNotEmpty);
        expect(l10n.leagueExamDone, isNotEmpty);
        expect(l10n.leagueExamPending, isNotEmpty);
        expect(l10n.leagueScoreHiddenHint, isNotEmpty);
      }

      expect(AppLocalizations.forCode('en').navHome, 'Home');
      expect(AppLocalizations.forCode('ja').navHome, 'ホーム');
      expect(AppLocalizations.normalizeCode('INVALID'), 'id');
    });

    test('SettingsRepository persists countryCode and languageCode', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = SettingsRepository(db, prefs, uidProvider: () => 'u_test');
      expect(repo.getProfileCountryCode(), 'ID');
      expect(repo.getLanguage(), 'id');

      await repo.setProfileCountryCode('jp');
      await repo.setLanguage('ja');

      expect(repo.getProfileCountryCode(), 'JP');
      expect(repo.getLanguage(), 'ja');

      await repo.restoreProfileFromCloud(countryCode: 'DE');
      // Local override should stay JP because key already exists
      expect(repo.getProfileCountryCode(), 'JP');
    });

    test('SettingsRepository auto-detects country and language from device locale', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final jpRepo = SettingsRepository(
        db,
        prefs,
        uidProvider: () => 'u_jp',
        deviceLocaleProvider: () => const Locale('ja', 'JP'),
      );
      expect(jpRepo.getLanguage(), 'ja');
      expect(jpRepo.getProfileCountryCode(), 'JP');

      final gbRepo = SettingsRepository(
        db,
        prefs,
        uidProvider: () => 'u_gb',
        deviceLocaleProvider: () => const Locale('en', 'GB'),
      );
      expect(gbRepo.getLanguage(), 'en');
      expect(gbRepo.getProfileCountryCode(), 'GB');

      final detected = await gbRepo.detectAndApplyDeviceLocale();
      expect(detected.languageCode, 'en');
      expect(detected.countryCode, 'GB');
    });

    test('All supported languages have complete extra translation keys and placeholder formatting', () {
      final baseKeys = AppLocalizations.allExtraKeysFor('id');
      expect(baseKeys, isNotEmpty);
      for (final lang in AppLocalizations.supportedLanguages) {
        final langKeys = AppLocalizations.allExtraKeysFor(lang.code);
        expect(
          langKeys,
          containsAll(baseKeys),
          reason: 'Language ${lang.code} is missing keys',
        );
        for (final key in baseKeys) {
          expect(
            AppLocalizations.rawExtraValue(lang.code, key).trim(),
            isNotEmpty,
            reason: 'Empty translation for ${lang.code}.$key',
          );
        }
      }

      expect(
        AppLocalizations.forCode('en').tr('dash_deck_card_due', {
          'total': 12,
          'due': 3,
        }),
        '12 cards • 3 Due',
      );
      expect(
        AppLocalizations.forCode('ja').tr('common_days_count', {'n': 7}),
        '7日',
      );
    });
  });
}

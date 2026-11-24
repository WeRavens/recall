import 'package:flutter/material.dart';

class CountryFlag {
  final String code;
  final String flag;
  final String name;

  const CountryFlag({
    required this.code,
    required this.flag,
    required this.name,
  });
}

class CountryFlags {
  static const List<CountryFlag> all = [
    CountryFlag(code: 'ID', flag: '🇮🇩', name: 'Indonesia'),
    CountryFlag(code: 'US', flag: '🇺🇸', name: 'United States'),
    CountryFlag(code: 'JP', flag: '🇯🇵', name: 'Japan'),
    CountryFlag(code: 'KR', flag: '🇰🇷', name: 'South Korea'),
    CountryFlag(code: 'SA', flag: '🇸🇦', name: 'Saudi Arabia'),
    CountryFlag(code: 'CN', flag: '🇨🇳', name: 'China'),
    CountryFlag(code: 'ES', flag: '🇪🇸', name: 'Spain'),
    CountryFlag(code: 'DE', flag: '🇩🇪', name: 'Germany'),
    CountryFlag(code: 'GB', flag: '🇬🇧', name: 'United Kingdom'),
    CountryFlag(code: 'MY', flag: '🇲🇾', name: 'Malaysia'),
    CountryFlag(code: 'SG', flag: '🇸🇬', name: 'Singapore'),
    CountryFlag(code: 'AU', flag: '🇦🇺', name: 'Australia'),
    CountryFlag(code: 'FR', flag: '🇫🇷', name: 'France'),
    CountryFlag(code: 'IT', flag: '🇮🇹', name: 'Italy'),
    CountryFlag(code: 'NL', flag: '🇳🇱', name: 'Netherlands'),
    CountryFlag(code: 'BR', flag: '🇧🇷', name: 'Brazil'),
    CountryFlag(code: 'CA', flag: '🇨🇦', name: 'Canada'),
    CountryFlag(code: 'IN', flag: '🇮🇳', name: 'India'),
    CountryFlag(code: 'TH', flag: '🇹🇭', name: 'Thailand'),
    CountryFlag(code: 'VN', flag: '🇻🇳', name: 'Vietnam'),
    CountryFlag(code: 'PH', flag: '🇵🇭', name: 'Philippines'),
    CountryFlag(code: 'TR', flag: '🇹🇷', name: 'Turkey'),
    CountryFlag(code: 'AE', flag: '🇦🇪', name: 'UAE'),
    CountryFlag(code: 'EG', flag: '🇪🇬', name: 'Egypt'),
  ];

  static const Map<String, String> _languageToCountry = {
    'id': 'ID',
    'en': 'US',
    'ja': 'JP',
    'ko': 'KR',
    'ar': 'SA',
    'zh': 'CN',
    'es': 'ES',
    'de': 'DE',
    'ms': 'MY',
    'fr': 'FR',
    'it': 'IT',
    'nl': 'NL',
    'pt': 'BR',
    'hi': 'IN',
    'th': 'TH',
    'vi': 'VN',
    'fil': 'PH',
    'tl': 'PH',
    'tr': 'TR',
  };

  static const Map<String, String> _countryToLanguage = {
    'ID': 'id',
    'MY': 'id',
    'US': 'en',
    'GB': 'en',
    'AU': 'en',
    'CA': 'en',
    'SG': 'en',
    'IN': 'en',
    'PH': 'en',
    'JP': 'ja',
    'KR': 'ko',
    'SA': 'ar',
    'AE': 'ar',
    'EG': 'ar',
    'CN': 'zh',
    'ES': 'es',
    'DE': 'de',
  };

  static CountryFlag byCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    for (final c in all) {
      if (c.code == normalized) return c;
    }
    return all.first;
  }

  static bool isSupported(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    return all.any((c) => c.code == normalized);
  }

  static String normalize(String? code) => byCode(code).code;

  /// Detects the best matching country code from a device [Locale].
  static String inferCountryFromLocale(Locale? locale) {
    if (locale == null) return 'ID';
    final cc = (locale.countryCode ?? '').trim().toUpperCase();
    if (cc.isNotEmpty && isSupported(cc)) {
      return cc;
    }
    final lc = locale.languageCode.trim().toLowerCase();
    return _languageToCountry[lc] ?? 'ID';
  }

  /// Maps a country code to the closest supported UI language code.
  static String inferLanguageFromCountry(String? countryCode) {
    final cc = (countryCode ?? '').trim().toUpperCase();
    return _countryToLanguage[cc] ?? 'en';
  }
}

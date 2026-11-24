import 'package:flutter/material.dart';
import 'package:recall/core/localization/country_flags.dart';

part 'app_localizations_extra.dart';
part 'l10n_decks.dart';
part 'l10n_study.dart';
part 'l10n_settings.dart';
part 'l10n_league_stats.dart';
part 'l10n_pro.dart';
part 'l10n_tutorial.dart';

class AppLanguageOption {
  final String code;
  final String flag;
  final String nativeName;
  final String englishName;

  const AppLanguageOption({
    required this.code,
    required this.flag,
    required this.nativeName,
    required this.englishName,
  });

  Locale get locale => Locale(code);
}

class AppLocalizations {
  final String languageCode;

  const AppLocalizations(this.languageCode);

  static const List<AppLanguageOption> supportedLanguages = [
    AppLanguageOption(
      code: 'id',
      flag: '🇮🇩',
      nativeName: 'Bahasa Indonesia',
      englishName: 'Indonesian',
    ),
    AppLanguageOption(
      code: 'en',
      flag: '🇺🇸',
      nativeName: 'English',
      englishName: 'English',
    ),
    AppLanguageOption(
      code: 'ja',
      flag: '🇯🇵',
      nativeName: '日本語',
      englishName: 'Japanese',
    ),
    AppLanguageOption(
      code: 'ko',
      flag: '🇰🇷',
      nativeName: '한국어',
      englishName: 'Korean',
    ),
    AppLanguageOption(
      code: 'ar',
      flag: '🇸🇦',
      nativeName: 'العربية',
      englishName: 'Arabic',
    ),
    AppLanguageOption(
      code: 'zh',
      flag: '🇨🇳',
      nativeName: '中文',
      englishName: 'Chinese',
    ),
    AppLanguageOption(
      code: 'es',
      flag: '🇪🇸',
      nativeName: 'Español',
      englishName: 'Spanish',
    ),
    AppLanguageOption(
      code: 'de',
      flag: '🇩🇪',
      nativeName: 'Deutsch',
      englishName: 'German',
    ),
  ];

  static String normalizeCode(String? code) {
    final normalized = (code ?? '').trim().toLowerCase();
    for (final lang in supportedLanguages) {
      if (lang.code == normalized) return lang.code;
    }
    return 'id';
  }

  static bool isSupported(String? code) {
    final normalized = (code ?? '').trim().toLowerCase();
    return supportedLanguages.any((l) => l.code == normalized);
  }

  /// Infers the best supported UI language code from a device [Locale].
  static String inferLanguageFromLocale(Locale? locale) {
    if (locale == null) return 'id';
    final lc = locale.languageCode.trim().toLowerCase();
    if (isSupported(lc)) return lc;
    final cc = locale.countryCode;
    if (cc != null && cc.trim().isNotEmpty) {
      return CountryFlags.inferLanguageFromCountry(cc);
    }
    return 'en';
  }

  static AppLanguageOption optionForCode(String? code) {
    final norm = normalizeCode(code);
    return supportedLanguages.firstWhere((l) => l.code == norm);
  }

  static AppLocalizations of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'id';
    return AppLocalizations(normalizeCode(code));
  }

  static AppLocalizations forCode(String? code) {
    return AppLocalizations(normalizeCode(code));
  }

  static String? _lookupInMaps(String code, String key) {
    return _strings[code]?[key] ??
        _extraStrings[code]?[key] ??
        _decksStrings[code]?[key] ??
        _studyStrings[code]?[key] ??
        _settingsStrings[code]?[key] ??
        _leagueStatsStrings[code]?[key] ??
        _proStrings[code]?[key] ??
        _tutorialStrings[code]?[key];
  }

  String tr(String key, [Map<String, Object?>? args]) {
    final code = normalizeCode(languageCode);
    var text = _lookupInMaps(code, key) ?? _lookupInMaps('id', key) ?? key;
    if (args != null && args.isNotEmpty) {
      args.forEach((k, v) {
        text = text.replaceAll('{$k}', '${v ?? ''}');
      });
    }
    return text;
  }

  @visibleForTesting
  static Set<String> allExtraKeysFor(String code) {
    final norm = normalizeCode(code);
    return {
      ...(_extraStrings[norm] ?? const {}).keys,
      ...(_decksStrings[norm] ?? const {}).keys,
      ...(_studyStrings[norm] ?? const {}).keys,
      ...(_settingsStrings[norm] ?? const {}).keys,
      ...(_leagueStatsStrings[norm] ?? const {}).keys,
      ...(_proStrings[norm] ?? const {}).keys,
      ...(_tutorialStrings[norm] ?? const {}).keys,
    };
  }

  @visibleForTesting
  static String rawExtraValue(String code, String key) {
    final norm = normalizeCode(code);
    return _extraStrings[norm]?[key] ??
        _decksStrings[norm]?[key] ??
        _studyStrings[norm]?[key] ??
        _settingsStrings[norm]?[key] ??
        _leagueStatsStrings[norm]?[key] ??
        _proStrings[norm]?[key] ??
        _tutorialStrings[norm]?[key] ??
        '';
  }

  // Navigation
  String get navHome => tr('nav_home');
  String get navDecks => tr('nav_decks');
  String get navLeague => tr('nav_league');
  String get navStats => tr('nav_stats');
  String get navProfile => tr('nav_profile');

  // Settings
  String get settingsTitle => tr('settings_title');
  String get languageSectionTitle => tr('language_section_title');
  String get languageTileTitle => tr('language_tile_title');
  String get autoDetectLocale => tr('auto_detect_locale');
  String get autoDetectLocaleSub => tr('auto_detect_locale_sub');
  String get appearanceSectionTitle => tr('appearance_section_title');
  String get themeLight => tr('theme_light');
  String get themeLightSub => tr('theme_light_sub');
  String get themeTwilight => tr('theme_twilight');
  String get themeTwilightSub => tr('theme_twilight_sub');
  String get themeDark => tr('theme_dark');
  String get themeDarkSub => tr('theme_dark_sub');
  String get themeAutoTime => tr('theme_auto_time');
  String get themeAutoTimeSub => tr('theme_auto_time_sub');
  String get themeSystem => tr('theme_system');
  String get themeSystemSub => tr('theme_system_sub');
  String get aiSectionTitle => tr('ai_section_title');
  String get aiQuotaTitle => tr('ai_quota_title');
  String get dataBackupTitle => tr('data_backup_title');
  String get cloudSyncTitle => tr('cloud_sync_title');

  // Profile
  String get profileTitle => tr('profile_title');
  String get editPublicProfile => tr('edit_public_profile');
  String get selectCountryFlag => tr('select_country_flag');
  String get selectPersona => tr('select_persona');
  String get displayNameLabel => tr('display_name_label');
  String get bioLabel => tr('bio_label');
  String get save => tr('save');
  String get cancel => tr('cancel');
  String get inboxTooltip => tr('inbox_tooltip');
  String get settingsTooltip => tr('settings_tooltip');

  // Dashboard
  String get greetingTitle => tr('greeting_title');
  String get greetingSubtitle => tr('greeting_subtitle');
  String get todayLabel => tr('today_label');
  String get doneBadge => tr('done_badge');
  String get totalCardsLabel => tr('total_cards_label');
  String get recentDecksTitle => tr('recent_decks_title');
  String get seeAll => tr('see_all');
  String get cardsDueSuffix => tr('cards_due_suffix');
  String get masteredSuffix => tr('mastered_suffix');
  String get createDeck => tr('create_deck');

  // Decks / Library
  String get newDeck => tr('new_deck');
  String get searchDecksHint => tr('search_decks_hint');

  // League
  String get leagueTitle => tr('league_title');
  String get leaguePageTitle => tr('league_page_title');
  String get leagueMysteryPill => tr('league_mystery_pill');
  String get leagueSpectator => tr('league_spectator');
  String get leagueExamDone => tr('league_exam_done');
  String get leagueExamPending => tr('league_exam_pending');
  String get leagueScoreHiddenHint => tr('league_score_hidden_hint');
  String get leagueMysteryBanner => tr('league_mystery_banner');
  String get leagueJoinedBtn => tr('league_joined_btn');
  String get leagueJoinBtn => tr('league_join_btn');
  String get leaguePhaseExamOpen => tr('league_phase_exam_open');
  String get leaguePhaseClosed => tr('league_phase_closed');
  String get leaguePhaseBlurred => tr('league_phase_blurred');
  String get leaguePhaseAnnounced => tr('league_phase_announced');
  String get leaguePhasePrep => tr('league_phase_prep');
  String get leagueJoinedStatus => tr('league_joined_status');
  String get leagueNotJoinedStatus => tr('league_not_joined_status');
  String get leagueGuestStatus => tr('league_guest_status');
  String get leaguePrepCol => tr('league_prep_col');
  String get leagueExamCol => tr('league_exam_col');
  String get leagueTotalCol => tr('league_total_col');
  String get leagueYouBadge => tr('league_you_badge');
  String get leagueTapHint => tr('league_tap_hint');
  String get leagueLockedHint => tr('league_locked_hint');
  String get leagueBadgesTitle => tr('league_badges_title');
  String get leagueHeadToHeadTitle => tr('league_head_to_head_title');
  String get leagueCheerTitle => tr('league_cheer_title');
  String get leagueCheerFire => tr('league_cheer_fire');
  String get leagueCheerClap => tr('league_cheer_clap');
  String get leagueCheerTarget => tr('league_cheer_target');
  String get leagueZonePromotion => tr('league_zone_promotion');
  String get leagueZoneSafe => tr('league_zone_safe');
  String get leagueZoneRelegation => tr('league_zone_relegation');
  String get tutorialTitle => tr('tutorial_title');
  String get tutorialSubtitle => tr('tutorial_subtitle');
  String get tutorialPrev => tr('tutorial_prev');
  String get tutorialNext => tr('tutorial_next');
  String get tutorialFinish => tr('tutorial_finish');

  // Statistics
  String get statsTitle => tr('stats_title');

  static const Map<String, Map<String, String>> _strings = {
    'id': {
      'nav_home': 'Beranda',
      'nav_decks': 'Decks',
      'nav_league': 'Peringkat',
      'nav_stats': 'Statistik',
      'nav_profile': 'Profil',
      'settings_title': 'Pengaturan',
      'language_section_title': 'Bahasa Aplikasi',
      'language_tile_title': 'Bahasa Antarmuka',
      'auto_detect_locale': 'Deteksi Otomatis Negara & Bahasa',
      'auto_detect_locale_sub': 'Sesuaikan bendera dan bahasa dari perangkat',
      'appearance_section_title': 'Tampilan',
      'theme_light': 'Terang',
      'theme_light_sub': 'Nature Bright dengan latar cerah',
      'theme_twilight': 'Sore / Senja',
      'theme_twilight_sub': 'Nuansa golden hour dengan latar lembayung hangat',
      'theme_dark': 'Gelap',
      'theme_dark_sub': 'Mode malam dengan warna Nature',
      'theme_auto_time': 'Otomatis sesuai waktu',
      'theme_auto_time_sub':
          'Pagi Terang (06:00) • Sore Senja (15:00) • Malam (18:30)',
      'theme_system': 'Sesuai sistem',
      'theme_system_sub': 'Ikuti pengaturan tampilan perangkat',
      'ai_section_title': 'Kecerdasan Buatan (AI) & Kuota',
      'ai_quota_title': 'Status Kuota AI Harian',
      'data_backup_title': 'Data & Cadangan',
      'cloud_sync_title': 'Sinkronisasi Cloud (Multi-Device)',
      'profile_title': 'Profil',
      'edit_public_profile': 'Edit Profil Publik',
      'select_country_flag': 'Pilih Negara / Bendera',
      'select_persona': 'Pilih Karakter / Bidang Profil',
      'display_name_label': 'Nama Tampilan',
      'bio_label': 'Bio Singkat',
      'save': 'Simpan',
      'cancel': 'Batal',
      'inbox_tooltip': 'Kotak Masuk',
      'settings_tooltip': 'Pengaturan Sistem',
      'greeting_title': 'Halo, Pembelajar!',
      'greeting_subtitle': 'Siap menaklukkan target hafalan hari ini?',
      'today_label': 'Hari Ini',
      'done_badge': 'SELESAI',
      'total_cards_label': 'Total Kartu',
      'recent_decks_title': 'Deck Terbaru',
      'see_all': 'Lihat Semua',
      'cards_due_suffix': 'Kartu Tersisa',
      'mastered_suffix': 'Dikuasai',
      'create_deck': 'Buat Deck',
      'new_deck': 'Deck Baru',
      'search_decks_hint': 'Cari deck atau kartu...',
      'league_title': 'Liga Mingguan',
      'league_page_title': 'Peringkat Liga',
      'league_mystery_pill': 'Misteri 🔒',
      'league_spectator': 'Penonton',
      'league_exam_done': 'Sudah Ujian ✓',
      'league_exam_pending': 'Belum Ujian',
      'league_score_hidden_hint': 'Skor & peringkat dibuka Minggu 16:00',
      'league_mystery_banner': 'Urutan diacak • Skor dibuka Minggu 16:00',
      'league_joined_btn': 'Terdaftar ✓',
      'league_join_btn': 'Ikuti Liga',
      'league_phase_exam_open': 'Ujian Liga Sedang Dibuka!',
      'league_phase_closed': 'Ujian Telah Ditutup (15:30)',
      'league_phase_blurred': 'Penentuan Juara & Hadiah!',
      'league_phase_announced': 'Peringkat Minggu Ini Diumumkan!',
      'league_phase_prep': 'Fase Pendaftaran & Persiapan',
      'league_joined_status': 'Kamu terdaftar sebagai peserta minggu ini.',
      'league_not_joined_status':
          'Belum ikut liga minggu ini (tetap bisa memantau peserta).',
      'league_guest_status':
          'Mode Penonton • Masuk akun untuk mengikuti Liga mingguan.',
      'league_prep_col': 'Persiapan',
      'league_exam_col': 'Ujian AI',
      'league_total_col': 'Total Skor',
      'league_you_badge': 'Kamu',
      'league_tap_hint': 'Ketuk untuk lihat profil',
      'league_locked_hint': 'Dikunci s.d. 16:00',
      'league_badges_title': 'Lencana Pencapaian',
      'league_head_to_head_title': 'Perbandingan dengan Kamu',
      'league_cheer_title': 'Kirim Semangat',
      'league_cheer_fire': '🔥 Semangat!',
      'league_cheer_clap': '👏 Keren!',
      'league_cheer_target': '🎯 Siap Duel!',
      'league_zone_promotion': '🏆 Zona Juara / Promosi',
      'league_zone_safe': '🛡️ Zona Aman',
      'league_zone_relegation': '⚠️ Zona Degradasi',
      'tutorial_title': 'Panduan Penggunaan Recall',
      'tutorial_subtitle': 'Pelajari langkah mudah menguasai hafalanmu',
      'tutorial_prev': 'Sebelumnya',
      'tutorial_next': 'Lanjut',
      'tutorial_finish': 'Mengerti',
      'stats_title': 'Statistik',
    },
    'en': {
      'nav_home': 'Home',
      'nav_decks': 'Decks',
      'nav_league': 'League',
      'nav_stats': 'Stats',
      'nav_profile': 'Profile',
      'settings_title': 'Settings',
      'language_section_title': 'App Language',
      'language_tile_title': 'Interface Language',
      'auto_detect_locale': 'Auto-Detect Country & Language',
      'auto_detect_locale_sub': 'Match flag and language from device locale',
      'appearance_section_title': 'Appearance',
      'theme_light': 'Light',
      'theme_light_sub': 'Nature Bright with light background',
      'theme_twilight': 'Twilight',
      'theme_twilight_sub': 'Warm golden hour atmosphere',
      'theme_dark': 'Dark',
      'theme_dark_sub': 'Night mode with Nature colors',
      'theme_auto_time': 'Auto by time',
      'theme_auto_time_sub':
          'Morning (06:00) • Twilight (15:00) • Night (18:30)',
      'theme_system': 'System default',
      'theme_system_sub': 'Follow device display settings',
      'ai_section_title': 'Artificial Intelligence (AI) & Quota',
      'ai_quota_title': 'Daily AI Quota Status',
      'data_backup_title': 'Data & Backup',
      'cloud_sync_title': 'Cloud Sync (Multi-Device)',
      'profile_title': 'Profile',
      'edit_public_profile': 'Edit Public Profile',
      'select_country_flag': 'Select Country / Flag',
      'select_persona': 'Choose Character / Field',
      'display_name_label': 'Display Name',
      'bio_label': 'Short Bio',
      'save': 'Save',
      'cancel': 'Cancel',
      'inbox_tooltip': 'Inbox',
      'settings_tooltip': 'System Settings',
      'greeting_title': 'Hello, Learner!',
      'greeting_subtitle': 'Ready to conquer today’s memory goals?',
      'today_label': 'Today',
      'done_badge': 'DONE',
      'total_cards_label': 'Total Cards',
      'recent_decks_title': 'Recent Decks',
      'see_all': 'See All',
      'cards_due_suffix': 'Cards Due',
      'mastered_suffix': 'Mastered',
      'create_deck': 'Create Deck',
      'new_deck': 'New Deck',
      'search_decks_hint': 'Search decks or cards...',
      'league_title': 'Weekly League',
      'league_page_title': 'League Standings',
      'league_mystery_pill': 'Mystery 🔒',
      'league_spectator': 'Spectator',
      'league_exam_done': 'Exam Done ✓',
      'league_exam_pending': 'Not Taken',
      'league_score_hidden_hint': 'Scores & ranks reveal Sunday 16:00',
      'league_mystery_banner': 'Order shuffled • Scores reveal Sunday 16:00',
      'league_joined_btn': 'Joined ✓',
      'league_join_btn': 'Join League',
      'league_phase_exam_open': 'League Exam is Open!',
      'league_phase_closed': 'Exam Closed (15:30)',
      'league_phase_blurred': 'Determining Winners & Rewards!',
      'league_phase_announced': 'Weekly Standings Announced!',
      'league_phase_prep': 'Registration & Prep Phase',
      'league_joined_status': 'You are registered for this week’s league.',
      'league_not_joined_status':
          'Not joined this week (you can still spectate).',
      'league_guest_status':
          'Spectator Mode • Sign in to join the Weekly League.',
      'league_prep_col': 'Prep',
      'league_exam_col': 'AI Exam',
      'league_total_col': 'Total Score',
      'league_you_badge': 'You',
      'league_tap_hint': 'Tap to view profile',
      'league_locked_hint': 'Locked until 16:00',
      'league_badges_title': 'Achievement Badges',
      'league_head_to_head_title': 'Head-to-Head vs You',
      'league_cheer_title': 'Send Kudos',
      'league_cheer_fire': '🔥 Keep Going!',
      'league_cheer_clap': '👏 Awesome!',
      'league_cheer_target': '🎯 Friendly Duel!',
      'league_zone_promotion': '🏆 Promotion Zone',
      'league_zone_safe': '🛡️ Safe Zone',
      'league_zone_relegation': '⚠️ Demotion Zone',
      'tutorial_title': 'Recall User Guide',
      'tutorial_subtitle': 'Quick steps to master your flashcards',
      'tutorial_prev': 'Previous',
      'tutorial_next': 'Next',
      'tutorial_finish': 'Got It',
      'stats_title': 'Statistics',
    },
    'ja': {
      'nav_home': 'ホーム',
      'nav_decks': 'デッキ',
      'nav_league': 'リーグ',
      'nav_stats': '統計',
      'nav_profile': 'プロフィール',
      'settings_title': '設定',
      'language_section_title': 'アプリ言語',
      'language_tile_title': '表示言語',
      'auto_detect_locale': '国と言語を自動検出',
      'auto_detect_locale_sub': '端末の設定から国旗と言語を自動設定',
      'appearance_section_title': '外観',
      'theme_light': 'ライト',
      'theme_light_sub': '明るい背景のNature Bright',
      'theme_twilight': '夕暮れ',
      'theme_twilight_sub': '温かみのあるゴールデンアワー',
      'theme_dark': 'ダーク',
      'theme_dark_sub': 'Natureカラーのナイトモード',
      'theme_auto_time': '時間帯で自動切替',
      'theme_auto_time_sub': '朝 (06:00) • 夕方 (15:00) • 夜 (18:30)',
      'theme_system': 'システム設定に従う',
      'theme_system_sub': '端末の表示設定に合わせる',
      'ai_section_title': 'AI・クォータ',
      'ai_quota_title': '1日のAI利用枠',
      'data_backup_title': 'データとバックアップ',
      'cloud_sync_title': 'クラウド同期 (マルチデバイス)',
      'profile_title': 'プロフィール',
      'edit_public_profile': '公開プロフィールを編集',
      'select_country_flag': '国・国旗を選択',
      'select_persona': 'キャラクター・分野を選択',
      'display_name_label': '表示名',
      'bio_label': '自己紹介',
      'save': '保存',
      'cancel': 'キャンセル',
      'inbox_tooltip': '受信箱',
      'settings_tooltip': 'システム設定',
      'greeting_title': 'こんにちは、学習者さん！',
      'greeting_subtitle': '今日の目標を達成する準備はできましたか？',
      'today_label': '今日',
      'done_badge': '完了',
      'total_cards_label': '総カード数',
      'recent_decks_title': '最近のデッキ',
      'see_all': 'すべて表示',
      'cards_due_suffix': '枚の復習待ち',
      'mastered_suffix': '習得済み',
      'create_deck': 'デッキ作成',
      'new_deck': '新規デッキ',
      'search_decks_hint': 'デッキやカードを検索...',
      'league_title': '週間リーグ',
      'league_page_title': 'リーグ順位表',
      'league_mystery_pill': 'シークレット 🔒',
      'league_spectator': '観戦中',
      'league_exam_done': '試験完了 ✓',
      'league_exam_pending': '未受験',
      'league_score_hidden_hint': 'スコアと順位は日曜16:00に公開',
      'league_mystery_banner': '順番はランダム • 日曜16:00にスコア公開',
      'league_joined_btn': '参加済み ✓',
      'league_join_btn': 'リーグに参加',
      'league_phase_exam_open': 'リーグ試験が開催中です！',
      'league_phase_closed': '試験終了 (15:30)',
      'league_phase_blurred': '優勝者と報酬を集計中！',
      'league_phase_announced': '今週の順位が発表されました！',
      'league_phase_prep': '登録・準備フェーズ',
      'league_joined_status': '今週のリーグに参加登録済みです。',
      'league_not_joined_status': '今週は未参加です（観戦は可能）。',
      'league_guest_status': '観戦モード • 参加するにはログインしてください。',
      'league_prep_col': '準備',
      'league_exam_col': 'AI試験',
      'league_total_col': '合計点',
      'league_you_badge': 'あなた',
      'league_tap_hint': 'タップしてプロフィール表示',
      'league_locked_hint': '16:00までロック中',
      'league_badges_title': '獲得バッジ',
      'league_head_to_head_title': 'あなたとの比較',
      'league_cheer_title': '応援を送る',
      'league_cheer_fire': '🔥 ファイト！',
      'league_cheer_clap': '👏 すごい！',
      'league_cheer_target': '🎯 勝負だ！',
      'league_zone_promotion': '🏆 昇格ゾーン',
      'league_zone_safe': '🛡️ 残留ゾーン',
      'league_zone_relegation': '⚠️ 降格ゾーン',
      'tutorial_title': 'Recall 使い方ガイド',
      'tutorial_subtitle': '効率的に暗記を進めるステップ',
      'tutorial_prev': '前へ',
      'tutorial_next': '次へ',
      'tutorial_finish': '完了',
      'stats_title': '統計',
    },
    'ko': {
      'nav_home': '홈',
      'nav_decks': '덱',
      'nav_league': '리그',
      'nav_stats': '통계',
      'nav_profile': '프로필',
      'settings_title': '설정',
      'language_section_title': '앱 언어',
      'language_tile_title': '인터페이스 언어',
      'auto_detect_locale': '국가 및 언어 자동 감지',
      'auto_detect_locale_sub': '기기 설정에 맞춰 국기와 언어 적용',
      'appearance_section_title': '테마',
      'theme_light': '라이트',
      'theme_light_sub': '밝은 배경의 Nature Bright',
      'theme_twilight': '노을',
      'theme_twilight_sub': '따뜻한 골든 아워 감성',
      'theme_dark': '다크',
      'theme_dark_sub': 'Nature 컬러 다크 모드',
      'theme_auto_time': '시간대별 자동 전환',
      'theme_auto_time_sub': '아침 (06:00) • 노을 (15:00) • 밤 (18:30)',
      'theme_system': '시스템 설정',
      'theme_system_sub': '기기 화면 설정 따르기',
      'ai_section_title': '인공지능(AI) 및 할당량',
      'ai_quota_title': '일일 AI 할당량 상태',
      'data_backup_title': '데이터 및 백업',
      'cloud_sync_title': '클라우드 동기화 (멀티 기기)',
      'profile_title': '프로필',
      'edit_public_profile': '공개 프로필 수정',
      'select_country_flag': '국가 / 국기 선택',
      'select_persona': '캐릭터 / 분야 선택',
      'display_name_label': '표시 이름',
      'bio_label': '짧은 소개',
      'save': '저장',
      'cancel': '취소',
      'inbox_tooltip': '받은 편지함',
      'settings_tooltip': '시스템 설정',
      'greeting_title': '안녕하세요, 학습자님!',
      'greeting_subtitle': '오늘의 암기 목표를 달성할 준비가 되셨나요?',
      'today_label': '오늘',
      'done_badge': '완료',
      'total_cards_label': '전체 카드',
      'recent_decks_title': '최근 덱',
      'see_all': '모두 보기',
      'cards_due_suffix': '장 복습 예정',
      'mastered_suffix': '마스터함',
      'create_deck': '덱 만들기',
      'new_deck': '새 덱',
      'search_decks_hint': '덱 또는 카드 검색...',
      'league_title': '주간 리그',
      'league_page_title': '리그 순위',
      'league_mystery_pill': '비밀 🔒',
      'league_spectator': '관전자',
      'league_exam_done': '시험 완료 ✓',
      'league_exam_pending': '미응시',
      'league_score_hidden_hint': '점수 및 순위는 일요일 16:00 공개',
      'league_mystery_banner': '순서 무작위 • 일요일 16:00 점수 공개',
      'league_joined_btn': '참가 완료 ✓',
      'league_join_btn': '리그 참가',
      'league_phase_exam_open': '리그 시험이 열렸습니다!',
      'league_phase_closed': '시험 마감 (15:30)',
      'league_phase_blurred': '우승자 및 보상 집계 중!',
      'league_phase_announced': '이번 주 순위가 발표되었습니다!',
      'league_phase_prep': '등록 및 준비 단계',
      'league_joined_status': '이번 주 리그에 참가 등록되었습니다.',
      'league_not_joined_status': '이번 주 미참가 (관전은 가능합니다).',
      'league_guest_status': '관전자 모드 • 리그에 참가하려면 로그인하세요.',
      'league_prep_col': '준비',
      'league_exam_col': 'AI 시험',
      'league_total_col': '총점',
      'league_you_badge': '나',
      'league_tap_hint': '탭하여 프로필 보기',
      'league_locked_hint': '16:00까지 잠금',
      'league_badges_title': '달성 배지',
      'league_head_to_head_title': '나와의 비교',
      'league_cheer_title': '응원 보내기',
      'league_cheer_fire': '🔥 파이팅!',
      'league_cheer_clap': '👏 대단해요!',
      'league_cheer_target': '🎯 선의의 대결!',
      'league_zone_promotion': '🏆 승급 구간',
      'league_zone_safe': '🛡️ 잔류 구간',
      'league_zone_relegation': '⚠️ 강등 구간',
      'tutorial_title': 'Recall 사용 가이드',
      'tutorial_subtitle': '효과적인 암기를 위한 핵심 단계',
      'tutorial_prev': '이전',
      'tutorial_next': '다음',
      'tutorial_finish': '완료',
      'stats_title': '통계',
    },
    'ar': {
      'nav_home': 'الرئيسية',
      'nav_decks': 'المجموعات',
      'nav_league': 'الدوري',
      'nav_stats': 'الإحصائيات',
      'nav_profile': 'الملف الشخصي',
      'settings_title': 'الإعدادات',
      'language_section_title': 'لغة التطبيق',
      'language_tile_title': 'لغة الواجهة',
      'auto_detect_locale': 'تحديد الدولة واللغة تلقائيًا',
      'auto_detect_locale_sub': 'مطابقة العلم واللغة مع إعدادات الجهاز',
      'appearance_section_title': 'المظهر',
      'theme_light': 'فاتح',
      'theme_light_sub': 'مظهر طبيعي مشرق',
      'theme_twilight': 'الغسق',
      'theme_twilight_sub': 'أجواء دافئة وقت الغروب',
      'theme_dark': 'داكن',
      'theme_dark_sub': 'الوضع الليلي بألوان Nature',
      'theme_auto_time': 'تلقائي حسب الوقت',
      'theme_auto_time_sub':
          'صباحًا (06:00) • مساءً (15:00) • ليلاً (18:30)',
      'theme_system': 'افتراضي النظام',
      'theme_system_sub': 'اتباع إعدادات مظهر الجهاز',
      'ai_section_title': 'الذكاء الاصطناعي والحصة',
      'ai_quota_title': 'حصة الذكاء الاصطناعي اليومية',
      'data_backup_title': 'البيانات والنسخ الاحتياطي',
      'cloud_sync_title': 'المزامنة السحابية',
      'profile_title': 'الملف الشخصي',
      'edit_public_profile': 'تعديل الملف العام',
      'select_country_flag': 'اختر الدولة / العلم',
      'select_persona': 'اختر الشخصية / المجال',
      'display_name_label': 'الاسم المعروض',
      'bio_label': 'نبذة مختصرة',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'inbox_tooltip': 'صندوق الوارد',
      'settings_tooltip': 'إعدادات النظام',
      'greeting_title': 'مرحبًا أيها المتعلم!',
      'greeting_subtitle': 'هل أنت مستعد لتحقيق أهداف الحفظ اليوم؟',
      'today_label': 'اليوم',
      'done_badge': 'مكتمل',
      'total_cards_label': 'إجمالي البطاقات',
      'recent_decks_title': 'المجموعات الأخيرة',
      'see_all': 'عرض الكل',
      'cards_due_suffix': 'بطاقات للمراجعة',
      'mastered_suffix': 'متقنة',
      'create_deck': 'إنشاء مجموعة',
      'new_deck': 'مجموعة جديدة',
      'search_decks_hint': 'ابحث عن مجموعة أو بطاقة...',
      'league_title': 'الدوري الأسبوعي',
      'league_page_title': 'ترتيب الدوري',
      'league_mystery_pill': 'سري 🔒',
      'league_spectator': 'مشاهد',
      'league_exam_done': 'تم الاختبار ✓',
      'league_exam_pending': 'لم يختبر بعد',
      'league_score_hidden_hint': 'تُكشف النتائج والترتيب الأحد 16:00',
      'league_mystery_banner': 'ترتيب عشوائي • تُكشف النتائج الأحد 16:00',
      'league_joined_btn': 'مسجل ✓',
      'league_join_btn': 'انضم للدوري',
      'league_phase_exam_open': 'اختبار الدوري مفتوح الآن!',
      'league_phase_closed': 'أُغلق الاختبار (15:30)',
      'league_phase_blurred': 'تحديد الفائزين والجوائز!',
      'league_phase_announced': 'تم إعلان ترتيب هذا الأسبوع!',
      'league_phase_prep': 'مرحلة التسجيل والتحضير',
      'league_joined_status': 'أنت مسجل كمشارك هذا الأسبوع.',
      'league_not_joined_status': 'لم تنضم هذا الأسبوع (يمكنك المشاهدة).',
      'league_guest_status': 'وضع المشاهد • سجل الدخول للمشاركة في الدوري.',
      'league_prep_col': 'التحضير',
      'league_exam_col': 'اختبار AI',
      'league_total_col': 'المجموع',
      'league_you_badge': 'أنت',
      'league_tap_hint': 'اضغط لعرض الملف الشخصي',
      'league_locked_hint': 'مقفل حتى 16:00',
      'league_badges_title': 'شارات الإنجاز',
      'league_head_to_head_title': 'مقارنة معك',
      'league_cheer_title': 'أرسل تشجيعًا',
      'league_cheer_fire': '🔥 واصل!',
      'league_cheer_clap': '👏 رائع!',
      'league_cheer_target': '🎯 تحدي ودي!',
      'league_zone_promotion': '🏆 منطقة الصعود',
      'league_zone_safe': '🛡️ منطقة الأمان',
      'league_zone_relegation': '⚠️ منطقة الهبوط',
      'tutorial_title': 'دليل استخدام Recall',
      'tutorial_subtitle': 'خطوات سريعة لإتقان الحفظ',
      'tutorial_prev': 'السابق',
      'tutorial_next': 'التالي',
      'tutorial_finish': 'فهمت',
      'stats_title': 'الإحصائيات',
    },
    'zh': {
      'nav_home': '首页',
      'nav_decks': '牌组',
      'nav_league': '联赛',
      'nav_stats': '统计',
      'nav_profile': '个人资料',
      'settings_title': '设置',
      'language_section_title': '应用语言',
      'language_tile_title': '界面语言',
      'auto_detect_locale': '自动检测国家与语言',
      'auto_detect_locale_sub': '根据设备地区自动匹配国旗和语言',
      'appearance_section_title': '外观',
      'theme_light': '浅色',
      'theme_light_sub': '清新明亮的 Nature 主题',
      'theme_twilight': '暮色',
      'theme_twilight_sub': '温暖的黄金时刻氛围',
      'theme_dark': '深色',
      'theme_dark_sub': 'Nature 配色夜间模式',
      'theme_auto_time': '按时间自动切换',
      'theme_auto_time_sub': '早晨 (06:00) • 傍晚 (15:00) • 夜晚 (18:30)',
      'theme_system': '跟随系统',
      'theme_system_sub': '跟随设备显示设置',
      'ai_section_title': '人工智能 (AI) 与额度',
      'ai_quota_title': '每日 AI 额度状态',
      'data_backup_title': '数据与备份',
      'cloud_sync_title': '云端同步 (多设备)',
      'profile_title': '个人资料',
      'edit_public_profile': '编辑公开资料',
      'select_country_flag': '选择国家 / 国旗',
      'select_persona': '选择角色 / 领域',
      'display_name_label': '显示名称',
      'bio_label': '简短简介',
      'save': '保存',
      'cancel': '取消',
      'inbox_tooltip': '收件箱',
      'settings_tooltip': '系统设置',
      'greeting_title': '你好，学习者！',
      'greeting_subtitle': '准备好完成今天的记忆目标了吗？',
      'today_label': '今天',
      'done_badge': '已完成',
      'total_cards_label': '总卡片数',
      'recent_decks_title': '最近牌组',
      'see_all': '查看全部',
      'cards_due_suffix': '张待复习',
      'mastered_suffix': '已掌握',
      'create_deck': '创建牌组',
      'new_deck': '新建牌组',
      'search_decks_hint': '搜索牌组或卡片...',
      'league_title': '每周联赛',
      'league_page_title': '联赛排行榜',
      'league_mystery_pill': '保密 🔒',
      'league_spectator': '观战者',
      'league_exam_done': '已完成考试 ✓',
      'league_exam_pending': '未参加考试',
      'league_score_hidden_hint': '分数与排名将于周日 16:00 公布',
      'league_mystery_banner': '顺序随机 • 周日 16:00 公布分数',
      'league_joined_btn': '已加入 ✓',
      'league_join_btn': '加入联赛',
      'league_phase_exam_open': '联赛考试正在进行中！',
      'league_phase_closed': '考试已结束 (15:30)',
      'league_phase_blurred': '正在结算冠军与奖励！',
      'league_phase_announced': '本周排名已公布！',
      'league_phase_prep': '报名与准备阶段',
      'league_joined_status': '你已报名参加本周联赛。',
      'league_not_joined_status': '本周未参加（仍可观战）。',
      'league_guest_status': '观战模式 • 登录后即可参加每周联赛。',
      'league_prep_col': '准备分',
      'league_exam_col': 'AI 考试',
      'league_total_col': '总分',
      'league_you_badge': '你',
      'league_tap_hint': '点击查看资料',
      'league_locked_hint': '锁定至 16:00',
      'league_badges_title': '成就徽章',
      'league_head_to_head_title': '与你对比',
      'league_cheer_title': '发送鼓励',
      'league_cheer_fire': '🔥 加油！',
      'league_cheer_clap': '👏 太棒了！',
      'league_cheer_target': '🎯 友好挑战！',
      'league_zone_promotion': '🏆 晋级区',
      'league_zone_safe': '🛡️ 安全区',
      'league_zone_relegation': '⚠️ 降级区',
      'tutorial_title': 'Recall 使用指南',
      'tutorial_subtitle': '高效掌握记忆卡片的简单步骤',
      'tutorial_prev': '上一步',
      'tutorial_next': '下一步',
      'tutorial_finish': '明白了',
      'stats_title': '统计',
    },
    'es': {
      'nav_home': 'Inicio',
      'nav_decks': 'Mazos',
      'nav_league': 'Liga',
      'nav_stats': 'Estadísticas',
      'nav_profile': 'Perfil',
      'settings_title': 'Ajustes',
      'language_section_title': 'Idioma de la app',
      'language_tile_title': 'Idioma de interfaz',
      'auto_detect_locale': 'Detectar país e idioma automáticamente',
      'auto_detect_locale_sub': 'Ajustar bandera e idioma según el dispositivo',
      'appearance_section_title': 'Apariencia',
      'theme_light': 'Claro',
      'theme_light_sub': 'Nature Bright con fondo claro',
      'theme_twilight': 'Atardecer',
      'theme_twilight_sub': 'Ambiente cálido de hora dorada',
      'theme_dark': 'Oscuro',
      'theme_dark_sub': 'Modo noche con colores Nature',
      'theme_auto_time': 'Automático por hora',
      'theme_auto_time_sub':
          'Mañana (06:00) • Tarde (15:00) • Noche (18:30)',
      'theme_system': 'Según el sistema',
      'theme_system_sub': 'Seguir configuración del dispositivo',
      'ai_section_title': 'Inteligencia Artificial (IA) y Cuota',
      'ai_quota_title': 'Estado de cuota IA diaria',
      'data_backup_title': 'Datos y Respaldo',
      'cloud_sync_title': 'Sincronización en la nube',
      'profile_title': 'Perfil',
      'edit_public_profile': 'Editar perfil público',
      'select_country_flag': 'Elegir país / bandera',
      'select_persona': 'Elegir personaje / área',
      'display_name_label': 'Nombre visible',
      'bio_label': 'Biografía corta',
      'save': 'Guardar',
      'cancel': 'Cancelar',
      'inbox_tooltip': 'Bandeja de entrada',
      'settings_tooltip': 'Ajustes del sistema',
      'greeting_title': '¡Hola, estudiante!',
      'greeting_subtitle': '¿Listo para superar tus metas de memoria hoy?',
      'today_label': 'Hoy',
      'done_badge': 'LISTO',
      'total_cards_label': 'Total de tarjetas',
      'recent_decks_title': 'Mazos recientes',
      'see_all': 'Ver todo',
      'cards_due_suffix': 'tarjetas pendientes',
      'mastered_suffix': 'dominadas',
      'create_deck': 'Crear mazo',
      'new_deck': 'Nuevo mazo',
      'search_decks_hint': 'Buscar mazos o tarjetas...',
      'league_title': 'Liga Semanal',
      'league_page_title': 'Clasificación de Liga',
      'league_mystery_pill': 'Misterio 🔒',
      'league_spectator': 'Espectador',
      'league_exam_done': 'Examen hecho ✓',
      'league_exam_pending': 'Sin examen',
      'league_score_hidden_hint': 'Puntuación y ranking el domingo a las 16:00',
      'league_mystery_banner': 'Orden aleatorio • Puntos el domingo 16:00',
      'league_joined_btn': 'Inscrito ✓',
      'league_join_btn': 'Unirse a la liga',
      'league_phase_exam_open': '¡El examen de liga está abierto!',
      'league_phase_closed': 'Examen cerrado (15:30)',
      'league_phase_blurred': '¡Calculando ganadores y premios!',
      'league_phase_announced': '¡Clasificación semanal anunciada!',
      'league_phase_prep': 'Fase de registro y preparación',
      'league_joined_status': 'Estás inscrito en la liga de esta semana.',
      'league_not_joined_status':
          'No inscrito esta semana (puedes observar).',
      'league_guest_status': 'Modo espectador • Inicia sesión para unirte.',
      'league_prep_col': 'Prep.',
      'league_exam_col': 'Examen IA',
      'league_total_col': 'Total',
      'league_you_badge': 'Tú',
      'league_tap_hint': 'Toca para ver perfil',
      'league_locked_hint': 'Bloqueado hasta 16:00',
      'league_badges_title': 'Insignias de logro',
      'league_head_to_head_title': 'Cara a cara contigo',
      'league_cheer_title': 'Enviar ánimo',
      'league_cheer_fire': '🔥 ¡Ánimo!',
      'league_cheer_clap': '👏 ¡Genial!',
      'league_cheer_target': '🎯 ¡Duelo amistoso!',
      'league_zone_promotion': '🏆 Zona de ascenso',
      'league_zone_safe': '🛡️ Zona segura',
      'league_zone_relegation': '⚠️ Zona de descenso',
      'tutorial_title': 'Guía de uso de Recall',
      'tutorial_subtitle': 'Pasos rápidos para dominar tus tarjetas',
      'tutorial_prev': 'Anterior',
      'tutorial_next': 'Siguiente',
      'tutorial_finish': 'Entendido',
      'stats_title': 'Estadísticas',
    },
    'de': {
      'nav_home': 'Start',
      'nav_decks': 'Stapel',
      'nav_league': 'Liga',
      'nav_stats': 'Statistik',
      'nav_profile': 'Profil',
      'settings_title': 'Einstellungen',
      'language_section_title': 'App-Sprache',
      'language_tile_title': 'Oberflächensprache',
      'auto_detect_locale': 'Land & Sprache automatisch erkennen',
      'auto_detect_locale_sub': 'Flagge und Sprache vom Gerät übernehmen',
      'appearance_section_title': 'Darstellung',
      'theme_light': 'Hell',
      'theme_light_sub': 'Nature Bright mit hellem Hintergrund',
      'theme_twilight': 'Abendrot',
      'theme_twilight_sub': 'Warme Golden-Hour-Atmosphäre',
      'theme_dark': 'Dunkel',
      'theme_dark_sub': 'Nachtmodus mit Nature-Farben',
      'theme_auto_time': 'Automatisch nach Uhrzeit',
      'theme_auto_time_sub':
          'Morgen (06:00) • Abend (15:00) • Nacht (18:30)',
      'theme_system': 'Systemstandard',
      'theme_system_sub': 'Geräteeinstellungen folgen',
      'ai_section_title': 'Künstliche Intelligenz (KI) & Kontingent',
      'ai_quota_title': 'Tägliches KI-Kontingent',
      'data_backup_title': 'Daten & Sicherung',
      'cloud_sync_title': 'Cloud-Synchronisierung',
      'profile_title': 'Profil',
      'edit_public_profile': 'Öffentliches Profil bearbeiten',
      'select_country_flag': 'Land / Flagge wählen',
      'select_persona': 'Charakter / Bereich wählen',
      'display_name_label': 'Anzeigename',
      'bio_label': 'Kurze Bio',
      'save': 'Speichern',
      'cancel': 'Abbrechen',
      'inbox_tooltip': 'Posteingang',
      'settings_tooltip': 'Systemeinstellungen',
      'greeting_title': 'Hallo, Lernender!',
      'greeting_subtitle': 'Bereit, deine heutigen Lernziele zu erreichen?',
      'today_label': 'Heute',
      'done_badge': 'FERTIG',
      'total_cards_label': 'Karten gesamt',
      'recent_decks_title': 'Aktuelle Stapel',
      'see_all': 'Alle ansehen',
      'cards_due_suffix': 'Karten fällig',
      'mastered_suffix': 'gemeistert',
      'create_deck': 'Stapel erstellen',
      'new_deck': 'Neuer Stapel',
      'search_decks_hint': 'Stapel oder Karten suchen...',
      'league_title': 'Wöchentliche Liga',
      'league_page_title': 'Liga-Rangliste',
      'league_mystery_pill': 'Geheim 🔒',
      'league_spectator': 'Zuschauer',
      'league_exam_done': 'Prüfung fertig ✓',
      'league_exam_pending': 'Ausstehend',
      'league_score_hidden_hint': 'Punkte & Rang ab Sonntag 16:00',
      'league_mystery_banner': 'Zufällige Reihenfolge • Enthüllung So 16:00',
      'league_joined_btn': 'Beigetreten ✓',
      'league_join_btn': 'Liga beitreten',
      'league_phase_exam_open': 'Liga-Prüfung ist geöffnet!',
      'league_phase_closed': 'Prüfung beendet (15:30)',
      'league_phase_blurred': 'Gewinner & Preise werden ermittelt!',
      'league_phase_announced': 'Wochenrangliste veröffentlicht!',
      'league_phase_prep': 'Anmelde- & Vorbereitungsphase',
      'league_joined_status': 'Du bist für die Liga dieser Woche angemeldet.',
      'league_not_joined_status':
          'Diese Woche nicht dabei (Zuschauen möglich).',
      'league_guest_status':
          'Zuschauermodus • Melde dich an, um teilzunehmen.',
      'league_prep_col': 'Vorber.',
      'league_exam_col': 'KI-Prüfung',
      'league_total_col': 'Gesamt',
      'league_you_badge': 'Du',
      'league_tap_hint': 'Tippen für Profil',
      'league_locked_hint': 'Gesperrt bis 16:00',
      'league_badges_title': 'Erfolgsabzeichen',
      'league_head_to_head_title': 'Direktvergleich mit dir',
      'league_cheer_title': 'Anfeuern',
      'league_cheer_fire': '🔥 Weiter so!',
      'league_cheer_clap': '👏 Stark!',
      'league_cheer_target': '🎯 Freundschaftsduell!',
      'league_zone_promotion': '🏆 Aufstiegszone',
      'league_zone_safe': '🛡️ Sichere Zone',
      'league_zone_relegation': '⚠️ Abstiegszone',
      'tutorial_title': 'Recall Kurzanleitung',
      'tutorial_subtitle': 'Schnelle Schritte für effektives Lernen',
      'tutorial_prev': 'Zurück',
      'tutorial_next': 'Weiter',
      'tutorial_finish': 'Verstanden',
      'stats_title': 'Statistik',
    },
  };
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recall/app/router.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/core/theme/app_theme.dart';
import 'package:recall/core/widgets/app_wallpaper_background.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';

class RecallApp extends ConsumerStatefulWidget {
  const RecallApp({super.key});

  @override
  ConsumerState<RecallApp> createState() => _RecallAppState();
}

class _RecallAppState extends ConsumerState<RecallApp>
    with WidgetsBindingObserver {
  late final dynamic _router;
  bool _didPrecacheWallpapers = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final isOnboardingDone = ref
        .read(settingsRepositoryProvider)
        .isOnboardingCompleted();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(dailyGoalProvider.notifier)
            .setGoal(ref.read(settingsRepositoryProvider).getDailyReviewGoal());
      }
    });
    _router = createRouter(isOnboardingDone: isOnboardingDone);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(isPremiumProvider.notifier).refreshPremiumStatus();
      if (ref.read(visualThemeProvider) == AppVisualTheme.autoTime) {
        AppColors.applyVisualTheme(AppVisualTheme.autoTime);
        ref.invalidate(themeModeProvider);
        setState(() {});
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecacheWallpapers) return;
    _didPrecacheWallpapers = true;

    const assetsToCache = [
      'image/wallpaper/wallpaper-mode-terang.jpg',
      'image/wallpaper/wallpaper-mode-sore.webp',
      'image/wallpaper/wallpaper-mode-malam.jpg',
      'image/banner/banner-terang.webp',
      'image/banner/banner-sore.webp',
      'image/banner/banner-malam.webp',
      'image/banner/banner-pagi-lebar.webp',
      'image/banner/banner-sore-lebar.webp',
      'image/banner/banner-malam-lebar.webp',
      ...DeckWallpapers.lightDefaults,
      ...DeckWallpapers.darkDefaults,
    ];
    for (final path in assetsToCache) {
      precacheImage(AssetImage(path), context).catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final visualTheme = ref.watch(visualThemeProvider);
    AppColors.applyVisualTheme(visualTheme);
    final themeMode = ref.watch(themeModeProvider);
    final appLocale = ref.watch(appLocaleProvider);
    // Observe themePaletteProvider agar MaterialApp me-rebuild saat palet berganti
    final _ = ref.watch(themePaletteProvider);

    return MaterialApp.router(
      title: 'Recall',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: appLocale,
      supportedLocales: AppLocalizations.supportedLanguages
          .map((lang) => lang.locale)
          .toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
      builder: (context, child) =>
          AppWallpaperBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}

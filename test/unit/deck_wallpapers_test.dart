import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/features/decks/domain/deck_wallpapers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AppColors.applyVisualTheme(AppVisualTheme.light);
  });

  test('default deck wallpaper variants pair light and dark assets', () {
    expect(DeckWallpapers.lightDefaults, hasLength(5));
    expect(DeckWallpapers.darkDefaults, hasLength(5));
    expect(
      DeckWallpapers.forMode(DeckWallpapers.lightDefaults[1], isDark: true),
      DeckWallpapers.darkDefaults[1],
    );
    expect(
      DeckWallpapers.forMode(DeckWallpapers.darkDefaults[4], isDark: false),
      DeckWallpapers.lightDefaults[4],
    );
  });

  test('legacy deck wallpaper paths resolve to available mode assets', () {
    const oldPath =
        'image/default-wallpaper-deck/White_book_icon_on_red_33a58fd9.webp';

    expect(
      DeckWallpapers.forMode(oldPath, isDark: false),
      DeckWallpapers.lightDefaults.first,
    );
    expect(
      DeckWallpapers.forMode(oldPath, isDark: true),
      DeckWallpapers.darkDefaults.first,
    );
  });

  test('twilight mode uses light default deck covers', () {
    AppColors.applyVisualTheme(AppVisualTheme.twilight);

    expect(DeckWallpapers.defaultsFor(true), DeckWallpapers.lightDefaults);
    expect(
      DeckWallpapers.forMode(DeckWallpapers.lightDefaults[1], isDark: true),
      DeckWallpapers.lightDefaults[1],
    );
  });

  test('all mode-specific wallpaper and banner assets are bundled', () async {
    const assets = [
      'image/banner/banner-malam.webp',
      'image/banner/banner-sore.webp',
      'image/banner/banner-terang.webp',
      'image/wallpaper/wallpaper-mode-malam.jpg',
      'image/wallpaper/wallpaper-mode-sore.webp',
      'image/wallpaper/wallpaper-mode-terang.jpg',
      ...DeckWallpapers.lightDefaults,
      ...DeckWallpapers.darkDefaults,
    ];

    for (final asset in assets) {
      expect(await rootBundle.load(asset), isNotNull, reason: asset);
    }
  });
}

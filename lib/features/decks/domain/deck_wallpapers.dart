import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:recall/core/theme/app_colors.dart';

class DeckWallpapers {
  DeckWallpapers._();

  static const List<String> lightDefaults = [
    'image/default-wallpaper-deck/mode-terang/biru.jpg',
    'image/default-wallpaper-deck/mode-terang/hijau.webp',
    'image/default-wallpaper-deck/mode-terang/merah.webp',
    'image/default-wallpaper-deck/mode-terang/oren.webp',
    'image/default-wallpaper-deck/mode-terang/ungu-pink.webp',
  ];

  static const List<String> darkDefaults = [
    'image/default-wallpaper-deck/mode-malam/biru.jpg',
    'image/default-wallpaper-deck/mode-malam/hijau.jpg',
    'image/default-wallpaper-deck/mode-malam/merah.jpg',
    'image/default-wallpaper-deck/mode-malam/oren.jpg',
    'image/default-wallpaper-deck/mode-malam/ungu-pink.jpg',
  ];

  static const List<String> _legacyDefaults = [
    'image/default-wallpaper-deck/White_book_icon_on_red_33a58fd9.webp',
    'image/default-wallpaper-deck/White_book_icon_on_gradient_db96dc15.webp',
    'image/default-wallpaper-deck/Open_book_on_green_gradient_31fbe06c.webp',
    'image/default-wallpaper-deck/Open_book_on_blue_gradient_48bce633.webp',
    'image/default-wallpaper-deck/Open_book_icon_on_gradient_0d53eb6e - Copy.webp',
  ];

  static const List<String> defaults = lightDefaults;

  static List<String> defaultsFor(bool isDark) =>
      (isDark && !AppColors.isTwilight) ? darkDefaults : lightDefaults;

  static String randomDefault() {
    return lightDefaults[Random().nextInt(lightDefaults.length)];
  }

  static String defaultFor(String seed) {
    final hash = seed.codeUnits.fold<int>(
      0,
      (value, character) => value + character,
    );
    return lightDefaults[hash % lightDefaults.length];
  }

  static String forMode(String path, {required bool isDark}) {
    final effectiveDark = isDark && !AppColors.isTwilight;
    final oldIndex = _legacyDefaults.indexOf(path);
    if (oldIndex != -1) {
      return defaultsFor(effectiveDark)[oldIndex];
    }

    final filename = path.split('/').last;
    final extension = filename.endsWith('.jpg') ? '.jpg' : '.webp';
    final name = filename.substring(0, filename.length - extension.length);
    final hasModeFolder =
        path.contains('/mode-terang/') || path.contains('/mode-malam/');
    if (hasModeFolder &&
        (lightDefaults.contains(path) || darkDefaults.contains(path))) {
      final mode = effectiveDark ? 'mode-malam' : 'mode-terang';
      final preferredExtension = name == 'biru'
          ? '.jpg'
          : (effectiveDark ? '.jpg' : '.webp');
      return 'image/default-wallpaper-deck/$mode/$name$preferredExtension';
    }
    return path;
  }

  static ImageProvider<Object> imageProvider(
    String path, {
    bool isDark = false,
  }) {
    final resolvedPath = forMode(path, isDark: isDark);
    if (resolvedPath.startsWith('http://') ||
        resolvedPath.startsWith('https://')) {
      return NetworkImage(resolvedPath);
    }
    if (resolvedPath.startsWith('image/default-wallpaper-deck/')) {
      return AssetImage(resolvedPath);
    }
    return FileImage(File(resolvedPath));
  }
}

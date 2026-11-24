import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/theme/app_colors.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase database;
  late SettingsRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    database = AppDatabase(NativeDatabase.memory());
    repository = SettingsRepository(
      database,
      await SharedPreferences.getInstance(),
    );
  });

  tearDown(() async {
    AppColors.applyVisualTheme(AppVisualTheme.light);
    await database.close();
  });

  test('defaults to autoTime mode and persists theme mode choices', () async {
    expect(repository.getVisualTheme(), AppVisualTheme.autoTime);
    expect(
      repository.getThemeMode(now: DateTime(2026, 11, 14, 9, 0)),
      ThemeMode.light,
    );

    await repository.setThemeMode(ThemeMode.light);
    expect(repository.getThemeMode(), ThemeMode.light);

    await repository.setThemeMode(ThemeMode.dark);
    expect(repository.getThemeMode(), ThemeMode.dark);

    await repository.setThemeMode(ThemeMode.system);
    expect(repository.getThemeMode(), ThemeMode.system);
  });

  test('persists twilight theme and resolves autoTime by clock hour', () async {
    await repository.setVisualTheme(AppVisualTheme.twilight);
    expect(repository.getVisualTheme(), AppVisualTheme.twilight);
    expect(repository.getThemeMode(), ThemeMode.dark);
    expect(AppColors.isTwilight, isTrue);

    await repository.setVisualTheme(AppVisualTheme.autoTime);
    expect(repository.getVisualTheme(), AppVisualTheme.autoTime);

    expect(
      repository.getThemeMode(now: DateTime(2026, 11, 14, 9, 0)),
      ThemeMode.light,
    );
    expect(AppColors.isTwilight, isFalse);

    expect(
      repository.getThemeMode(now: DateTime(2026, 11, 14, 16, 30)),
      ThemeMode.dark,
    );
    expect(AppColors.isTwilight, isTrue);

    expect(
      repository.getThemeMode(now: DateTime(2026, 11, 14, 20, 0)),
      ThemeMode.dark,
    );
    expect(AppColors.isTwilight, isFalse);
  });

  test('Nature remains the only supported palette', () async {
    expect(repository.getThemePalette(), 'nature');

    await repository.setThemePalette();
    expect(repository.getThemePalette(), 'nature');
  });
}

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/app/app.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App renders onboarding on first launch', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': false,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const RecallApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome to Recall'), findsOneWidget);
    expect(find.text('Learn it. Remember it. Master it.'), findsOneWidget);
    await db.close();
  });

  testWidgets('App renders dashboard when onboarding is completed', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const RecallApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Recall'), findsOneWidget);
    await db.close();
  });

  testWidgets('App allows horizontal swiping between tabs', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const RecallApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Recall'), findsOneWidget);

    // Swipe left (from right to left) on the PageView
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    // Now on Decks screen (tab 1) - matches AppBar title and BottomNav label
    expect(find.text('Decks'), findsWidgets);

    // Swipe right (from left to right) to return to Dashboard (tab 0)
    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Recall'), findsOneWidget);
    await db.close();
  });
}

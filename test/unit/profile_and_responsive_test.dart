import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/core/providers/app_providers.dart';
import 'package:recall/core/services/auth_service.dart';
import 'package:recall/core/widgets/responsive_layout.dart';
import 'package:recall/features/dashboard/presentation/dashboard_screen.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/decks/presentation/library_screen.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/flashcards/presentation/card_editor_dialog.dart';
import 'package:recall/features/inbox/data/inbox_repository.dart';
import 'package:recall/features/league/data/league_repository.dart';
import 'package:recall/features/league/presentation/league_screen.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/profile/presentation/profile_screen.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:recall/features/statistics/presentation/statistics_screen.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService extends AuthService {
  @override
  Stream<User?> get authStateChanges => Stream.value(null);

  @override
  User? get currentUser => null;
}

class _TestLeagueRepository extends LeagueRepository {
  _TestLeagueRepository(
    super.db,
    super.prefs,
    super.settingsRepo,
    super.inboxRepo, {
    super.uidProvider,
    super.requireAccount,
    super.cloudFetchLeagueDoc,
    super.cloudSaveLeagueDoc,
  });

  @override
  LeaguePhase getCurrentPhase([DateTime? now]) => LeaguePhase.examOpen;
}

class _TestHarness {
  final AppDatabase db;
  final SharedPreferences prefs;
  final SettingsRepository settingsRepo;
  final InboxRepository inboxRepo;
  final LeagueRepository leagueRepo;

  _TestHarness._({
    required this.db,
    required this.prefs,
    required this.settingsRepo,
    required this.inboxRepo,
    required this.leagueRepo,
  });

  static Future<_TestHarness> create({int initialAvatarIndex = 0}) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final settingsRepo = SettingsRepository(
      db,
      prefs,
      uidProvider: () => 'test-uid',
      defaultDisplayNameProvider: () => 'Peserta Uji',
    );
    await settingsRepo.setProfileAvatarIndex(initialAvatarIndex);
    final inboxRepo = InboxRepository(prefs, settingsRepo);
    final leagueRepo = _TestLeagueRepository(
      db,
      prefs,
      settingsRepo,
      inboxRepo,
      uidProvider: () => 'test-uid',
      requireAccount: false,
      cloudFetchLeagueDoc: (_, _) async => null,
      cloudSaveLeagueDoc: (_, _, _) async {},
    );
    return _TestHarness._(
      db: db,
      prefs: prefs,
      settingsRepo: settingsRepo,
      inboxRepo: inboxRepo,
      leagueRepo: leagueRepo,
    );
  }

  Widget wrap(Widget child) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        inboxRepositoryProvider.overrideWithValue(inboxRepo),
        leagueRepositoryProvider.overrideWithValue(leagueRepo),
        authServiceProvider.overrideWithValue(_FakeAuthService()),
        authStateProvider.overrideWith((ref) => Stream.value(null)),
      ],
      child: MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: child,
      ),
    );
  }

  Future<void> dispose() => db.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'ProfileScreen lets user switch profession persona and persists it',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final harness = await _TestHarness.create(initialAvatarIndex: 0);
      try {
        await tester.pumpWidget(harness.wrap(const ProfileScreen()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProfilePersonaAvatar), findsAtLeastNWidgets(1));
        expect(find.text('🎒 Pelajar'), findsOneWidget);

        await tester.ensureVisible(find.text('Edit Profil Publik'));
        await tester.tap(find.text('Edit Profil Publik'));
        await tester.pumpAndSettle();

        expect(find.text('Pilih Karakter / Bidang Profil'), findsOneWidget);

        final doctorChoice = find.text('🩺 Kedokteran');
        await tester.ensureVisible(doctorChoice);
        await tester.tap(doctorChoice);
        await tester.pumpAndSettle();

        final saveBtn = find.text('Simpan');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(harness.settingsRepo.getProfileAvatarIndex(), 1);
        expect(find.text('🩺 Kedokteran'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(harness.dispose);
      }
    },
  );

  testWidgets(
    'LeagueScreen shows participant profession badges and profile sheet',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final harness = await _TestHarness.create(initialAvatarIndex: 2);
      try {
        await tester.pumpWidget(harness.wrap(const LeagueScreen()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ProfilePersonaRoleChip), findsAtLeastNWidgets(2));

        final doctorBadge = find.text('🩺 Kedokteran');
        expect(doctorBadge, findsAtLeastNWidgets(1));

        await tester.ensureVisible(doctorBadge.first);
        await tester.pumpAndSettle();

        await tester.tap(doctorBadge.first);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(ProfilePersonaAvatar),
          ),
          findsOneWidget,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(harness.dispose);
      }
    },
  );

  group('Responsive layout across compact phone, landscape, and tablet', () {
    test('deckGridDelegate adapts columns cleanly by width', () {
      expect(ResponsiveLayout.deckGridDelegate(320).crossAxisCount, 2);
      expect(ResponsiveLayout.deckGridDelegate(320).childAspectRatio, 0.65);
      expect(ResponsiveLayout.deckGridDelegate(412).crossAxisCount, 2);
      expect(ResponsiveLayout.deckGridDelegate(412).childAspectRatio, 0.72);
      expect(ResponsiveLayout.deckGridDelegate(700).crossAxisCount, 3);
      expect(ResponsiveLayout.deckGridDelegate(1024).crossAxisCount, 4);
    });

    final sizes = <(String, Size)>[
      ('compact phone', const Size(320, 568)),
      ('short landscape', const Size(667, 375)),
      ('tablet', const Size(1024, 768)),
    ];

    for (final (label, size) in sizes) {
      testWidgets(
        'renders key screens and CardEditorDialog without overflow on $label',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final harness = await _TestHarness.create(initialAvatarIndex: 1);
          try {
            final decksRepo = DecksRepository(harness.db);
            final deck1 = await decksRepo.createDeck('Anatomi Dasar');
            await decksRepo.createDeck('Algoritma Lanjut');
            final card = await FlashcardsRepository(
              harness.db,
            ).createFlashcard(deckId: deck1.id, front: 'Q1', back: 'A1');
            final studyRepo = StudyRepository(harness.db);
            final session = await studyRepo.startSession(deckId: deck1.id);
            await studyRepo.recordReview(
              sessionId: session.id,
              flashcardId: card.id,
              rating: ReviewRating.good,
            );

            await tester.pumpWidget(harness.wrap(const LibraryScreen()));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'LibraryScreen $label',
            );
            final grid = tester.widget<GridView>(find.byType(GridView).first);
            final delegate =
                grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
            final expectedCols = size.width >= 960
                ? 4
                : (size.width >= 640 ? 3 : 2);
            expect(delegate.crossAxisCount, expectedCols);

            await tester.pumpWidget(harness.wrap(const DashboardScreen()));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'DashboardScreen $label',
            );

            await tester.pumpWidget(harness.wrap(const ProfileScreen()));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'ProfileScreen $label',
            );

            await tester.pumpWidget(harness.wrap(const StatisticsScreen()));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'StatisticsScreen $label',
            );

            await tester.pumpWidget(
              harness.wrap(
                Scaffold(
                  body: Center(
                    child: CardEditorDialog(
                      deckId: deck1.id,
                      onSave: ({
                        required deckId,
                        required front,
                        required back,
                        required tags,
                      }) async {},
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'CardEditorDialog $label',
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(milliseconds: 50));
            await tester.runAsync(harness.dispose);
          }
        },
      );
    }
  });
}

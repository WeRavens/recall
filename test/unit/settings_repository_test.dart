import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/database/app_database.dart';
import 'package:recall/features/decks/data/decks_repository.dart';
import 'package:recall/features/flashcards/data/flashcards_repository.dart';
import 'package:recall/features/profile/domain/profile_personas.dart';
import 'package:recall/features/settings/data/settings_repository.dart';
import 'package:recall/features/spaced_repetition/domain/sm2_engine.dart';
import 'package:recall/features/study/data/study_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SettingsRepository settingsRepository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    final preferences = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
    settingsRepository = SettingsRepository(db, preferences);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'full backup restores deck hierarchy, tags, and study history',
    () async {
      final decks = DecksRepository(db);
      final cards = FlashcardsRepository(db);
      final study = StudyRepository(db);
      final parent = await decks.createDeck('Biologi');
      final child = await decks.createDeck('Sel', parentId: parent.id);
      final card = await cards.createFlashcard(
        deckId: child.id,
        front: 'Apa fungsi mitokondria?',
        back: 'Menghasilkan energi sel.',
        tagNames: ['organel'],
      );
      final session = await study.startSession(deckId: child.id);
      await study.recordReview(
        sessionId: session.id,
        flashcardId: card.id,
        rating: ReviewRating.good,
      );
      await study.completeSession(session.id);

      final backup = await settingsRepository.exportToJson();
      final restoredDb = AppDatabase(NativeDatabase.memory());
      addTearDown(restoredDb.close);
      final restoredSettings = SettingsRepository(
        restoredDb,
        await SharedPreferences.getInstance(),
      );

      expect(await restoredSettings.importFromJson(backup), 1);
      expect(await restoredDb.select(restoredDb.decks).get(), hasLength(2));
      expect(
        await restoredDb.select(restoredDb.flashcards).get(),
        hasLength(1),
      );
      expect(await restoredDb.select(restoredDb.tags).get(), hasLength(1));
      expect(
        await restoredDb.select(restoredDb.flashcardTags).get(),
        hasLength(1),
      );
      expect(
        await restoredDb.select(restoredDb.studySessions).get(),
        hasLength(1),
      );
      expect(
        await restoredDb.select(restoredDb.reviewLogs).get(),
        hasLength(1),
      );
      final restoredParent = await (restoredDb.select(
        restoredDb.decks,
      )..where((deck) => deck.id.equals(parent.id))).getSingle();
      expect(restoredParent.name, 'Biologi');
    },
  );

  test('importing an older full backup keeps legacy data compatible', () async {
    final deck = await DecksRepository(db).createDeck('Legacy');
    final cards = FlashcardsRepository(db);
    await cards.createFlashcard(
      deckId: deck.id,
      front: 'Pertanyaan lama',
      back: 'Jawaban lama',
    );

    final card = await db.select(db.flashcards).getSingle();
    final legacyBackup = jsonEncode({
      'version': 1,
      'decks': [
        {
          'id': deck.id,
          'name': deck.name,
          'createdAt': deck.createdAt.toIso8601String(),
        },
      ],
      'flashcards': [
        {
          'id': card.id,
          'deckId': deck.id,
          'front': 'Pertanyaan lama',
          'back': 'Jawaban lama',
        },
      ],
    });
    expect(await settingsRepository.importFromJson(legacyBackup), 1);
    final imported = await db.select(db.flashcards).getSingle();
    expect(imported.isArchived, isFalse);
    expect(imported.isSuspended, isFalse);
  });

  test(
    'deleting learning data removes history but preserves preferences',
    () async {
      final deck = await DecksRepository(db).createDeck('Hapus');
      final card = await FlashcardsRepository(
        db,
      ).createFlashcard(deckId: deck.id, front: 'Q', back: 'A');
      final study = StudyRepository(db);
      final session = await study.startSession(deckId: deck.id);
      await study.recordReview(
        sessionId: session.id,
        flashcardId: card.id,
        rating: ReviewRating.good,
      );

      await settingsRepository.deleteAllLearningData();

      expect(await db.select(db.decks).get(), isEmpty);
      expect(await db.select(db.flashcards).get(), isEmpty);
      expect(await db.select(db.reviewLogs).get(), isEmpty);
      expect(await db.select(db.studySessions).get(), isEmpty);
      expect(
        (await SharedPreferences.getInstance()).getString('theme_mode'),
        'dark',
      );
    },
  );

  test(
    'profile avatar persona index supports 12 presets and clamps bounds',
    () async {
      expect(ProfilePersonas.all.length, 12);
      expect(ProfilePersonas.maxIndex, 11);
      expect(ProfilePersonas.byIndex(1).title, 'Kedokteran');
      expect(ProfilePersonas.byIndex(2).title, 'Programmer');
      expect(settingsRepository.getProfileAvatarIndex(), 0);

      // Cloud restore populates absent local avatar override.
      await settingsRepository.restoreProfileFromCloud(
        name: 'Dr. Raka',
        bio: 'Residen Bedah',
        avatarIndex: 1,
      );
      expect(settingsRepository.getProfileAvatarIndex(), 1);

      // Existing local choice is preserved when cloud restore runs again.
      await settingsRepository.restoreProfileFromCloud(avatarIndex: 42);
      expect(settingsRepository.getProfileAvatarIndex(), 1);

      for (var i = 0; i <= ProfilePersonas.maxIndex; i++) {
        await settingsRepository.setProfileAvatarIndex(i);
        expect(settingsRepository.getProfileAvatarIndex(), i);
      }

      await settingsRepository.setProfileAvatarIndex(-5);
      expect(settingsRepository.getProfileAvatarIndex(), 0);

      await settingsRepository.setProfileAvatarIndex(99);
      expect(settingsRepository.getProfileAvatarIndex(), ProfilePersonas.maxIndex);

      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final freshPrefs = await SharedPreferences.getInstance();
      final freshRepo = SettingsRepository(db, freshPrefs);
      await freshRepo.restoreProfileFromCloud(avatarIndex: 42);
      expect(freshRepo.getProfileAvatarIndex(), ProfilePersonas.maxIndex);
    },
  );
}

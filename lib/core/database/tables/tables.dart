import 'package:drift/drift.dart';

@DataClassName('DeckEntry')
class Decks extends Table {
  TextColumn get id => text()();
  TextColumn get parentId => text().nullable().references(Decks, #id, onDelete: KeyAction.cascade)();
  TextColumn get groupName => text().withDefault(const Constant('Umum'))();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get coverImagePath => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('FlashcardEntry')
class Flashcards extends Table {
  TextColumn get id => text()();
  TextColumn get deckId => text().references(Decks, #id, onDelete: KeyAction.cascade)();
  TextColumn get front => text()();
  TextColumn get back => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get nextReviewAt => dateTime()();
  DateTimeColumn get lastReviewAt => dateTime().nullable()();
  IntColumn get repetitionCount => integer().withDefault(const Constant(0))();
  IntColumn get intervalDays => integer().withDefault(const Constant(0))();
  RealColumn get easeFactor => real().withDefault(const Constant(2.5))();
  BoolColumn get isSuspended => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TagEntry')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('FlashcardTagEntry')
class FlashcardTags extends Table {
  TextColumn get flashcardId => text().references(Flashcards, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId => text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {flashcardId, tagId};
}

@DataClassName('StudySessionEntry')
class StudySessions extends Table {
  TextColumn get id => text()();
  TextColumn get deckId => text().nullable().references(Decks, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get cardsReviewed => integer().withDefault(const Constant(0))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ReviewLogEntry')
class ReviewLogs extends Table {
  TextColumn get id => text()();
  TextColumn get flashcardId => text().references(Flashcards, #id, onDelete: KeyAction.cascade)();
  TextColumn get sessionId => text().nullable().references(StudySessions, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get reviewedAt => dateTime()();
  IntColumn get rating => integer()();
  IntColumn get previousIntervalDays => integer()();
  IntColumn get nextIntervalDays => integer()();
  RealColumn get previousEaseFactor => real()();
  RealColumn get nextEaseFactor => real()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AppSettingEntry')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

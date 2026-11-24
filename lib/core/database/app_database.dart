import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:recall/core/database/tables/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Decks,
  Flashcards,
  Tags,
  FlashcardTags,
  StudySessions,
  ReviewLogs,
  AppSettings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          // Enable foreign keys in SQLite
          await customStatement('PRAGMA foreign_keys = ON');
        },
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(decks, decks.coverImagePath);
          }
          if (from < 3) {
            await m.addColumn(decks, decks.parentId);
          }
          if (from < 4) {
            await m.addColumn(decks, decks.groupName);
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'recall_app.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

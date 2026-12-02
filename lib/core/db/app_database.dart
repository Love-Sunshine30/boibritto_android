import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/books_table.dart';
import 'tables/forum_posts_table.dart';
import 'tables/profile_table.dart';
import 'tables/requests_table.dart';
import 'tables/thread_read_states_table.dart';
import 'tables/thread_summaries_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Books, Requests, ThreadSummaries, ForumPosts, Profiles, ThreadReadStates],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(books);
          if (from < 3) await m.createTable(requests);
          if (from < 4) await m.createTable(threadSummaries);
          if (from < 5) await m.createTable(forumPosts);
          if (from < 6) await m.createTable(profiles);
          if (from < 7) {
            await m.addColumn(threadSummaries, threadSummaries.otherParticipantId);
          }
          if (from < 8) await m.createTable(threadReadStates);
        },
      );

  /// Clears locally-cached *user-scoped* data on sign-out — profile,
  /// requests, thread summaries, and this device's thread-read markers.
  /// Deliberately leaves `books` and `forumPosts` alone: neither is "my
  /// data," both are public catalog/discussion content shared across
  /// whoever signs into this device (architecture §7).
  Future<void> clearAllUserData() async {
    await delete(profiles).go();
    await delete(requests).go();
    await delete(threadSummaries).go();
    await delete(threadReadStates).go();
  }

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'boibritto.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
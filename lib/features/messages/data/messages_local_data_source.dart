import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import 'models/thread_summary.dart';

class MessagesLocalDataSource {
  MessagesLocalDataSource(this._db);
  final AppDatabase _db;

  ThreadSummary _toDomain(ThreadSummaryRow row) => ThreadSummary(
        requestId: row.requestId,
        bookTitle: row.bookTitle,
        otherParticipantId: row.otherParticipantId,
        otherParticipantName: row.otherParticipantName,
        lastMessagePreview: row.lastMessagePreview,
        lastMessageAt: row.lastMessageAt,
        unreadCount: row.unreadCount,
      );

  ThreadSummariesCompanion _toCompanion(ThreadSummary t) => ThreadSummariesCompanion.insert(
        requestId: Value(t.requestId),
        bookTitle: t.bookTitle,
        otherParticipantId: t.otherParticipantId,
        otherParticipantName: Value(t.otherParticipantName),
        lastMessagePreview: t.lastMessagePreview,
        lastMessageAt: t.lastMessageAt,
        unreadCount: Value(t.unreadCount),
      );

  /// Server-ordered — never re-sorted client-side (architecture §11.8).
  Future<List<ThreadSummary>> getAll() async {
    final rows = await (_db.select(_db.threadSummaries)
          ..orderBy([(t) => OrderingTerm.desc(t.lastMessageAt)]))
        .get();
    return rows.map(_toDomain).toList();
  }

  Future<void> upsertAll(List<ThreadSummary> threads) {
    return _db.batch((batch) {
      for (final t in threads) {
        batch.insert(_db.threadSummaries, _toCompanion(t), mode: InsertMode.insertOrReplace);
      }
    });
  }

  Future<void> clearUnread(int requestId) {
  return (_db.update(_db.threadSummaries)..where((t) => t.requestId.equals(requestId)))
      .write(const ThreadSummariesCompanion(unreadCount: Value(0)));
  }
  
}


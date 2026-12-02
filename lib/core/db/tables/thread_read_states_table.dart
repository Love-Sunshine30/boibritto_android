import 'package:drift/drift.dart';

/// Client-only — no backend field exists for this (ThreadSummary has no
/// unread_count/last_read_at). Tracks, per thread, the last time *this
/// device* left that thread's detail screen. ThreadListScreen compares
/// this against ThreadSummary.lastMessageAt to approximate "unread."
/// Known limitation: doesn't sync across devices or survive a reinstall —
/// a real fix needs the backend to track read state server-side.
@DataClassName('ThreadReadStateRow')
class ThreadReadStates extends Table {
  IntColumn get requestId => integer()();
  DateTimeColumn get lastViewedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {requestId};
}
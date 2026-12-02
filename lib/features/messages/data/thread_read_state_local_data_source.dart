import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';

class ThreadReadStateLocalDataSource {
  ThreadReadStateLocalDataSource(this._db);
  final AppDatabase _db;

  Future<Map<int, DateTime>> getAll() async {
    final rows = await _db.select(_db.threadReadStates).get();
    return {for (final r in rows) r.requestId: r.lastViewedAt};
  }

  Future<void> markViewed(int requestId) {
    return _db.into(_db.threadReadStates).insertOnConflictUpdate(
          ThreadReadStatesCompanion(
            requestId: Value(requestId),
            lastViewedAt: Value(DateTime.now()),
          ),
        );
  }
}
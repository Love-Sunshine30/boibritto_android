import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import 'models/own_profile.dart';
import 'models/user.dart';

class ProfileLocalDataSource {
  ProfileLocalDataSource(this._db);
  final AppDatabase _db;

  /// Books/activity come back empty — see the note on the Profiles table.
  Future<OwnProfile?> getCached() async {
    // getSingleOrNull throws if more than one row exists (leftover from a
    // previous account if sign-out was interrupted). Take the newest.
    final rows = await (_db.select(_db.profiles)
          ..orderBy([(t) => OrderingTerm.desc(t.lastActiveAt)]))
        .get();
        
    final row = rows.isEmpty ? null : rows.first;
    if (row == null) return null;

    return OwnProfile(
      user: User(
        id: row.id,
        name: row.name,
        email: row.email,
        whatsappNumber: row.whatsappNumber,
        lastActiveAt: row.lastActiveAt,
        createdAt: row.createdAt,
      ),
      books: const [],
      recentActivity: const [],
    );
  }

  Future<void> upsert(User user) {
    return _db.into(_db.profiles).insertOnConflictUpdate(
          ProfilesCompanion.insert(
            id: Value(user.id),
            name: user.name,
            email: user.email,
            whatsappNumber: Value(user.whatsappNumber),
            lastActiveAt: Value(user.lastActiveAt),
            createdAt: user.createdAt,
          ),
        );
  }

  Future<void> deleteAll() => _db.delete(_db.profiles).go();
  
}
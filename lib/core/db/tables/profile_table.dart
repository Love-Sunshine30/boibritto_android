import 'package:drift/drift.dart';

/// Caches only the `User` portion of OwnProfile — books/activity are
/// already fully cached elsewhere (BooksLocalDataSource, etc.) and aren't
/// needed to unblock the splash-screen redirect, which only cares about
/// `whatsapp_number`. A background refresh replaces this with the full
/// OwnProfile once network returns — see OwnProfileController.
@DataClassName('ProfileRow')
class Profiles extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  TextColumn get whatsappNumber => text().nullable()();
  DateTimeColumn get lastActiveAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
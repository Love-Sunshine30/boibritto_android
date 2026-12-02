import 'package:drift/drift.dart';

@DataClassName('ThreadSummaryRow')
class ThreadSummaries extends Table {
  IntColumn get requestId => integer()();
  TextColumn get bookTitle => text()();
  IntColumn get otherParticipantId => integer()();
  TextColumn get otherParticipantName => text().nullable()();
  TextColumn get lastMessagePreview => text()();
  DateTimeColumn get lastMessageAt => dateTime()();

  @override
  Set<Column> get primaryKey => {requestId};
}
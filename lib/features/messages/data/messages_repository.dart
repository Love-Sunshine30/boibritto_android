import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/dio_provider.dart';
import 'messages_firestore_data_source.dart';
import 'messages_local_data_source.dart';
import 'messages_remote_data_source.dart';
import 'thread_read_state_local_data_source.dart';
import 'models/message.dart';
import 'models/thread_summary.dart';

class MessagesRepository {
  MessagesRepository(this._remote, this._local, this._firestore, this._readState);
  final MessagesRemoteDataSource _remote;
  final MessagesLocalDataSource _local;
  final MessagesFirestoreDataSource _firestore;
  final ThreadReadStateLocalDataSource _readState;

  Future<List<ThreadSummary>> getCachedThreads() => _local.getAll();

  Future<List<ThreadSummary>> refreshThreads() async {
    try {
      final threads = await _remote.fetchThreads();
      await _local.upsertAll(threads);
      return threads;
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<void> sendMessage(int requestId, String body) async {
    try {
      await _remote.sendMessage(requestId, body);
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Stream<List<Message>> watchMessages(int requestId) => _firestore.watchMessages(requestId);

  /// See ThreadReadStates table's note — client-only approximation.
  Future<Map<int, DateTime>> getReadStates() => _readState.getAll();

  Future<void> markThreadViewed(int requestId) => _readState.markViewed(requestId);
}

final messagesRemoteDataSourceProvider = Provider<MessagesRemoteDataSource>((ref) {
  return MessagesRemoteDataSource(ref.watch(dioProvider));
});

final messagesLocalDataSourceProvider = Provider<MessagesLocalDataSource>((ref) {
  return MessagesLocalDataSource(ref.watch(databaseProvider));
});

final messagesFirestoreDataSourceProvider = Provider<MessagesFirestoreDataSource>((ref) {
  return MessagesFirestoreDataSource(FirebaseFirestore.instance);
});

final threadReadStateLocalDataSourceProvider = Provider<ThreadReadStateLocalDataSource>((ref) {
  return ThreadReadStateLocalDataSource(ref.watch(databaseProvider));
});

final messagesRepositoryProvider = Provider<MessagesRepository>((ref) {
  return MessagesRepository(
    ref.watch(messagesRemoteDataSourceProvider),
    ref.watch(messagesLocalDataSourceProvider),
    ref.watch(messagesFirestoreDataSourceProvider),
    ref.watch(threadReadStateLocalDataSourceProvider),
  );
});
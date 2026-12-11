import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/messages_repository.dart';
import '../data/models/thread_summary.dart';

class ThreadListController extends AsyncNotifier<List<ThreadSummary>> {
  @override
  Future<List<ThreadSummary>> build() async {
    final repo = ref.read(messagesRepositoryProvider);
    final cached = await repo.getCachedThreads();

    if (cached.isNotEmpty) {
      Future(() async {
        try {
          final fresh = await repo.refreshThreads();
          if (ref.mounted) state = AsyncData(fresh);
        } catch (_) {
          // keep serving cached data
        }
      });
      return cached;
    }
    return repo.refreshThreads();
  }

  Future<void> refresh() async {
    // ignore: invalid_use_of_internal_member
    state = const AsyncLoading<List<ThreadSummary>>().copyWithPrevious(state);
    state = await AsyncValue.guard(() => ref.read(messagesRepositoryProvider).refreshThreads());
  }


  /// Zeroes the badge immediately, then tells the server.
Future<void> markRead(int requestId) async {
  _zeroUnread(requestId);
  try {
    await ref.read(messagesRepositoryProvider).markThreadRead(requestId);
    if (ref.mounted) _zeroUnread(requestId); // list may have loaded mid-request
  } catch (_) {
    // Best-effort: the next refresh restores whatever the server says.
  }
}

void _zeroUnread(int requestId) {
  final current = state.value;
  if (current == null) return;
  if (!current.any((t) => t.requestId == requestId && t.unreadCount > 0)) return;
  state = AsyncData([
    for (final t in current)
      if (t.requestId == requestId) t.copyWith(unreadCount: 0) else t,
  ]);
}

}

final threadListControllerProvider =
    AsyncNotifierProvider<ThreadListController, List<ThreadSummary>>(ThreadListController.new);
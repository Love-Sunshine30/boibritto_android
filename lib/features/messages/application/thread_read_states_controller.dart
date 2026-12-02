import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/messages_repository.dart';

/// Client-only — see ThreadReadStates table's note on the backend gap
/// this works around. Invalidated whenever a thread is actually left, so
/// ThreadListScreen reflects it immediately on return.
final threadReadStatesProvider = FutureProvider<Map<int, DateTime>>((ref) {
  return ref.read(messagesRepositoryProvider).getReadStates();
});
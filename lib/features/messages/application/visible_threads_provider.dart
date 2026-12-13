import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../requests/application/incoming_requests_controller.dart';
import '../../requests/application/sent_requests_controller.dart';
import '../../requests/data/models/borrow_request.dart';
import '../data/models/thread_summary.dart';
import 'thread_list_controller.dart';

/// Thread list minus conversations whose request has been returned.
///
/// If the request lists haven't loaded (or failed), nothing is filtered,
/// so a returned thread can still appear until they load. Filtering
/// GET /threads on the backend would be more robust; this client-side
/// filter then becomes a harmless no-op.
final visibleThreadsProvider = Provider<AsyncValue<List<ThreadSummary>>>((ref) {
  final threads = ref.watch(threadListControllerProvider);
  final sent = ref.watch(sentRequestsControllerProvider);
  final incoming = ref.watch(incomingRequestsControllerProvider);

  final returnedIds = <int>{};
  for (final async in [sent, incoming]) {
    async.whenData((requests) {
      for (final r in requests) {
        if (r.status == RequestStatus.returned) returnedIds.add(r.id);
      }
    });
  }

  return threads.whenData(
    (list) => list.where((t) => !returnedIds.contains(t.requestId)).toList(),
  );
});
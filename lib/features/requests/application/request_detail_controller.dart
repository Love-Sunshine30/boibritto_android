import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../data/models/borrow_request.dart';
import '../data/requests_repository.dart';
import 'incoming_requests_controller.dart';
import 'sent_requests_controller.dart';

/// No GET /requests/{id} exists in the contract, so this reads the local
/// cache only.
class RequestDetailController extends AsyncNotifier<BorrowRequest> {
  RequestDetailController(this.requestId);
  final int requestId;

  @override
  Future<BorrowRequest> build() async {
    // Watched only so this rebuilds whenever either list refreshes (push
    // notification, app resume, pull-to-refresh). The data itself still
    // comes from the cache below, which the list refresh updates before
    // it publishes its new state, so the rebuild always reads fresh data.
    ref.watch(sentRequestsControllerProvider);
    ref.watch(incomingRequestsControllerProvider);

    final cached = await ref.read(requestsRepositoryProvider).getCached(requestId);
    if (cached == null) {
      throw const NotFoundFailure();
    }
    return cached;
  }
}

final requestDetailControllerProvider =
    AsyncNotifierProvider.family<RequestDetailController, BorrowRequest, int>(
  RequestDetailController.new,
);
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../app/router/routes.dart';

/// Maps a push payload straight to a go_router path. `type` values here
/// are the backend's actual `push.Payload.Data["type"]` strings, confirmed
/// directly against MessageNotifier/RequestNotifier's call sites — not
/// guessed from the architecture doc's placeholder names.
class NotificationRouter {
  const NotificationRouter();

  String? routeFor(RemoteMessage message) {
    final type = message.data['type'];
    final requestId = message.data['request_id'];
    if (requestId == null) return null;

    switch (type) {
      case 'new_message':
        return AppRoutes.threadDetail(int.parse(requestId));
      case 'new_request':
      case 'handoff_confirmation_needed':
      case 'request_update':
        return AppRoutes.requestDetail(int.parse(requestId));
      default:
        return null;
    }
  }
}
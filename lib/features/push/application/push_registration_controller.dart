import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/push_repository.dart';

/// Registers (or re-registers, if the FCM token rotated) this device for
/// push — architecture §10. [register] is idempotent: it no-ops if the
/// cached token already matches the current one, so it's safe to call on
/// every login *and* every app-foreground event without spamming the
/// backend. [unregister] must be called (and awaited) before Firebase
/// sign-out completes — see AuthController.signOut.
class PushRegistrationController {
  PushRegistrationController(this._ref);
  final Ref _ref;

  // Guards against overlapping subscribe calls if the token rotates
  // while a previous subscribe is still in flight.
  bool _subscribing = false;

  Future<void> register() async {
    try {
      final fcm = _ref.read(fcmServiceProvider);
      await fcm.requestPermission();

      // Listen for FCM token rotation ONCE per app run, not once per
      // register() call — register() runs on every login and every
      // app-resume.
      _tokenRefreshListener ??= fcm.onTokenRefresh.listen((newToken) {
        _subscribe(newToken);
      });

      final token = await fcm.getToken();
      if (token == null) return;
      await _subscribe(token);
    } catch (_) {
      // Best-effort — a failed push registration shouldn't block sign-in.
    }
  }

  String? _lastSubscribedToken;
  DateTime? _lastSubscribedAt;
  static const _resubscribeAfter = Duration(hours: 1);

  Future<void> _subscribe(String token) async {
    if (_subscribing) return;
    final recent = _lastSubscribedToken == token &&
        _lastSubscribedAt != null &&
        DateTime.now().difference(_lastSubscribedAt!) < _resubscribeAfter;
    if (recent) return;

    _subscribing = true;
    try {
      await _ref.read(pushRepositoryProvider).subscribe(token);
      _lastSubscribedToken = token;
      _lastSubscribedAt = DateTime.now();
      // Still cached so sign-out knows which token to unsubscribe.
      await _ref.read(tokenStorageProvider).writeCachedFcmToken(token);
    } catch (_) {
      // Best-effort — retried on the next register()/rotation.
    } finally {
      _subscribing = false;
    }
}

  StreamSubscription<String>? _tokenRefreshListener;

  Future<void> unregister() async {
    _lastSubscribedToken = null; // a different user signing in on this device must re-register
    _lastSubscribedAt = null;
    
    final storage = _ref.read(tokenStorageProvider);
    final cached = await storage.readCachedFcmToken();
    if (cached != null) {
      try {
        await _ref.read(pushRepositoryProvider).unsubscribe(cached);
      } catch (_) {
        // Best-effort — don't block sign-out on a network hiccup here.
      }
    }
    await storage.clearCachedFcmToken();
  }
}

final pushRegistrationControllerProvider = Provider<PushRegistrationController>((ref) {
  return PushRegistrationController(ref);
});
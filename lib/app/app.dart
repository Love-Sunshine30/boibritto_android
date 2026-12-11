import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_state.dart';
import '../core/providers/firebase_providers.dart';
import '../core/push/notification_router.dart';
import '../features/messages/application/thread_list_controller.dart';
import '../features/push/application/push_registration_controller.dart';
import '../features/requests/application/incoming_requests_controller.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import '../features/requests/application/sent_requests_controller.dart';
import '../features/requests/application/request_detail_controller.dart';

class BoibrittoApp extends ConsumerStatefulWidget {
  const BoibrittoApp({super.key});

  @override
  ConsumerState<BoibrittoApp> createState() => _BoibrittoAppState();
}

class _BoibrittoAppState extends ConsumerState<BoibrittoApp>
    with WidgetsBindingObserver {
  static const _notificationRouter = NotificationRouter();

  final _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  StreamSubscription<RemoteMessage>?
      _foregroundMessageSubscription;

  StreamSubscription<RemoteMessage>?
      _openedMessageSubscription;

  String? _pendingRoute;

  bool _initialMessageChecked = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    final fcm = ref.read(fcmServiceProvider);

    _foregroundMessageSubscription =
        fcm.onForegroundMessage.listen(
      _onForegroundMessage,
    );

    _openedMessageSubscription =
        fcm.onMessageOpenedApp.listen(
      _onMessageOpenedApp,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _foregroundMessageSubscription?.cancel();
    _openedMessageSubscription?.cancel();

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state != AppLifecycleState.resumed) {
      return;
    }

    final auth = ref.read(authStateProvider).maybeWhen(
          data: (value) => value,
          orElse: () => null,
        );

    if (auth is! AuthAuthenticated) {
      return;
    }

    ref
        .read(pushRegistrationControllerProvider)
        .register();

    _refreshHomeActivity();
  }

 void _refreshHomeActivity() {
  ref.invalidate(incomingRequestsControllerProvider);
  ref.invalidate(sentRequestsControllerProvider);
  ref.invalidate(requestDetailControllerProvider); // family: invalidates every open instance
  ref.invalidate(threadListControllerProvider);
}

  void _onForegroundMessage(
    RemoteMessage message,
  ) {
    _refreshHomeActivity();

    final text = [
      message.notification?.title,
      message.notification?.body,
    ].whereType<String>().join(' — ');

    if (text.isEmpty) {
      return;
    }

    _scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(text),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () => _navigateFor(message),
        ),
      ),
    );
  }

  void _onMessageOpenedApp(
    RemoteMessage message,
  ) {
    _refreshHomeActivity();
    _navigateFor(message);
  }

  void _navigateFor(
    RemoteMessage message,
  ) {
    final path =
        _notificationRouter.routeFor(message);

    if (path == null) {
      return;
    }

    final auth = ref.read(authStateProvider).maybeWhen(
          data: (value) => value,
          orElse: () => null,
        );

    if (auth is AuthAuthenticated) {
      ref
          .read(goRouterProvider)
          .push(path);
    } else {
      _pendingRoute = path;
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);

    ref.listen<AsyncValue<AuthState>>(
      authStateProvider,
      (previous, next) {
        final wasAuthenticated =
            previous?.maybeWhen(
                  data: (state) =>
                      state is AuthAuthenticated,
                  orElse: () => false,
                ) ??
                false;

        final isAuthenticated =
            next.maybeWhen(
          data: (state) =>
              state is AuthAuthenticated,
          orElse: () => false,
        );

        if (isAuthenticated &&
            !wasAuthenticated) {
          ref
              .read(
                pushRegistrationControllerProvider,
              )
              .register();

          _refreshHomeActivity();

          final path = _pendingRoute;

          if (path != null) {
            _pendingRoute = null;

            WidgetsBinding.instance
                .addPostFrameCallback((_) {
              if (mounted) {
                router.push(path);
              }
            });
          }
        }
      },
    );

    if (!_initialMessageChecked) {
      _initialMessageChecked = true;

      ref
          .read(fcmServiceProvider)
          .getInitialMessage()
          .then((message) {
        if (!mounted || message == null) {
          return;
        }

        _refreshHomeActivity();
        _navigateFor(message);
      });
    }

    return MaterialApp.router(
      title: 'বই বৃত্ত',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey:
          _scaffoldMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
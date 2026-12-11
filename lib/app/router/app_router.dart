import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_state.dart';
import '../../core/providers/firebase_providers.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/books/presentation/screens/book_detail_screen.dart';
import '../../features/books/presentation/screens/book_feed_screen.dart';
import '../../features/books/presentation/screens/book_form_screen.dart';
import '../../features/books/presentation/screens/my_shelf_screen.dart';
import '../../features/forum/presentation/screens/book_forum_screen.dart';
import '../../features/home/presentation/home_shell.dart';
import '../../features/messages/presentation/screens/thread_detail_screen.dart';
import '../../features/messages/presentation/screens/thread_list_screen.dart';
import '../../features/profile/application/own_profile_controller.dart';
import '../../features/profile/data/models/own_profile.dart';
import '../../features/profile/presentation/screens/my_profile_screen.dart';
import '../../features/profile/presentation/screens/public_profile_screen.dart';
import '../../features/requests/presentation/screens/request_detail_screen.dart';
import '../../features/requests/presentation/screens/requests_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import 'routes.dart';

class AppRefreshNotifier extends ChangeNotifier {
  AuthState authState = const AuthUnknown();
  AsyncValue<OwnProfile>? profileAsync;

  void updateAuth(AuthState next) {
    authState = next;
    notifyListeners();
  }

  void updateProfile(AsyncValue<OwnProfile> next) {
    profileAsync = next;
    notifyListeners();
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = AppRefreshNotifier();

  ref.onDispose(notifier.dispose);

  ref.listen<AsyncValue<AuthState>>(
    authStateProvider,
    (_, next) => next.whenData(notifier.updateAuth),
    fireImmediately: true,
  );

  ref.listen<AsyncValue<OwnProfile>>(
    ownProfileControllerProvider,
    (_, next) => notifier.updateProfile(next),
    fireImmediately: true,
  );

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: notifier,

    redirect: (context, state) {
      final loc = state.matchedLocation;

      final onAuthScreen = {
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
      }.contains(loc);

      switch (notifier.authState) {
        case AuthUnknown():
          return loc == AppRoutes.splash
              ? null
              : AppRoutes.splash;

        case AuthUnauthenticated():
          return onAuthScreen
              ? null
              : AppRoutes.login;

        case AuthAuthenticated():
          final profile = notifier.profileAsync?.when(
            data: (value) => value,
            loading: () => null,
            error: (_, __) => null,
          );

          if (profile == null) {
            return null;
          }

          if (loc == AppRoutes.splash || onAuthScreen) {
            return AppRoutes.books;
          }

          return null;
      }
    },

    routes: [
      // ─────────────────────────────────────────────
      // Authentication
      // ─────────────────────────────────────────────

      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),

      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),

      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),

      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),

      // ─────────────────────────────────────────────
      // Profile
      // ─────────────────────────────────────────────

      GoRoute(
        path: AppRoutes.myProfile,
        builder: (_, _) => const MyProfileScreen(),
      ),

      GoRoute(path: AppRoutes.editProfile, builder: (_, _) => const EditProfileScreen()),

      GoRoute(
        path: '/users/:id',
        builder: (_, state) {
          return PublicProfileScreen(
            userId: int.parse(
              state.pathParameters['id']!,
            ),
          );
        },
      ),

      // ─────────────────────────────────────────────
      // Books
      // ─────────────────────────────────────────────

      GoRoute(
        path: AppRoutes.newBook,
        builder: (_, _) => const BookFormScreen(),
      ),

      GoRoute(
        path: '/books/:id',
        builder: (_, state) {
          return BookDetailScreen(
            bookId: int.parse(
              state.pathParameters['id']!,
            ),
          );
        },
      ),

      GoRoute(
        path: '/books/:id/edit',
        builder: (_, state) {
          return BookFormScreen(
            editBookId: int.parse(
              state.pathParameters['id']!,
            ),
          );
        },
      ),

      GoRoute(
        path: '/books/:id/forum',
        builder: (_, state) {
          return BookForumScreen(
            bookId: int.parse(
              state.pathParameters['id']!,
            ),
          );
        },
      ),

      // ─────────────────────────────────────────────
      // Requests
      // ─────────────────────────────────────────────

      GoRoute(
        path: '/requests/:id',
        builder: (_, state) {
          return RequestDetailScreen(
            requestId: int.parse(
              state.pathParameters['id']!,
            ),
          );
        },
      ),

      // ─────────────────────────────────────────────
      // Messages
      // ─────────────────────────────────────────────

      GoRoute(
        path: '/messages/:id',
        builder: (_, state) {
          return ThreadDetailScreen(
            requestId: int.parse(
              state.pathParameters['id']!,
            ),
          );
        },
      ),

      // ─────────────────────────────────────────────
      // Main authenticated application
      // ─────────────────────────────────────────────

      StatefulShellRoute.indexedStack(
        builder: (
          context,
          state,
          navigationShell,
        ) {
          return HomeShell(
            navigationShell: navigationShell,
          );
        },

        branches: [
          // Books
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.books,
                builder: (_, _) => const BookFeedScreen(),
              ),
            ],
          ),

          // My Shelf
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.myShelf,
                builder: (_, _) => const MyShelfScreen(),
              ),
            ],
          ),

          // Requests
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.requests,
                builder: (_, _) => const RequestsScreen(),
              ),
            ],
          ),

          // Messages
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                builder: (_, _) => const ThreadListScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
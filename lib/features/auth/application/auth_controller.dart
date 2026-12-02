import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/firebase_auth_service.dart';
import '../../../core/errors/failure.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/providers/database_provider.dart';
import '../../profile/application/own_profile_controller.dart';
import '../../profile/data/profile_repository.dart';
import '../../push/application/push_registration_controller.dart';

import '../../messages/application/thread_list_controller.dart';
import '../../books/application/book_feed_controller.dart';
import '../../requests/application/sent_requests_controller.dart';
import '../../requests/application/incoming_requests_controller.dart';

class AuthActionState {
  const AuthActionState({this.submitting = false, this.errorMessage});

  final bool submitting;
  final String? errorMessage;

  AuthActionState copyWith({bool? submitting, String? errorMessage}) {
    return AuthActionState(
      submitting: submitting ?? this.submitting,
      errorMessage: errorMessage,
    );
  }
}

class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  FirebaseAuthService get _service => ref.read(firebaseAuthServiceProvider);

  Future<bool> signIn({required String email, required String password}) {
    return _run(() => _service.signInWithEmail(email: email, password: password));
  }

  /// One step: Firebase account creation, display name, and the profile
  /// PATCH that sets name + WhatsApp number — no separate complete-profile
  /// screen. See this change's note on the (rare) partial-failure case:
  /// the Firebase account can exist even if the PATCH below fails.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String whatsappNumber,
  }) async {
    state = state.copyWith(submitting: true, errorMessage: null);
    try {
      await _service.registerWithEmail(email: email, password: password);
      await _service.updateDisplayName(name);
      await ref.read(profileRepositoryProvider).updateProfile(
            name: name,
            whatsappNumber: whatsappNumber,
          );
      ref.invalidate(ownProfileControllerProvider);
      state = state.copyWith(submitting: false);
      return true;
    } on AuthActionException catch (e) {
      // Failed at the Firebase step itself (e.g. email-already-in-use) —
      // no account was created, nothing to roll back.
      state = state.copyWith(submitting: false, errorMessage: e.message);
      return false;
    } catch (e) {
      // The Firebase account WAS created, but saving the profile failed.
      // Leaving that account in place strands the person — every future
      // sign-in or provisioning attempt would fail the exact same way,
      // with no way to retry using this email. Roll it back so the
      // failure is clean and retryable instead.
      final failure = Failure.from(e);
      try {
        await _service.deleteCurrentUser();
      } catch (_) {
        // Best-effort rollback — surface the original failure regardless.
      }
      state = state.copyWith(
        submitting: false,
        errorMessage: failure is ValidationFailure
            ? failure.message
            : "Registration didn't go through. Please try again.",
      );
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) {
    return _run(() => _service.sendPasswordResetEmail(email));
  }

  Future<void> signOut() async {
    await ref.read(pushRegistrationControllerProvider).unregister();

    try {
      await ref.read(databaseProvider).clearAllUserData();
    } catch (_) {
    // Never block sign-out on a local-DB failure.
    }

    // Never block sign-out on a local-DB failure. The splash screen's
    // first-launch fetch would recover anyway; worst case is stale
    // rows, which is better than a stuck "signing out..." state.

    //    Drop in-memory Riverpod state that still holds the old user's
    //    data. Must happen BEFORE Firebase sign-out so these controllers
    //    rebuild while the auth stream still says "authenticated" — if
    //    they rebuilt after sign-out, cache-first controllers would hit
    //    the empty DB, fail their network calls (no cached rows), and
    //    leave AsyncError state lying around for the next login.
    ref.invalidate(ownProfileControllerProvider);
    ref.invalidate(threadListControllerProvider);
    ref.invalidate(bookFeedControllerProvider);
    ref.invalidate(sentRequestsControllerProvider);
    ref.invalidate(incomingRequestsControllerProvider);

    await _service.signOut();
  }

  Future<bool> _run(Future<void> Function() action) async {
    state = state.copyWith(submitting: true, errorMessage: null);
    try {
      await action();
      state = state.copyWith(submitting: false);
      return true;
    } on AuthActionException catch (e) {
      state = state.copyWith(submitting: false, errorMessage: e.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        submitting: false,
        errorMessage: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
import 'package:firebase_auth/firebase_auth.dart';

import '../network/interceptors/auth_interceptor.dart';
import 'auth_state.dart';

class FirebaseAuthService implements TokenProvider {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  Stream<AuthState> authStateChanges() {
    return _auth.authStateChanges().map((user) {
      if (user == null) return const AuthUnauthenticated();
      return AuthAuthenticated(user.uid);
    });
  }

  @override
  Future<String?> currentToken() =>
      _auth.currentUser?.getIdToken() ?? Future.value(null);

  @override
  Future<String?> refreshToken() =>
      _auth.currentUser?.getIdToken(true) ?? Future.value(null);

  Future<void> signInWithEmail({required String email, required String password}) {
    return _mapAuthException(
      () => _auth.signInWithEmailAndPassword(email: email, password: password),
    );
  }

  Future<void> registerWithEmail({required String email, required String password}) {
    return _mapAuthException(
      () => _auth.createUserWithEmailAndPassword(email: email, password: password),
    );
  }

  /// Used to roll back an orphaned Firebase account if the follow-up
  /// profile PATCH fails during registration — see AuthController.register.
  /// Safe without re-authentication since the account was just created in
  /// this same session (Firebase's "recent login" window covers it).
  Future<void> deleteCurrentUser() async {
    await _auth.currentUser?.delete();
  }

  /// Sets the Firebase-side display name right after account creation.
  /// Whether the backend's JIT-provisioning reads this from the ID
  /// token's `name` claim is unconfirmed — the follow-up `PATCH /me` sets
  /// it authoritatively regardless, so this is a best-effort nicety, not
  /// load-bearing.
  Future<void> updateDisplayName(String name) {
    return _mapAuthException(() => _auth.currentUser!.updateDisplayName(name));
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _mapAuthException(() => _auth.sendPasswordResetEmail(email: email));
  }

  Future<void> signOut() => _auth.signOut();

  Future<T> _mapAuthException<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthActionException.fromFirebase(e);
    }
  }
}

class AuthActionException implements Exception {
  const AuthActionException(this.code, this.message);

  final String code;
  final String message;

  factory AuthActionException.fromFirebase(FirebaseAuthException e) {
    final message = switch (e.code) {
      'invalid-email' => 'That email address looks invalid.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account found for that email.',
      'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists for that email.',
      'weak-password' => 'Choose a stronger password (at least 6 characters).',
      'network-request-failed' => 'Network error — check your connection.',
      'too-many-requests' => 'Too many attempts. Try again in a bit.',
      _ => 'Something went wrong. Please try again.',
    };
    return AuthActionException(e.code, message);
  }
}
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_state.dart';
import '../../../core/providers/firebase_providers.dart';
import '../data/models/own_profile.dart';
import '../data/models/user.dart';
import '../data/profile_repository.dart';

class OwnProfileController extends AsyncNotifier<OwnProfile> {
  @override
  Future<OwnProfile> build() async {
    final auth = await ref.watch(authStateProvider.future);
    if (auth is! AuthAuthenticated) {
      throw StateError('OwnProfileController read while signed out');
    }

    final repo = ref.read(profileRepositoryProvider);
    final cached = await repo.getCachedProfile();

    if (cached != null) {
      Future(() async {
        try {
          final fresh = await repo.refreshProfile();
          if (ref.mounted) state = AsyncData(fresh);
        } catch (_) {
          // keep serving cached data
        }
      });
      return cached;
    }

    return repo.refreshProfile();
  }

  Future<void> refresh() async {
    state = const AsyncLoading<OwnProfile>().copyWithPrevious(state);
    state = await AsyncValue.guard(() => ref.read(profileRepositoryProvider).refreshProfile());
  }

  /// Write-through update, no network refetch and no loading flash — used
  /// right after a successful PATCH /me, since the caller already has the
  /// authoritative updated User (architecture §8's write-through pattern).
  void applyUpdatedUser(User user) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(user: user));
  }
}

final ownProfileControllerProvider =
    AsyncNotifierProvider<OwnProfileController, OwnProfile>(OwnProfileController.new);
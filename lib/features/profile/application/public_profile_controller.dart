import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/public_profile.dart';
import '../data/profile_repository.dart';

class PublicProfileController extends AsyncNotifier<PublicProfile> {
  PublicProfileController(this.userId);
  final int userId;

  @override
  Future<PublicProfile> build() {
    return ref.read(profileRepositoryProvider).getPublicProfile(userId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading<PublicProfile>().copyWithPrevious(state);
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).getPublicProfile(userId),
    );
  }
}

final publicProfileControllerProvider =
    AsyncNotifierProvider.family<PublicProfileController, PublicProfile, int>(
  PublicProfileController.new,
);
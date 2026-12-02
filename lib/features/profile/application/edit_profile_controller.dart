import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../data/profile_repository.dart';
import 'own_profile_controller.dart';

class EditProfileState {
  const EditProfileState({this.submitting = false, this.errorMessage});
  final bool submitting;
  final String? errorMessage;

  EditProfileState copyWith({bool? submitting, String? errorMessage}) {
    return EditProfileState(
      submitting: submitting ?? this.submitting,
      errorMessage: errorMessage,
    );
  }
}

class EditProfileController extends Notifier<EditProfileState> {
  @override
  EditProfileState build() => const EditProfileState();

  Future<bool> submit({required String name, required String whatsappNumber}) async {
    state = state.copyWith(submitting: true, errorMessage: null);
    try {
      final updatedUser = await ref.read(profileRepositoryProvider).updateProfile(
            name: name,
            whatsappNumber: whatsappNumber,
          );
      // Write-through, not invalidate — see OwnProfileController.applyUpdatedUser.
      ref.read(ownProfileControllerProvider.notifier).applyUpdatedUser(updatedUser);
      state = state.copyWith(submitting: false);
      return true;
    } catch (e) {
      final failure = Failure.from(e);
      state = state.copyWith(
        submitting: false,
        errorMessage:
            failure is ValidationFailure ? failure.message : 'Something went wrong. Please try again.',
      );
      return false;
    }
  }
}

final editProfileControllerProvider =
    NotifierProvider<EditProfileController, EditProfileState>(EditProfileController.new);
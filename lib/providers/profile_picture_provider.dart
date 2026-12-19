import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/profile_picture_service.dart';
import 'auth_provider.dart';

final profilePictureServiceProvider = Provider<ProfilePictureService>(
  (ref) => ApiProfilePictureService(),
);

final profilePictureProvider =
    AsyncNotifierProvider<ProfilePictureController, String?>(
      ProfilePictureController.new,
    );

class ProfilePictureController extends AsyncNotifier<String?> {
  ProfilePictureService get _service => ref.read(profilePictureServiceProvider);

  bool _isMutating = false;

  @override
  FutureOr<String?> build() {
    final user = ref.watch(authProvider).value;
    final url = user?.profilePicture?.trim() ?? '';
    return url.isEmpty ? null : url;
  }

  Future<PickedProfileImage?> pickImage() {
    return _service.pickImage();
  }

  Future<String?> applyProfilePicture(PickedProfileImage image) async {
    final user = ref.read(authProvider).value;
    if (user == null || _isMutating) return state.value;

    _isMutating = true;
    try {
      final updatedUser = await _service.uploadProfilePicture(
        userId: user.id,
        image: image,
      );
      ref.read(authProvider.notifier).syncUser(updatedUser);
      state = AsyncData(updatedUser.profilePicture);
      return updatedUser.profilePicture;
    } finally {
      _isMutating = false;
    }
  }

  Future<void> removeProfilePicture() async {
    final user = ref.read(authProvider).value;
    if (user == null || _isMutating) return;

    _isMutating = true;
    try {
      final updatedUser = await _service.removeProfilePicture(user.id);
      ref.read(authProvider.notifier).syncUser(updatedUser);
      state = AsyncData(updatedUser.profilePicture);
    } finally {
      _isMutating = false;
    }
  }
}

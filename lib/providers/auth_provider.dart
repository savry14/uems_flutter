import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/api_auth_service.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => ApiAuthService());

final authProvider = AsyncNotifierProvider<AuthController, UserModel?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<UserModel?> {
  AuthService get _service => ref.read(authServiceProvider);

  @override
  Future<UserModel?> build() => _service.getCurrentUser();

  Future<void> restoreSession() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.getCurrentUser);
  }

  Future<void> refreshProfile() async {
    final user = await _service.getCurrentUser();
    state = AsyncData(user);
  }

  Future<void> login(String email, String password) async {
    final user = await _service.login(email: email, password: password);
    state = AsyncData(user);
  }

  Future<void> register(String name, String email, String password) async {
    final user = await _service.register(
      name: name,
      email: email,
      password: password,
    );
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await _service.logout();
    state = const AsyncData(null);
  }

  Future<void> updateProfile({
    required String name,
    required String email,
  }) async {
    final currentUser = state.value;
    if (currentUser == null) return;

    final updated = await _service.updateProfile(
      userId: currentUser.id,
      name: name,
      email: email,
    );
    state = AsyncData(updated);
  }

  void syncUser(UserModel updatedUser) {
    final currentUser = state.value;
    if (currentUser == null || currentUser.id != updatedUser.id) return;
    state = AsyncData(updatedUser);
  }
}

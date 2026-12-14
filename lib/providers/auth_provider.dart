import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => MockAuthService());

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

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _service.login(email: email, password: password),
    );
    _throwStateError();
  }

  Future<void> register(String name, String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _service.register(name: name, email: email, password: password),
    );
    _throwStateError();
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

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _service.updateProfile(
        userId: currentUser.id,
        name: name,
        email: email,
      ),
    );
    _throwStateError();
  }

  void _throwStateError() {
    if (state.hasError) {
      Error.throwWithStackTrace(state.error!, state.stackTrace!);
    }
  }
}

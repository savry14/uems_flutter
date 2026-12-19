import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/api_user_service.dart';
import '../services/user_service.dart';
import 'auth_provider.dart';

final userServiceProvider = Provider<UserService>((ref) => ApiUserService());

final usersProvider =
    AsyncNotifierProvider<UsersController, List<UserModel>>(
      UsersController.new,
    );

final userDetailsProvider = FutureProvider.autoDispose.family<UserModel, int>(
  (ref, userId) => ref.read(userServiceProvider).getUserDetails(userId),
);

class UsersController extends AsyncNotifier<List<UserModel>> {
  UserService get _service => ref.read(userServiceProvider);

  @override
  Future<List<UserModel>> build() => _service.getUsers();

  Future<void> refresh({String? search}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _service.getUsers(search: search));
  }

  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final created = await _service.createUser(
      name: name,
      email: email,
      password: password,
    );
    await refresh();
    return created;
  }

  Future<UserModel> updateUser({
    required int userId,
    required String name,
    required String email,
    String? password,
  }) async {
    final updated = await _service.updateUser(
      userId: userId,
      name: name,
      email: email,
      password: password,
    );
    await refresh();
    ref.invalidate(userDetailsProvider(userId));

    final currentAuth = ref.read(authProvider).value;
    if (currentAuth != null && currentAuth.id == userId) {
      await ref.read(authProvider.notifier).refreshProfile();
    }
    return updated;
  }

  Future<void> deleteUser(int userId) async {
    await _service.deleteUser(userId);
    await refresh();
    ref.invalidate(userDetailsProvider(userId));

    final currentAuth = ref.read(authProvider).value;
    if (currentAuth != null && currentAuth.id == userId) {
      await ref.read(authProvider.notifier).logout();
    }
  }
}

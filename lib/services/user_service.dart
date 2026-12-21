import '../models/user_model.dart';

/// Exception thrown by user management CRUD operations.
class UserException implements Exception {
  const UserException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contract for full CRUD operations on the `users` table.
abstract interface class UserService {
  Future<List<UserModel>> getUsers({String? search});

  Future<UserModel> getUserDetails(int userId);

  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
    String role = UserModel.roleStudent,
  });

  Future<UserModel> updateUser({
    required int userId,
    required String name,
    required String email,
    String? password,
    String? role,
  });

  Future<void> deleteUser(int userId);
}

/// In-memory mock implementation of [UserService] for tests.
class MockUserService implements UserService {
  MockUserService({
    this.networkDelay = const Duration(milliseconds: 150),
    List<UserModel>? seedUsers,
  }) : _users = List<UserModel>.from(
         seedUsers ??
             const [
               UserModel(
                 id: 1,
                 name: 'Sokha Chan',
                 email: 'sokha.chan@num.edu.kh',
               ),
               UserModel(
                 id: 2,
                 name: 'Dara Sok',
                 email: 'dara.sok@num.edu.kh',
               ),
               UserModel(
                 id: 3,
                 name: 'NUM Admin',
                 email: 'admin@num.edu.kh',
                 role: UserModel.roleAdmin,
               ),
             ],
       );

  final Duration networkDelay;
  final List<UserModel> _users;
  int _nextId = 100;

  Future<void> _simulateDelay() async {
    if (networkDelay > Duration.zero) {
      await Future<void>.delayed(networkDelay);
    }
  }

  @override
  Future<List<UserModel>> getUsers({String? search}) async {
    await _simulateDelay();
    final query = search?.trim().toLowerCase() ?? '';
    if (query.isEmpty) {
      return List<UserModel>.unmodifiable(_users);
    }
    return List<UserModel>.unmodifiable(
      _users.where(
        (u) =>
            u.name.toLowerCase().contains(query) ||
            u.email.toLowerCase().contains(query),
      ),
    );
  }

  @override
  Future<UserModel> getUserDetails(int userId) async {
    await _simulateDelay();
    final index = _users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      throw const UserException('User not found.');
    }
    return _users[index];
  }

  @override
  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
    String role = UserModel.roleStudent,
  }) async {
    await _simulateDelay();
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty || normalizedEmail.isEmpty || password.length < 8) {
      throw const UserException(
        'Name, valid email, and password (min 8 chars) are required.',
      );
    }
    if (_users.any((u) => u.email.toLowerCase() == normalizedEmail)) {
      throw const UserException('The email has already been taken.');
    }
    final user = UserModel(
      id: _nextId++,
      name: trimmedName,
      email: normalizedEmail,
      role: role,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _users.add(user);
    return user;
  }

  @override
  Future<UserModel> updateUser({
    required int userId,
    required String name,
    required String email,
    String? password,
    String? role,
  }) async {
    await _simulateDelay();
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final index = _users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      throw const UserException('User not found.');
    }
    if (_users.any(
      (u) => u.id != userId && u.email.toLowerCase() == normalizedEmail,
    )) {
      throw const UserException('The email has already been taken.');
    }
    final updated = _users[index].copyWith(
      name: trimmedName,
      email: normalizedEmail,
      role: role ?? _users[index].role,
      updatedAt: DateTime.now(),
    );
    _users[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteUser(int userId) async {
    await _simulateDelay();
    final before = _users.length;
    _users.removeWhere((u) => u.id == userId);
    if (_users.length == before) {
      throw const UserException('User not found.');
    }
  }
}

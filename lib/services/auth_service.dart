import '../models/user_model.dart';

/// Exception thrown by authentication operations.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contract for authentication and profile operations.
///
/// Designed so [MockAuthService] can be swapped with a Laravel REST API
/// implementation (e.g. `ApiAuthService`) without changing providers or UI.
abstract interface class AuthService {
  Future<UserModel> login({
    required String email,
    required String password,
  });

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<UserModel> updateProfile({
    required int userId,
    required String name,
    required String email,
  });

  Future<UserModel?> getCurrentUser();
}

class _MockCredentialRecord {
  const _MockCredentialRecord({
    required this.user,
    required this.password,
  });

  final UserModel user;
  final String password;

  _MockCredentialRecord copyWith({
    UserModel? user,
    String? password,
  }) {
    return _MockCredentialRecord(
      user: user ?? this.user,
      password: password ?? this.password,
    );
  }
}

/// In-memory mock implementation of [AuthService].
class MockAuthService implements AuthService {
  MockAuthService({
    this.networkDelay = const Duration(milliseconds: 250),
  });

  final Duration networkDelay;

  final List<_MockCredentialRecord> _accounts = [
    const _MockCredentialRecord(
      user: UserModel(
        id: 1,
        name: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        role: 'student',
      ),
      password: 'password123',
    ),
    const _MockCredentialRecord(
      user: UserModel(
        id: 2,
        name: 'Dara Sok',
        email: 'dara.sok@num.edu.kh',
        role: 'student',
      ),
      password: 'password123',
    ),
    const _MockCredentialRecord(
      user: UserModel(
        id: 3,
        name: 'NUM Admin',
        email: 'admin@num.edu.kh',
        role: 'admin',
      ),
      password: 'password123',
    ),
  ];

  int _nextId = 4;
  UserModel? _currentUser;

  Future<void> _simulateDelay() async {
    if (networkDelay > Duration.zero) {
      await Future<void>.delayed(networkDelay);
    }
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    await _simulateDelay();
    final normalizedEmail = email.trim().toLowerCase();
    final index = _accounts.indexWhere(
      (record) => record.user.email.toLowerCase() == normalizedEmail,
    );

    if (index == -1 || _accounts[index].password != password) {
      throw const AuthException('Invalid email or password. Please try again.');
    }

    _currentUser = _accounts[index].user;
    return _currentUser!;
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _simulateDelay();
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (trimmedName.isEmpty || normalizedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('All required fields must be filled in.');
    }

    final emailExists = _accounts.any(
      (record) => record.user.email.toLowerCase() == normalizedEmail,
    );
    if (emailExists) {
      throw const AuthException(
        'An account with this email address already exists.',
      );
    }

    // Students cannot assign themselves administrative privileges.
    final newUser = UserModel(
      id: _nextId++,
      name: trimmedName,
      email: normalizedEmail,
      role: 'student',
    );
    _accounts.add(_MockCredentialRecord(user: newUser, password: password));
    return newUser;
  }

  @override
  Future<void> logout() async {
    await _simulateDelay();
    _currentUser = null;
  }

  @override
  Future<UserModel> updateProfile({
    required int userId,
    required String name,
    required String email,
  }) async {
    await _simulateDelay();
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (trimmedName.isEmpty || normalizedEmail.isEmpty) {
      throw const AuthException('Name and email address are required.');
    }

    final index = _accounts.indexWhere((record) => record.user.id == userId);
    if (index == -1) {
      throw const AuthException('User account could not be found.');
    }

    final duplicateEmail = _accounts.any(
      (record) =>
          record.user.id != userId &&
          record.user.email.toLowerCase() == normalizedEmail,
    );
    if (duplicateEmail) {
      throw const AuthException(
        'Another account is already using this email address.',
      );
    }

    final updatedUser = _accounts[index].user.copyWith(
          name: trimmedName,
          email: normalizedEmail,
        );
    _accounts[index] = _accounts[index].copyWith(user: updatedUser);
    if (_currentUser?.id == userId) {
      _currentUser = updatedUser;
    }
    return updatedUser;
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    return _currentUser;
  }
}

import '../models/user_model.dart';
import 'api_client.dart';
import 'user_service.dart';

/// REST API implementation of [UserService] backed by Laravel (`/api/users`).
class ApiUserService implements UserService {
  ApiUserService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<List<UserModel>> getUsers({String? search}) async {
    try {
      final trimmed = search?.trim() ?? '';
      final response = await _apiClient.get(
        '/users',
        queryParameters: trimmed.isEmpty ? null : {'search': trimmed},
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        throw const UserException('Invalid users payload from server.');
      }
      final rawUsers = data['users'];
      if (rawUsers is! List) {
        throw const UserException('Invalid users list from server.');
      }
      return List<UserModel>.unmodifiable(
        rawUsers
            .whereType<Map>()
            .map((item) => UserModel.fromJson(Map<String, dynamic>.from(item))),
      );
    } on ApiException catch (error) {
      throw UserException(error.message);
    }
  }

  @override
  Future<UserModel> getUserDetails(int userId) async {
    try {
      final response = await _apiClient.get('/users/$userId');
      return _parseUser(response);
    } on ApiException catch (error) {
      throw UserException(error.message);
    }
  }

  @override
  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
    String role = UserModel.roleStudent,
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty || normalizedEmail.isEmpty || password.isEmpty) {
      throw const UserException('Name, email, and password are required.');
    }

    try {
      final response = await _apiClient.post(
        '/users',
        body: {
          'name': trimmedName,
          'email': normalizedEmail,
          'password': password,
          'password_confirmation': password,
          'role': role,
        },
      );
      return _parseUser(response);
    } on ApiException catch (error) {
      throw UserException(error.message);
    }
  }

  @override
  Future<UserModel> updateUser({
    required int userId,
    required String name,
    required String email,
    String? password,
    String? role,
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty || normalizedEmail.isEmpty) {
      throw const UserException('Name and email address are required.');
    }

    final body = <String, dynamic>{
      'name': trimmedName,
      'email': normalizedEmail,
    };
    if (role != null && role.trim().isNotEmpty) {
      body['role'] = role.trim().toLowerCase();
    }
    final trimmedPassword = password?.trim() ?? '';
    if (trimmedPassword.isNotEmpty) {
      body['password'] = trimmedPassword;
      body['password_confirmation'] = trimmedPassword;
    }

    try {
      final response = await _apiClient.put('/users/$userId', body: body);
      return _parseUser(response);
    } on ApiException catch (error) {
      throw UserException(error.message);
    }
  }

  @override
  Future<void> deleteUser(int userId) async {
    try {
      await _apiClient.delete('/users/$userId');
    } on ApiException catch (error) {
      throw UserException(error.message);
    }
  }

  UserModel _parseUser(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const UserException('Invalid user response from server.');
    }
    return UserModel.fromJson(data);
  }
}

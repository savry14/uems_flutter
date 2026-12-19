import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import 'api_client.dart';
import 'auth_service.dart';

/// REST API implementation of [AuthService] backed by Laravel (`/api/login`,
/// `/api/register`, `/api/users/{id}`).
class ApiAuthService implements AuthService {
  ApiAuthService({
    ApiClient? apiClient,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _apiClient = apiClient ?? ApiClient(),
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String userIdStorageKey = 'num_events_user_id_v1';

  final ApiClient _apiClient;
  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<void> _saveUserId(int userId) async {
    final prefs = await _preferencesProvider();
    await prefs.setInt(userIdStorageKey, userId);
  }

  Future<void> _clearUserId() async {
    final prefs = await _preferencesProvider();
    await prefs.remove(userIdStorageKey);
  }

  UserModel _parseUser(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthException('Invalid user response from server.');
    }
    return UserModel.fromJson(data);
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Email and password are required.');
    }

    try {
      final response = await _apiClient.post(
        '/login',
        body: {
          'email': normalizedEmail,
          'password': password,
        },
      );
      final user = _parseUser(response);
      await _saveUserId(user.id);
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty || normalizedEmail.isEmpty || password.isEmpty) {
      throw const AuthException('All required fields must be filled in.');
    }

    try {
      final response = await _apiClient.post(
        '/register',
        body: {
          'name': trimmedName,
          'email': normalizedEmail,
          'password': password,
          'password_confirmation': password,
        },
      );
      final user = _parseUser(response);
      await _saveUserId(user.id);
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<void> logout() async {
    await _clearUserId();
  }

  @override
  Future<UserModel> updateProfile({
    required int userId,
    required String name,
    required String email,
  }) async {
    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty || normalizedEmail.isEmpty) {
      throw const AuthException('Name and email address are required.');
    }

    try {
      final response = await _apiClient.put(
        '/users/$userId',
        body: {
          'name': trimmedName,
          'email': normalizedEmail,
        },
      );
      final user = _parseUser(response);
      await _saveUserId(user.id);
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final prefs = await _preferencesProvider();
    final userId = prefs.getInt(userIdStorageKey);
    if (userId == null || userId <= 0) {
      return null;
    }

    try {
      final response = await _apiClient.get('/users/$userId');
      return _parseUser(response);
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        await _clearUserId();
        return null;
      }
      throw AuthException(error.message);
    }
  }
}

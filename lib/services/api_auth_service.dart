import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import 'api_client.dart';
import 'auth_service.dart';

/// REST API implementation of [AuthService] backed by Laravel (`/api/login`,
/// `/api/register`, `/api/me`, `/api/logout`, `/api/users/{id}`).
class ApiAuthService implements AuthService {
  ApiAuthService({
    ApiClient? apiClient,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _apiClient = apiClient ?? ApiClient(),
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String userIdStorageKey = 'num_events_user_id_v1';
  static const String authTokenStorageKey = 'num_events_auth_token_v1';

  final ApiClient _apiClient;
  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<void> _saveSession({required int userId, String? token}) async {
    final prefs = await _preferencesProvider();
    await prefs.setInt(userIdStorageKey, userId);
    final trimmedToken = token?.trim();
    if (trimmedToken != null && trimmedToken.isNotEmpty) {
      await prefs.setString(authTokenStorageKey, trimmedToken);
      ApiClient.setAuthToken(trimmedToken);
    }
  }

  Future<void> _clearSession() async {
    ApiClient.setAuthToken(null);
    final prefs = await _preferencesProvider();
    await prefs.remove(userIdStorageKey);
    await prefs.remove(authTokenStorageKey);
  }

  UserModel _parseUser(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthException('Invalid user response from server.');
    }
    return UserModel.fromJson(data);
  }

  String? _parseToken(Map<String, dynamic> response) {
    final direct = response['token']?.toString().trim();
    if (direct != null && direct.isNotEmpty) return direct;
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final nested = data['token']?.toString().trim();
      if (nested != null && nested.isNotEmpty) return nested;
    }
    return null;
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
      final token = _parseToken(response);
      await _saveSession(userId: user.id, token: token);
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
      final token = _parseToken(response);
      await _saveSession(userId: user.id, token: token);
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<void> logout() async {
    try {
      if (ApiClient.sharedAuthToken != null) {
        await _apiClient.post('/logout');
      }
    } catch (_) {
      // Best-effort token revocation; always clear local session.
    } finally {
      await _clearSession();
    }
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
      await _saveSession(userId: user.id);
      return user;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final prefs = await _preferencesProvider();
    final token = prefs.getString(authTokenStorageKey)?.trim();
    final userId = prefs.getInt(userIdStorageKey);

    if (token == null || token.isEmpty) {
      if (userId != null) {
        await _clearSession();
      }
      return null;
    }

    ApiClient.setAuthToken(token);

    try {
      final response = await _apiClient.get('/me');
      final user = _parseUser(response);
      await _saveSession(userId: user.id, token: token);
      return user;
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 404) {
        await _clearSession();
        return null;
      }
      throw AuthException(error.message);
    }
  }
}

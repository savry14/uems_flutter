import '../models/registration_model.dart';
import '../utils/registration_validators.dart';
import 'api_client.dart';
import 'event_service.dart';
import 'registration_service.dart';

/// REST API implementation of [RegistrationService] backed by Laravel
/// (`/api/registrations`, `/api/events/{id}/register`, `/api/registrations/{id}/cancel`).
class ApiRegistrationService implements RegistrationService {
  ApiRegistrationService({
    required this.eventService,
    ApiClient? apiClient,
  }) : _apiClient = apiClient ?? ApiClient();

  final EventService eventService;
  final ApiClient _apiClient;

  static const int _pageSize = 50;

  @override
  Future<List<RegistrationModel>> getUserRegistrations(int userId) {
    return getAllRegistrations(userId: userId);
  }

  @override
  Future<List<RegistrationModel>> getAllRegistrations({
    int? userId,
    int? eventId,
    String? status,
    String? search,
  }) async {
    try {
      final collected = <RegistrationModel>[];
      var currentPage = 1;
      var lastPage = 1;
      final trimmedStatus = status?.trim() ?? '';
      final trimmedSearch = search?.trim() ?? '';

      do {
        final response = await _apiClient.get(
          '/registrations',
          queryParameters: {
            if (userId != null) 'user_id': '$userId',
            if (eventId != null) 'event_id': '$eventId',
            if (trimmedStatus.isNotEmpty) 'status': trimmedStatus,
            if (trimmedSearch.isNotEmpty) 'search': trimmedSearch,
            'per_page': '$_pageSize',
            'page': '$currentPage',
          },
        );

        final data = response['data'];
        if (data is! Map<String, dynamic>) {
          throw const RegistrationException(
            'Invalid registrations payload from server.',
          );
        }

        final items = data['registrations'];
        if (items is! List) {
          throw const RegistrationException(
            'Invalid registrations list from server.',
          );
        }

        collected.addAll(
          items
              .whereType<Map>()
              .map(
                (item) =>
                    RegistrationModel.fromJson(Map<String, dynamic>.from(item)),
              ),
        );

        lastPage = _extractLastPage(data);
        currentPage++;
      } while (currentPage <= lastPage);

      return List<RegistrationModel>.unmodifiable(collected);
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  @override
  Future<RegistrationModel> getRegistrationDetails(int registrationId) async {
    try {
      final response = await _apiClient.get('/registrations/$registrationId');
      return _parseRegistration(response);
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  @override
  Future<RegistrationModel> createRegistration({
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
  }) async {
    _validateFields(
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
    );

    try {
      final response = await _apiClient.post(
        '/registrations',
        body: {
          'user_id': userId,
          'event_id': eventId,
          'full_name': fullName.trim(),
          'email': email.trim().toLowerCase(),
          'phone_number': phoneNumber.trim(),
          'major': major.trim(),
        },
      );
      return _parseRegistration(response);
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  @override
  Future<RegistrationModel> updateRegistration({
    required int registrationId,
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
    String? status,
  }) async {
    _validateFields(
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
    );

    try {
      final response = await _apiClient.put(
        '/registrations/$registrationId',
        body: {
          'user_id': userId,
          'event_id': eventId,
          'full_name': fullName.trim(),
          'email': email.trim().toLowerCase(),
          'phone_number': phoneNumber.trim(),
          'major': major.trim(),
          if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
        },
      );
      return _parseRegistration(response);
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  @override
  Future<void> deleteRegistration(int registrationId) async {
    try {
      await _apiClient.delete('/registrations/$registrationId');
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  void _validateFields({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String major,
  }) {
    final nameError = RegistrationValidators.validateFullName(fullName);
    if (nameError != null) {
      throw RegistrationException(nameError);
    }
    final emailError = RegistrationValidators.validateEmail(email);
    if (emailError != null) {
      throw RegistrationException(emailError);
    }
    final phoneError = RegistrationValidators.validatePhoneNumber(phoneNumber);
    if (phoneError != null) {
      throw RegistrationException(phoneError);
    }
    final majorError = RegistrationValidators.validateMajor(major);
    if (majorError != null) {
      throw RegistrationException(majorError);
    }
  }

  @override
  Future<RegistrationModel> registerForEvent({
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String major,
  }) async {
    _validateFields(
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
    );

    try {
      final response = await _apiClient.post(
        '/events/$eventId/register',
        body: {
          'user_id': userId,
          'full_name': fullName.trim(),
          'email': email.trim().toLowerCase(),
          'phone_number': phoneNumber.trim(),
          'major': major.trim(),
        },
      );
      final registration = _parseRegistration(response);
      return registration.copyWith(
        fullName: registration.fullName.isEmpty
            ? fullName.trim()
            : registration.fullName,
        email: registration.email.isEmpty
            ? email.trim().toLowerCase()
            : registration.email,
        phoneNumber: registration.phoneNumber.isEmpty
            ? phoneNumber.trim()
            : registration.phoneNumber,
        major: registration.major.isEmpty ? major.trim() : registration.major,
      );
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  @override
  Future<RegistrationModel> cancelRegistration({
    required int registrationId,
    required int userId,
  }) async {
    try {
      final response = await _apiClient.patch(
        '/registrations/$registrationId/cancel',
        body: {'user_id': userId},
      );
      return _parseRegistration(response);
    } on ApiException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  @override
  Future<bool> isUserRegistered({
    required int userId,
    required int eventId,
  }) async {
    final registrations = await getUserRegistrations(userId);
    return registrations.any(
      (registration) =>
          registration.eventId == eventId && !registration.isCancelled,
    );
  }

  @override
  Future<int> getAvailableCapacity(int eventId) async {
    try {
      final event = await eventService.getEventDetails(eventId);
      return event.remainingSpots;
    } on EventException catch (error) {
      throw RegistrationException(error.message);
    }
  }

  RegistrationModel _parseRegistration(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const RegistrationException(
        'Invalid registration response from server.',
      );
    }
    return RegistrationModel.fromJson(data);
  }

  int _extractLastPage(Map<String, dynamic> data) {
    final pagination = data['pagination'];
    if (pagination is Map<String, dynamic>) {
      final rawLastPage = pagination['last_page'];
      if (rawLastPage is int && rawLastPage >= 1) return rawLastPage;
      if (rawLastPage is num && rawLastPage.toInt() >= 1) {
        return rawLastPage.toInt();
      }
    }
    return 1;
  }
}

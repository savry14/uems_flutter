import '../models/registration_model.dart';
import '../utils/registration_validators.dart';
import 'event_service.dart';

/// Exception thrown by registration operations.
class RegistrationException implements Exception {
  const RegistrationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contract for student event registrations (`registration` table).
///
/// Ready to be implemented against Laravel REST endpoints
/// (`/api/registrations`).
abstract interface class RegistrationService {
  Future<List<RegistrationModel>> getUserRegistrations(int userId);

  Future<List<RegistrationModel>> getAllRegistrations({
    int? userId,
    int? eventId,
    String? status,
    String? search,
  });

  Future<RegistrationModel> getRegistrationDetails(int registrationId);

  Future<RegistrationModel> createRegistration({
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
  });

  Future<RegistrationModel> updateRegistration({
    required int registrationId,
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
    String? status,
  });

  Future<void> deleteRegistration(int registrationId);

  Future<RegistrationModel> registerForEvent({
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String major,
  });

  Future<RegistrationModel> cancelRegistration({
    required int registrationId,
    required int userId,
  });

  Future<bool> isUserRegistered({
    required int userId,
    required int eventId,
  });

  Future<int> getAvailableCapacity(int eventId);
}

/// In-memory mock implementation of [RegistrationService].
class MockRegistrationService implements RegistrationService {
  MockRegistrationService({
    required this.eventService,
    this.networkDelay = const Duration(milliseconds: 220),
  }) : _registrations = _createSeedRegistrations();

  final EventService eventService;
  final Duration networkDelay;
  final List<RegistrationModel> _registrations;
  int _nextId = 6;

  static List<RegistrationModel> _createSeedRegistrations() {
    final now = DateTime.now();
    return [
      RegistrationModel(
        id: 1,
        userId: 1,
        eventId: 2,
        fullName: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Computer Science',
        registrationDate: now.subtract(const Duration(days: 2)),
        status: RegistrationStatus.upcoming,
      ),
      RegistrationModel(
        id: 2,
        userId: 1,
        eventId: 5,
        fullName: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Business Information Technology',
        registrationDate: now.subtract(const Duration(days: 1)),
        status: RegistrationStatus.upcoming,
      ),
      RegistrationModel(
        id: 3,
        userId: 1,
        eventId: 9,
        fullName: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Computer Science',
        registrationDate: now.subtract(const Duration(days: 12)),
        status: RegistrationStatus.completed,
      ),
      RegistrationModel(
        id: 4,
        userId: 1,
        eventId: 10,
        fullName: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Data Analytics',
        registrationDate: now.subtract(const Duration(days: 20)),
        status: RegistrationStatus.completed,
      ),
      RegistrationModel(
        id: 5,
        userId: 1,
        eventId: 7,
        fullName: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Computer Science',
        registrationDate: now.subtract(const Duration(days: 3)),
        status: RegistrationStatus.cancelled,
      ),
    ];
  }

  Future<void> _simulateDelay() async {
    if (networkDelay > Duration.zero) {
      await Future<void>.delayed(networkDelay);
    }
  }

  @override
  Future<List<RegistrationModel>> getUserRegistrations(int userId) async {
    await _simulateDelay();
    final events = await eventService.getEvents();
    final eventById = {for (final e in events) e.id: e};

    return _registrations
        .where((registration) => registration.userId == userId)
        .map(
          (registration) => registration.copyWith(
            event: eventById[registration.eventId],
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<RegistrationModel>> getAllRegistrations({
    int? userId,
    int? eventId,
    String? status,
    String? search,
  }) async {
    await _simulateDelay();
    final events = await eventService.getEvents();
    final eventById = {for (final e in events) e.id: e};
    final query = search?.trim().toLowerCase() ?? '';

    return _registrations
        .map((r) => r.copyWith(event: eventById[r.eventId] ?? r.event))
        .where((r) {
          if (userId != null && r.userId != userId) return false;
          if (eventId != null && r.eventId != eventId) return false;
          if (status != null &&
              status.isNotEmpty &&
              r.effectiveStatus(r.event) != status) {
            return false;
          }
          if (query.isNotEmpty) {
            final matches = r.fullName.toLowerCase().contains(query) ||
                r.email.toLowerCase().contains(query) ||
                r.phoneNumber.toLowerCase().contains(query) ||
                r.major.toLowerCase().contains(query) ||
                (r.event?.title.toLowerCase().contains(query) ?? false);
            if (!matches) return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  @override
  Future<RegistrationModel> getRegistrationDetails(int registrationId) async {
    await _simulateDelay();
    final events = await eventService.getEvents();
    final eventById = {for (final e in events) e.id: e};
    final index = _registrations.indexWhere((r) => r.id == registrationId);
    if (index == -1) {
      throw const RegistrationException('Registration record not found.');
    }
    final r = _registrations[index];
    return r.copyWith(event: eventById[r.eventId] ?? r.event);
  }

  @override
  Future<RegistrationModel> createRegistration({
    required int userId,
    required int eventId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String major = '',
  }) {
    return registerForEvent(
      userId: userId,
      eventId: eventId,
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      major: major,
    );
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
    await _simulateDelay();
    final index = _registrations.indexWhere((r) => r.id == registrationId);
    if (index == -1) {
      throw const RegistrationException('Registration record not found.');
    }
    final existing = _registrations[index];
    final duplicate = _registrations.any(
      (r) => r.id != registrationId && r.userId == userId && r.eventId == eventId,
    );
    if (duplicate) {
      throw const RegistrationException(
        'This user already has a registration for the selected event.',
      );
    }
    final updated = existing.copyWith(
      userId: userId,
      eventId: eventId,
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      phoneNumber: phoneNumber.trim(),
      major: major.trim(),
      status: status ?? existing.status,
      event: await eventService.getEventDetails(eventId),
    );
    _registrations[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteRegistration(int registrationId) async {
    await _simulateDelay();
    final index = _registrations.indexWhere((r) => r.id == registrationId);
    if (index == -1) {
      throw const RegistrationException('Registration record not found.');
    }
    final removed = _registrations.removeAt(index);
    if (!removed.isCancelled) {
      await eventService.adjustRegisteredCount(removed.eventId, -1);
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
    await _simulateDelay();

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

    final event = await eventService.getEventDetails(eventId);
    if (event.isPast) {
      throw const RegistrationException(
        'Registration is closed for past events.',
      );
    }

    final alreadyRegistered = _registrations.any(
      (r) => r.userId == userId && r.eventId == eventId && !r.isCancelled,
    );
    if (alreadyRegistered) {
      throw const RegistrationException(
        'You have already registered for this event.',
      );
    }

    if (event.isFull) {
      throw const RegistrationException(
        'This event has reached full participant capacity.',
      );
    }

    await eventService.adjustRegisteredCount(eventId, 1);
    final updatedEvent = await eventService.getEventDetails(eventId);

    final registration = RegistrationModel(
      id: _nextId++,
      userId: userId,
      eventId: eventId,
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      phoneNumber: phoneNumber.trim(),
      major: major.trim(),
      registrationDate: DateTime.now(),
      status: RegistrationStatus.upcoming,
      event: updatedEvent,
    );
    _registrations.insert(0, registration);
    return registration;
  }

  @override
  Future<RegistrationModel> cancelRegistration({
    required int registrationId,
    required int userId,
  }) async {
    await _simulateDelay();

    final index = _registrations.indexWhere(
      (r) => r.id == registrationId && r.userId == userId,
    );
    if (index == -1) {
      throw const RegistrationException('Registration record not found.');
    }

    final existing = _registrations[index];
    if (existing.isCancelled) {
      throw const RegistrationException(
        'This registration has already been cancelled.',
      );
    }

    final event = await eventService.getEventDetails(existing.eventId);
    if (event.isPast) {
      throw const RegistrationException(
        'Completed events cannot be cancelled.',
      );
    }

    await eventService.adjustRegisteredCount(existing.eventId, -1);
    final updatedEvent = await eventService.getEventDetails(existing.eventId);

    final cancelled = existing.copyWith(
      status: RegistrationStatus.cancelled,
      event: updatedEvent,
    );
    _registrations[index] = cancelled;
    return cancelled;
  }

  @override
  Future<bool> isUserRegistered({
    required int userId,
    required int eventId,
  }) async {
    return _registrations.any(
      (r) => r.userId == userId && r.eventId == eventId && !r.isCancelled,
    );
  }

  @override
  Future<int> getAvailableCapacity(int eventId) async {
    final event = await eventService.getEventDetails(eventId);
    return event.remainingSpots;
  }
}

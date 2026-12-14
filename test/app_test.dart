import 'package:flutter_test/flutter_test.dart';
import 'package:uems_flutter_3/models/event_model.dart';
import 'package:uems_flutter_3/models/registration_model.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';
import 'package:uems_flutter_3/utils/registration_validators.dart';

void main() {
  group('authentication', () {
    test('logs in, registers, updates, and logs out a user', () async {
      final service = MockAuthService(networkDelay: Duration.zero);
      final user = await service.login(email: 'sokha.chan@num.edu.kh', password: 'password123');
      expect(user.name, 'Sokha Chan');
      await service.logout();
      expect(await service.getCurrentUser(), isNull);
      final created = await service.register(name: 'Dara Lim', email: 'dara@num.edu.kh', password: 'secret1');
      final updated = await service.updateProfile(userId: created.id, name: 'Dara Lin', email: created.email);
      expect(updated.name, 'Dara Lin');
    });
    test('rejects invalid login credentials', () async {
      final service = MockAuthService(networkDelay: Duration.zero);
      await expectLater(
        service.login(email: 'sokha.chan@num.edu.kh', password: 'wrong'),
        throwsA(isA<AuthException>()),
      );
    });
  });
  group('registration model and validation', () {
    test('serializes and deserializes RegistrationModel with required major', () {
      final now = DateTime(2026, 12, 10, 9, 30);
      final model = RegistrationModel(
        id: 10,
        userId: 1,
        eventId: 3,
        fullName: 'Sokha Chan',
        email: 'sokha.chan@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Computer Science',
        registrationDate: now,
        status: RegistrationStatus.upcoming,
      );

      final json = model.toJson();
      expect(json['user_id'], 1);
      expect(json['event_id'], 3);
      expect(json['full_name'], 'Sokha Chan');
      expect(json['email'], 'sokha.chan@num.edu.kh');
      expect(json['phone_number'], '012 345 678');
      expect(json['major'], 'Computer Science');
      expect(json['registration_date'], now.toIso8601String());
      expect(json['status'], RegistrationStatus.upcoming);
      expect(json.containsKey('student_id'), isFalse);

      final restored = RegistrationModel.fromJson(json);
      expect(restored, model);
    });

    test('validates required fields, email format, phone number, and major', () {
      expect(RegistrationValidators.validateFullName(''), isNotNull);
      expect(RegistrationValidators.validateFullName('A'), isNotNull);
      expect(RegistrationValidators.validateFullName('Sokha Chan'), isNull);

      expect(RegistrationValidators.validateEmail(''), isNotNull);
      expect(RegistrationValidators.validateEmail('invalid-email'), isNotNull);
      expect(
        RegistrationValidators.validateEmail('sokha.chan@num.edu.kh'),
        isNull,
      );

      expect(RegistrationValidators.validatePhoneNumber(''), isNotNull);
      expect(RegistrationValidators.validatePhoneNumber('12345'), isNotNull);
      expect(
        RegistrationValidators.validatePhoneNumber('012-abc-678'),
        isNotNull,
      );
      expect(
        RegistrationValidators.validatePhoneNumber('+855 12 345 678'),
        isNull,
      );
      expect(
        RegistrationValidators.validatePhoneNumber('012 345 678'),
        isNull,
      );

      expect(RegistrationValidators.validateMajor(''), isNotNull);
      expect(RegistrationValidators.validateMajor('A'), isNotNull);
      expect(
        RegistrationValidators.validateMajor('Information Systems'),
        isNull,
      );
    });
  });
  group('events and registration', () {
    late MockEventService events;
    late MockRegistrationService registrations;
    setUp(() { events = MockEventService(networkDelay: Duration.zero); registrations = MockRegistrationService(eventService: events, networkDelay: Duration.zero); });
    test('searches and filters events', () async {
      final search = await events.searchEvents('Flutter'); final technology = await events.filterByCategory(EventCategory.technology);
      expect(search.single.title, contains('Flutter')); expect(technology, isNotEmpty); expect(technology.every((event) => event.category == EventCategory.technology), isTrue);
    });
    test('registers with details, prevents duplicates, and cancels', () async {
      final registration = await registrations.registerForEvent(
        userId: 1,
        eventId: 1,
        fullName: 'Sokha Chan',
        email: 'SOKHA.CHAN@num.edu.kh',
        phoneNumber: '012 345 678',
        major: ' Computer Science ',
      );
      expect(registration.eventId, 1);
      expect(registration.fullName, 'Sokha Chan');
      expect(registration.email, 'sokha.chan@num.edu.kh');
      expect(registration.phoneNumber, '012 345 678');
      expect(registration.major, 'Computer Science');
      await expectLater(
        registrations.registerForEvent(
          userId: 1,
          eventId: 1,
          fullName: 'Sokha Chan',
          email: 'sokha.chan@num.edu.kh',
          phoneNumber: '012 345 678',
          major: 'Computer Science',
        ),
        throwsA(isA<RegistrationException>()),
      );
      final cancelled = await registrations.cancelRegistration(registrationId: registration.id, userId: 1); expect(cancelled.isCancelled, isTrue);
    });
    test('rejects invalid registration contact fields or blank major', () async {
      await expectLater(
        registrations.registerForEvent(
          userId: 1,
          eventId: 1,
          fullName: 'Sokha Chan',
          email: 'not-an-email',
          phoneNumber: '012 345 678',
          major: 'Computer Science',
        ),
        throwsA(isA<RegistrationException>()),
      );
      await expectLater(
        registrations.registerForEvent(
          userId: 1,
          eventId: 1,
          fullName: 'Sokha Chan',
          email: 'sokha.chan@num.edu.kh',
          phoneNumber: '123',
          major: 'Computer Science',
        ),
        throwsA(isA<RegistrationException>()),
      );
      await expectLater(
        registrations.registerForEvent(
          userId: 1,
          eventId: 1,
          fullName: 'Sokha Chan',
          email: 'sokha.chan@num.edu.kh',
          phoneNumber: '012 345 678',
          major: '   ',
        ),
        throwsA(isA<RegistrationException>()),
      );
    });
    test('prevents registration for a full event', () async {
      await expectLater(
        registrations.registerForEvent(
          userId: 1,
          eventId: 4,
          fullName: 'Sokha Chan',
          email: 'sokha.chan@num.edu.kh',
          phoneNumber: '012 345 678',
          major: 'Computer Science',
        ),
        throwsA(isA<RegistrationException>()),
      );
    });
  });
}

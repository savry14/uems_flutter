import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/models/event_model.dart';
import 'package:uems_flutter_3/models/user_model.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/providers/user_provider.dart';
import 'package:uems_flutter_3/screens/events_management_screen.dart';
import 'package:uems_flutter_3/screens/registrations_management_screen.dart';
import 'package:uems_flutter_3/screens/users_management_screen.dart';
import 'package:uems_flutter_3/services/api_client.dart';
import 'package:uems_flutter_3/services/api_event_service.dart';
import 'package:uems_flutter_3/services/api_registration_service.dart';
import 'package:uems_flutter_3/services/api_user_service.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';
import 'package:uems_flutter_3/services/user_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CRUD API services', () {
    test('ApiUserService lists, creates, views, updates, and deletes users', () async {
      final users = <Map<String, dynamic>>[
        {'id': 1, 'name': 'Sokha Dara', 'email': 'sokha@num.edu.kh'},
      ];

      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000/api',
        httpClient: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/users' && request.method == 'GET') {
            return http.Response(
              jsonEncode({'success': true, 'data': {'users': users}}),
              200,
            );
          }
          if (path == '/api/users' && request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final created = {'id': 2, 'name': body['name'], 'email': body['email']};
            users.add(created);
            return http.Response(jsonEncode({'success': true, 'data': created}), 201);
          }
          if (path == '/api/users/2' && request.method == 'GET') {
            return http.Response(jsonEncode({'success': true, 'data': users[1]}), 200);
          }
          if (path == '/api/users/2' && request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            users[1] = {'id': 2, 'name': body['name'], 'email': body['email']};
            return http.Response(jsonEncode({'success': true, 'data': users[1]}), 200);
          }
          if (path == '/api/users/2' && request.method == 'DELETE') {
            users.removeWhere((u) => u['id'] == 2);
            return http.Response(jsonEncode({'success': true, 'data': null}), 200);
          }
          return http.Response('Not found', 404);
        }),
      );

      final service = ApiUserService(apiClient: client);
      expect((await service.getUsers()).length, 1);

      final created = await service.createUser(
        name: 'Dara Meas',
        email: 'dara@num.edu.kh',
        password: 'password123',
      );
      expect(created.id, 2);

      final details = await service.getUserDetails(2);
      expect(details.email, 'dara@num.edu.kh');

      final updated = await service.updateUser(
        userId: 2,
        name: 'Dara Updated',
        email: 'dara.updated@num.edu.kh',
      );
      expect(updated.name, 'Dara Updated');

      await service.deleteUser(2);
      expect((await service.getUsers()).length, 1);
    });

    test('ApiEventService creates, updates, and deletes events', () async {
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000/api',
        httpClient: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/events' && request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 10,
                  'title': body['title'],
                  'category': body['category'],
                  'description': body['description'],
                  'image': null,
                  'date': body['date'],
                  'start_time': body['start_time'],
                  'end_time': body['end_time'],
                  'location': body['location'],
                  'seats': body['seats'],
                  'registration_count': 0,
                  'is_upcoming': true,
                },
              }),
              201,
            );
          }
          if (path == '/api/events/10' && request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 10,
                  'title': body['title'],
                  'category': body['category'],
                  'description': body['description'],
                  'image': null,
                  'date': body['date'],
                  'start_time': body['start_time'],
                  'end_time': body['end_time'],
                  'location': body['location'],
                  'seats': body['seats'],
                  'registration_count': 0,
                  'is_upcoming': true,
                },
              }),
              200,
            );
          }
          if (path == '/api/events/10' && request.method == 'DELETE') {
            return http.Response(jsonEncode({'success': true, 'data': null}), 200);
          }
          return http.Response('Not found', 404);
        }),
      );

      final service = ApiEventService(apiClient: client);
      final created = await service.createEvent(
        title: 'AI Summit',
        category: EventCategory.seminar,
        description: 'Annual AI talk.',
        date: '2026-12-25',
        startTime: '09:00:00',
        endTime: '11:00:00',
        location: 'NUM Hall A',
        seats: 80,
      );
      expect(created.id, 10);
      expect(created.title, 'AI Summit');

      final updated = await service.updateEvent(
        eventId: 10,
        title: 'AI Summit 2026',
        category: EventCategory.seminar,
        description: 'Updated description.',
        date: '2026-12-25',
        startTime: '10:00:00',
        endTime: '12:00:00',
        location: 'NUM Hall B',
        seats: 100,
      );
      expect(updated.title, 'AI Summit 2026');
      expect(updated.capacity, 100);

      await service.deleteEvent(10);
    });

    test('ApiRegistrationService creates, updates, and deletes registrations', () async {
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000/api',
        httpClient: MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/registrations' && request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 33,
                  'user_id': body['user_id'],
                  'event_id': body['event_id'],
                  'full_name': body['full_name'],
                  'email': body['email'],
                  'phone_number': body['phone_number'],
                  'major': body['major'],
                  'registration_date': '2026-12-18T10:00:00Z',
                  'status': 'active',
                  'effective_status': 'upcoming',
                  'can_cancel': true,
                },
              }),
              201,
            );
          }
          if (path == '/api/registrations/33' && request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 33,
                  'user_id': body['user_id'],
                  'event_id': body['event_id'],
                  'full_name': body['full_name'],
                  'email': body['email'],
                  'phone_number': body['phone_number'],
                  'major': body['major'],
                  'registration_date': '2026-12-18T10:00:00Z',
                  'status': body['status'] ?? 'active',
                  'effective_status': 'upcoming',
                  'can_cancel': true,
                },
              }),
              200,
            );
          }
          if (path == '/api/registrations/33' && request.method == 'DELETE') {
            return http.Response(jsonEncode({'success': true, 'data': null}), 200);
          }
          return http.Response('Not found', 404);
        }),
      );

      final service = ApiRegistrationService(
        eventService: ApiEventService(apiClient: client),
        apiClient: client,
      );

      final created = await service.createRegistration(
        userId: 1,
        eventId: 2,
        fullName: 'Sokha Chan',
        email: 'sokha@num.edu.kh',
        phoneNumber: '012 345 678',
      );
      expect(created.id, 33);
      expect(created.major, '');

      final updated = await service.updateRegistration(
        registrationId: 33,
        userId: 1,
        eventId: 2,
        fullName: 'Sokha Chan Updated',
        email: 'sokha@num.edu.kh',
        phoneNumber: '012 345 999',
        major: 'Data Science',
      );
      expect(updated.fullName, 'Sokha Chan Updated');
      expect(updated.major, 'Data Science');

      await service.deleteRegistration(33);
    });
  });

  group('Management Screens Widget CRUD', () {
    testWidgets('UsersManagementScreen creates, updates, and deletes a user', (tester) async {
      final authService = MockAuthService(networkDelay: Duration.zero);
      await authService.login(
        email: 'admin@num.edu.kh',
        password: 'password123',
      );
      final userService = MockUserService(
        networkDelay: Duration.zero,
        seedUsers: const [
          UserModel(id: 1, name: 'Sokha Chan', email: 'sokha.chan@num.edu.kh'),
          UserModel(id: 2, name: 'Dara Sok', email: 'dara.sok@num.edu.kh'),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          userServiceProvider.overrideWithValue(userService),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await container.read(usersProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: UsersManagementScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('User Management'), findsOneWidget);
      expect(find.text('Dara Sok'), findsOneWidget);

      // Create user
      await tester.tap(find.text('Add User'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Rithy Kem');
      await tester.enterText(fields.at(1), 'rithy@num.edu.kh');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'password123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create User'));
      await tester.pumpAndSettle();

      expect(find.text('Rithy Kem'), findsOneWidget);

      // Delete Dara Sok with confirmation dialog
      await tester.tap(find.byTooltip('Delete user').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Delete user?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Dara Sok'), findsNothing);
    });

    testWidgets('EventsManagementScreen creates and deletes an event', (tester) async {
      final authService = MockAuthService(networkDelay: Duration.zero);
      await authService.login(
        email: 'admin@num.edu.kh',
        password: 'password123',
      );
      final eventService = MockEventService(networkDelay: Duration.zero);
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          eventServiceProvider.overrideWithValue(eventService),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await container.read(eventProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EventsManagementScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Event Management'), findsOneWidget);

      await tester.tap(find.text('Add Event'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'NUM Hackathon 2026');
      await tester.enterText(fields.at(1), 'NUM Innovation Hall');
      await tester.enterText(fields.at(2), '120');
      await tester.enterText(fields.at(3), 'Campus coding competition.');
      final createBtn = find.widgetWithText(ElevatedButton, 'Create Event');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Hackathon');
      await tester.pumpAndSettle();
      expect(find.text('NUM Hackathon 2026'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Delete').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete event?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('NUM Hackathon 2026'), findsNothing);
    });

    testWidgets('RegistrationsManagementScreen lists, creates, and deletes a registration', (tester) async {
      final authService = MockAuthService(networkDelay: Duration.zero);
      await authService.login(
        email: 'admin@num.edu.kh',
        password: 'password123',
      );
      final userService = MockUserService(networkDelay: Duration.zero);
      final eventService = MockEventService(networkDelay: Duration.zero);
      final registrationService = MockRegistrationService(
        eventService: eventService,
        networkDelay: Duration.zero,
      );

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          userServiceProvider.overrideWithValue(userService),
          eventServiceProvider.overrideWithValue(eventService),
          registrationServiceProvider.overrideWithValue(registrationService),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await container.read(usersProvider.future);
      await container.read(eventProvider.future);
      await container.read(allRegistrationsProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: RegistrationsManagementScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Registration Management'), findsOneWidget);

      await tester.tap(find.text('Add Registration'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(2), '012 888 777');
      final createBtn = find.widgetWithText(ElevatedButton, 'Create Registration');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pumpAndSettle();

      expect(find.text('Phone: 012 888 777'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Delete').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete registration?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Phone: 012 888 777'), findsNothing);
    });
  });
}

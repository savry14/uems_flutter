import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/models/event_model.dart';
import 'package:uems_flutter_3/models/registration_model.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/screens/event_details_screen.dart';
import 'package:uems_flutter_3/screens/events_screen.dart';
import 'package:uems_flutter_3/services/api_auth_service.dart';
import 'package:uems_flutter_3/services/api_client.dart';
import 'package:uems_flutter_3/services/api_config.dart';
import 'package:uems_flutter_3/services/api_event_service.dart';
import 'package:uems_flutter_3/services/api_registration_service.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';

Map<String, dynamic> _sampleEventJson({
  int id = 2,
  String title = 'PostgreSQL & RESTful API Architecture Workshop',
  String category = 'Workshop',
  int seats = 40,
  int registrationCount = 5,
  bool isUpcoming = true,
  String? image = 'http://127.0.0.1:8000/api/media/events/poster.jpg',
}) {
  return {
    'id': id,
    'title': title,
    'category': category,
    'description': 'Hands-on backend workshop.',
    'image': image,
    'date': '2026-12-23',
    'start_time': '13:30:00',
    'end_time': '16:30:00',
    'location': 'Faculty of IT Computer Lab 1',
    'seats': seats,
    'registration_count': registrationCount,
    'available_seats': seats - registrationCount,
    'is_full': registrationCount >= seats,
    'is_upcoming': isUpcoming,
  };
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiConfig & ApiClient', () {
    test('resolves backend media paths and rejects external image URLs', () {
      expect(ApiConfig.resolveMediaUrl(null), '');
      expect(
        ApiConfig.resolveMediaUrl('https://images.unsplash.com/photo-1'),
        '',
      );
      expect(
        ApiConfig.resolveMediaUrl('events/poster.jpg'),
        '${ApiConfig.baseOrigin}/api/media/events/poster.jpg',
      );
      expect(
        ApiConfig.resolveMediaUrl('/storage/events/poster.jpg'),
        '${ApiConfig.baseOrigin}/api/media/events/poster.jpg',
      );
      expect(
        ApiConfig.resolveMediaUrl('public/storage/events/poster.jpg'),
        '${ApiConfig.baseOrigin}/api/media/events/poster.jpg',
      );
    });

    test('keeps only an explicit Laravel media URL when parsing an event', () {
      final event = EventModel.fromJson({
        ..._sampleEventJson(image: 'events/old-poster.jpg'),
        'image_url': '${ApiConfig.baseOrigin}/api/media/events/new-poster.jpg',
      });

      expect(event.image, '${ApiConfig.baseOrigin}/api/media/events/new-poster.jpg');
    });

    test('drops an external event image URL', () {
      final event = EventModel.fromJson(
        _sampleEventJson(image: 'https://images.unsplash.com/photo-1'),
      );

      expect(event.image, isEmpty);
    });

    test('uses a stored path when a legacy external URL is also present', () {
      final event = EventModel.fromJson({
        ..._sampleEventJson(image: 'events/uploaded-poster.jpg'),
        'image_url': 'https://images.unsplash.com/legacy-poster.jpg',
      });

      expect(
        event.image,
        '${ApiConfig.baseOrigin}/api/media/events/uploaded-poster.jpg',
      );
    });

    test('parses Laravel validation errors and invalid responses', () async {
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:8000/api',
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/register')) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'The email has already been taken.',
                'errors': {
                  'email': ['The email has already been taken.'],
                },
              }),
              422,
            );
          }
          return http.Response('<html>Server Error</html>', 500);
        }),
      );

      await expectLater(
        client.post('/register', body: {'email': 'taken@num.edu.kh'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'The email has already been taken.',
          ),
        ),
      );

      await expectLater(
        client.get('/broken'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            500,
          ),
        ),
      );
    });
  });

  group('ApiAuthService', () {
    test('registers, logs in, restores user with token via /api/me, updates profile, and logs out', () async {
      var storedName = 'Sokha Dara';
      var storedEmail = 'sokha.dara@num.edu.kh';

      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/register' && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['password_confirmation'], body['password']);
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'User registered successfully',
              'token': 'test-token-123',
              'data': {
                'id': 1,
                'name': body['name'],
                'email': body['email'],
                'role': 'student',
              },
            }),
            201,
          );
        }
        if (path == '/api/login' && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Login successful',
              'token': 'test-token-456',
              'data': {
                'id': 1,
                'name': storedName,
                'email': storedEmail,
                'role': 'student',
              },
            }),
            200,
          );
        }
        if (path == '/api/me' && request.method == 'GET') {
          expect(request.headers['Authorization'], startsWith('Bearer '));
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Current user retrieved successfully',
              'data': {
                'id': 1,
                'name': storedName,
                'email': storedEmail,
                'role': 'student',
              },
            }),
            200,
          );
        }
        if (path == '/api/logout' && request.method == 'POST') {
          return http.Response(
            jsonEncode({'success': true, 'message': 'Logged out successfully', 'data': null}),
            200,
          );
        }
        if (path == '/api/users/1' && request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          storedName = body['name'] as String;
          storedEmail = body['email'] as String;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'User updated successfully',
              'data': {
                'id': 1,
                'name': storedName,
                'email': storedEmail,
                'role': 'student',
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = ApiAuthService(
        apiClient: ApiClient(
          baseUrl: 'http://127.0.0.1:8000/api',
          httpClient: mockHttp,
        ),
      );

      final registered = await service.register(
        name: 'Sokha Dara',
        email: 'sokha.dara@num.edu.kh',
        password: 'password123',
      );
      expect(registered.id, 1);
      expect(registered.isStudent, isTrue);

      final restored = await service.getCurrentUser();
      expect(restored?.email, 'sokha.dara@num.edu.kh');

      final updated = await service.updateProfile(
        userId: 1,
        name: 'Sokha Updated',
        email: 'sokha.updated@num.edu.kh',
      );
      expect(updated.name, 'Sokha Updated');
      expect(updated.email, 'sokha.updated@num.edu.kh');

      await service.logout();
      expect(await service.getCurrentUser(), isNull);

      final loggedIn = await service.login(
        email: 'sokha.updated@num.edu.kh',
        password: 'password123',
      );
      expect(loggedIn.name, 'Sokha Updated');
    });

    test('clears stored session when /api/me returns 401', () async {
      SharedPreferences.setMockInitialValues({
        ApiAuthService.userIdStorageKey: 999,
        ApiAuthService.authTokenStorageKey: 'expired-token',
      });

      final service = ApiAuthService(
        apiClient: ApiClient(
          baseUrl: 'http://127.0.0.1:8000/api',
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({'success': false, 'message': 'Invalid or expired authentication token'}),
              401,
            ),
          ),
        ),
      );

      expect(await service.getCurrentUser(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(ApiAuthService.userIdStorageKey), isNull);
      expect(prefs.getString(ApiAuthService.authTokenStorageKey), isNull);
    });
  });

  group('ApiEventService', () {
    test('loads paginated events, merges featured flags, searches, and loads details', () async {
      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/events' &&
            request.url.queryParameters['search'] == 'PostgreSQL') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'events': [_sampleEventJson(id: 2)],
                'pagination': {'current_page': 1, 'last_page': 1, 'per_page': 50, 'total': 1},
              },
            }),
            200,
          );
        }
        if (path == '/api/events') {
          final page = request.url.queryParameters['page'] ?? '1';
          if (page == '1') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'events': [_sampleEventJson(id: 2)],
                  'pagination': {'current_page': 1, 'last_page': 2, 'per_page': 50, 'total': 2},
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'events': [
                  _sampleEventJson(
                    id: 3,
                    title: 'FinTech Seminar',
                    category: 'Seminar',
                  ),
                ],
                'pagination': {'current_page': 2, 'last_page': 2, 'per_page': 50, 'total': 2},
              },
            }),
            200,
          );
        }
        if (path == '/api/events/featured') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'events': [_sampleEventJson(id: 3, title: 'FinTech Seminar', category: 'Seminar')],
              },
            }),
            200,
          );
        }
        if (path == '/api/events/2') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': _sampleEventJson(id: 2),
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final service = ApiEventService(
        apiClient: ApiClient(
          baseUrl: 'http://127.0.0.1:8000/api',
          httpClient: mockHttp,
        ),
      );

      final all = await service.getEvents();
      expect(all.length, 2);
      expect(all.firstWhere((e) => e.id == 2).capacity, 40);
      expect(all.firstWhere((e) => e.id == 2).registeredCount, 5);
      expect(all.firstWhere((e) => e.id == 2).startTime, '01:30 PM');
      expect(all.firstWhere((e) => e.id == 2).isFeatured, isFalse);
      expect(all.firstWhere((e) => e.id == 3).isFeatured, isTrue);

      final searched = await service.searchEvents('PostgreSQL', category: 'Workshop');
      expect(searched.length, 1);
      expect(searched.first.id, 2);

      final details = await service.getEventDetails(2);
      expect(details.remainingSpots, 35);
    });
  });

  group('ApiRegistrationService', () {
    test('lists registrations, registers, prevents duplicate 409, and cancels', () async {
      var cancelled = false;
      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/registrations' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'registrations': [
                  {
                    'id': 12,
                    'user_id': 1,
                    'event_id': 2,
                    'registration_date': '2026-12-15T06:29:09.000000Z',
                    'status': cancelled ? 'cancelled' : 'active',
                    'effective_status': cancelled ? 'cancelled' : 'upcoming',
                    'can_cancel': !cancelled,
                    'event': _sampleEventJson(id: 2),
                  },
                ],
                'pagination': {'current_page': 1, 'last_page': 1, 'per_page': 50, 'total': 1},
              },
            }),
            200,
          );
        }
        if (path == '/api/events/2/register' && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Registration successful',
              'data': {
                'id': 12,
                'user_id': 1,
                'event_id': 2,
                'registration_date': '2026-12-17T08:00:00.000000Z',
                'status': 'active',
                'effective_status': 'upcoming',
                'can_cancel': true,
                'event': _sampleEventJson(id: 2, registrationCount: 6),
              },
            }),
            201,
          );
        }
        if (path == '/api/events/3/register' && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'You are already registered for this event',
            }),
            409,
          );
        }
        if (path == '/api/registrations/12/cancel' && request.method == 'PATCH') {
          cancelled = true;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Registration cancelled successfully',
              'data': {
                'id': 12,
                'user_id': 1,
                'event_id': 2,
                'registration_date': '2026-12-17T08:00:00.000000Z',
                'status': 'cancelled',
                'effective_status': 'cancelled',
                'can_cancel': false,
                'event': _sampleEventJson(id: 2, registrationCount: 5),
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(
        baseUrl: 'http://127.0.0.1:8000/api',
        httpClient: mockHttp,
      );
      final service = ApiRegistrationService(
        eventService: ApiEventService(apiClient: apiClient),
        apiClient: apiClient,
      );

      final created = await service.registerForEvent(
        userId: 1,
        eventId: 2,
        fullName: 'Sokha Dara',
        email: 'sokha.dara@num.edu.kh',
        phoneNumber: '012 345 678',
        major: 'Computer Science',
      );
      expect(created.id, 12);
      expect(created.effectiveStatus(created.event), RegistrationStatus.upcoming);
      expect(created.canCancel(created.event), isTrue);

      await expectLater(
        service.registerForEvent(
          userId: 1,
          eventId: 3,
          fullName: 'Sokha Dara',
          email: 'sokha.dara@num.edu.kh',
          phoneNumber: '012 345 678',
          major: 'Computer Science',
        ),
        throwsA(
          isA<RegistrationException>().having(
            (e) => e.message,
            'message',
            'You are already registered for this event',
          ),
        ),
      );

      final list = await service.getUserRegistrations(1);
      expect(list.length, 1);

      final cancelledReg = await service.cancelRegistration(
        registrationId: 12,
        userId: 1,
      );
      expect(cancelledReg.isCancelled, isTrue);
      expect(cancelledReg.canCancel(cancelledReg.event), isFalse);
    });
  });

  group('Integrated UI Flows', () {
    testWidgets('EventDetailsScreen allows cancelling an active upcoming registration', (tester) async {
      final authService = MockAuthService(networkDelay: Duration.zero);
      await authService.login(
        email: 'sokha.chan@num.edu.kh',
        password: 'password123',
      );
      final eventService = MockEventService(networkDelay: Duration.zero);
      final registrationService = MockRegistrationService(
        eventService: eventService,
        networkDelay: Duration.zero,
      );

      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          eventServiceProvider.overrideWithValue(eventService),
          registrationServiceProvider.overrideWithValue(registrationService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.future);
      await container.read(eventProvider.future);
      await container.read(registrationProvider.future);

      // User 1 is registered for eventId 2 in MockRegistrationService.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: EventDetailsScreen(eventId: 2),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('You are registered'), findsOneWidget);
      expect(find.text('Cancel registration'), findsOneWidget);

      await tester.tap(find.text('Cancel registration'));
      await tester.pumpAndSettle();

      // Confirm inside AlertDialog.
      expect(find.text('Cancel registration?'), findsOneWidget);
      await tester.tap(find.text('Cancel registration').last);
      await tester.pumpAndSettle();

      expect(find.text('Registration cancelled successfully.'), findsOneWidget);
      expect(find.text('Register for event'), findsOneWidget);
    });

    testWidgets('EventsScreen calls searchEvents when filtering by category and search query', (tester) async {
      final eventService = _RecordingEventService();
      final container = ProviderContainer(
        overrides: [
          eventServiceProvider.overrideWithValue(eventService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(eventProvider.future);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: EventsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(EventCategory.workshop));
      await tester.pumpAndSettle();

      expect(eventService.recordedSearches, contains(('', EventCategory.workshop)));
      expect(find.text('Workshop Event'), findsOneWidget);
    });
  });
}

class _RecordingEventService implements EventService {
  final List<(String, String?)> recordedSearches = [];

  final List<EventModel> _items = [
    EventModel(
      id: 1,
      title: 'Workshop Event',
      category: EventCategory.workshop,
      description: 'Workshop description',
      image: '',
      date: DateTime.now().add(const Duration(days: 5)),
      startTime: '09:00 AM',
      endTime: '11:00 AM',
      location: 'Lab A',
      capacity: 30,
      registeredCount: 10,
      isUpcoming: true,
    ),
    EventModel(
      id: 2,
      title: 'Seminar Event',
      category: EventCategory.seminar,
      description: 'Seminar description',
      image: '',
      date: DateTime.now().add(const Duration(days: 6)),
      startTime: '02:00 PM',
      endTime: '04:00 PM',
      location: 'Hall A',
      capacity: 100,
      registeredCount: 20,
      isUpcoming: true,
    ),
  ];

  @override
  Future<void> adjustRegisteredCount(int eventId, int delta) async {}

  @override
  Future<List<EventModel>> filterByCategory(String category) =>
      searchEvents('', category: category);

  @override
  Future<EventModel> getEventDetails(int eventId) async =>
      _items.firstWhere((e) => e.id == eventId);

  @override
  Future<EventModel> createEvent({
    required String title,
    required String category,
    required String description,
    required String date,
    required String startTime,
    required String endTime,
    required String location,
    required int seats,
    PickedEventImage? image,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<EventModel> updateEvent({
    required int eventId,
    required String title,
    required String category,
    required String description,
    required String date,
    required String startTime,
    required String endTime,
    required String location,
    required int seats,
    PickedEventImage? image,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteEvent(int eventId) async {
    throw UnimplementedError();
  }

  @override
  Future<List<EventModel>> getEvents() async => _items;

  @override
  Future<List<EventModel>> getFeaturedEvents() async => _items;

  @override
  Future<List<EventModel>> searchEvents(String query, {String? category}) async {
    recordedSearches.add((query, category));
    return _items.where((e) {
      final matchesCategory =
          category == null || category == EventCategory.all || e.category == category;
      final matchesQuery =
          query.isEmpty || e.title.toLowerCase().contains(query.toLowerCase());
      return matchesCategory && matchesQuery;
    }).toList();
  }
}

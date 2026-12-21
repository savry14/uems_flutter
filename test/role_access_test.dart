import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/models/admin_stats_model.dart';
import 'package:uems_flutter_3/providers/admin_stats_provider.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/providers/user_provider.dart';
import 'package:uems_flutter_3/screens/events_management_screen.dart';
import 'package:uems_flutter_3/screens/home_screen.dart';
import 'package:uems_flutter_3/screens/profile_screen.dart';
import 'package:uems_flutter_3/screens/registrations_management_screen.dart';
import 'package:uems_flutter_3/screens/users_management_screen.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';
import 'package:uems_flutter_3/services/user_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('student does not see admin dashboard or management sections', (tester) async {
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

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin dashboard'), findsNothing);
    expect(find.text('Manage User'), findsNothing);
    expect(find.text('Manage Event'), findsNothing);
    expect(find.text('Registered'), findsOneWidget);
    expect(find.text('Manage'), findsNothing);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Student'), findsWidgets);
    expect(find.text('Management'), findsNothing);
    expect(find.text('User Management'), findsNothing);

    for (final screen in const [
      UsersManagementScreen(),
      EventsManagementScreen(),
      RegistrationsManagementScreen(),
    ]) {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Admin access required'), findsOneWidget);
    }
  });

  testWidgets('admin sees admin dashboard stats and management sections', (tester) async {
    final authService = MockAuthService(networkDelay: Duration.zero);
    await authService.login(
      email: 'admin@num.edu.kh',
      password: 'password123',
    );
    final eventService = MockEventService(networkDelay: Duration.zero);
    final userService = MockUserService(networkDelay: Duration.zero);
    final registrationService = MockRegistrationService(
      eventService: eventService,
      networkDelay: Duration.zero,
    );

    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(authService),
        eventServiceProvider.overrideWithValue(eventService),
        userServiceProvider.overrideWithValue(userService),
        registrationServiceProvider.overrideWithValue(registrationService),
        adminStatsProvider.overrideWith(
          (_) async => const AdminStatsModel(
            totalUsers: 11,
            totalStudents: 10,
            totalAdmins: 1,
            totalEvents: 10,
            upcomingEvents: 8,
            totalRegistrations: 8,
            activeRegistrations: 6,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.future);
    await container.read(eventProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Total Users'), findsOneWidget);
    expect(find.text('Total Events'), findsOneWidget);
    expect(find.text('Active Sign-ups'), findsOneWidget);
    expect(find.text('Upcoming Events'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('Create Event'), findsOneWidget);
    expect(find.text('Add User'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);

    // Student discovery feed is no longer duplicated on Admin Dashboard.
    expect(find.text('Explore by category'), findsNothing);

    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Recent registrations'), findsOneWidget);

    await tester.tap(find.text('Manage').last);
    await tester.pumpAndSettle();
    expect(find.text('Management Center'), findsOneWidget);
    expect(find.text('Open Events'), findsOneWidget);
    expect(find.text('Open Users'), findsOneWidget);
    expect(find.text('Open Registrations'), findsOneWidget);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsWidgets);
    expect(find.text('Management'), findsOneWidget);
    expect(find.text('User Management'), findsOneWidget);
    expect(find.text('Event Management'), findsOneWidget);
    expect(find.text('Registration Management'), findsOneWidget);
  });
}

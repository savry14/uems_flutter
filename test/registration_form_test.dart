import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/screens/event_details_screen.dart';
import 'package:uems_flutter_3/screens/event_registration_screen.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';

Future<ProviderContainer> _createAuthenticatedTestServices() async {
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
  return ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(authService),
      eventServiceProvider.overrideWithValue(eventService),
      registrationServiceProvider.overrideWithValue(registrationService),
    ],
  );
}

void main() {
  testWidgets(
    'prefills Full Name and Email, omits Student ID, validates, and allows editing',
    (tester) async {
      final container = await _createAuthenticatedTestServices();
      addTearDown(container.dispose);

      // Ensure authProvider, eventProvider, and registrationProvider are loaded.
      await container.read(authProvider.future);
      final events = await container.read(eventProvider.future);
      await container.read(registrationProvider.future);
      final targetEvent = events.firstWhere((e) => e.id == 1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: EventDetailsScreen(eventId: targetEvent.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open registration form from EventDetailsScreen.
      await tester.tap(find.text('Register for event'));
      await tester.pumpAndSettle();

      expect(find.byType(EventRegistrationScreen), findsOneWidget);

      // Student ID must not appear anywhere.
      expect(find.textContaining('Student ID'), findsNothing);
      expect(find.textContaining('student id'), findsNothing);

      // Full Name and Email Address are prefilled from authenticated user.
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(4));
      final nameField = tester.widget<TextFormField>(fields.at(0));
      final emailField = tester.widget<TextFormField>(fields.at(1));
      expect(nameField.controller?.text, 'Sokha Chan');
      expect(emailField.controller?.text, 'sokha.chan@num.edu.kh');

      // Submitting without Phone Number or Major triggers required field validation.
      final submitButton = find.text('Confirm registration');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pump();
      await tester.ensureVisible(fields.at(2));
      expect(find.text('Phone number is required'), findsOneWidget);
      await tester.ensureVisible(fields.at(3));
      expect(find.text('Major / Department is required'), findsOneWidget);

      // Enter invalid email and invalid phone number.
      await tester.enterText(fields.at(0), '');
      await tester.enterText(fields.at(1), 'bad-email');
      await tester.enterText(fields.at(2), '123');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pump();

      await tester.ensureVisible(fields.at(0));
      expect(find.text('Full name is required'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(
        find.text('Phone number must be between 8 and 15 digits'),
        findsOneWidget,
      );
      expect(find.text('Major / Department is required'), findsOneWidget);

      // Edit prefilled Full Name and Email Address, provide valid phone and Major.
      await tester.enterText(fields.at(0), 'Sokha C. Updated');
      await tester.enterText(fields.at(1), 'sokha.updated@num.edu.kh');
      await tester.enterText(fields.at(2), '012 987 654');
      await tester.enterText(fields.at(3), 'Information Technology');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Returns to EventDetailsScreen with success feedback and updated state.
      expect(find.byType(EventRegistrationScreen), findsNothing);
      expect(find.text('You are registered! See you there.'), findsOneWidget);
      expect(find.text('You are registered'), findsOneWidget);

      final registrations = container.read(registrationProvider).value!;
      final saved = registrations.firstWhere((r) => r.eventId == targetEvent.id);
      expect(saved.fullName, 'Sokha C. Updated');
      expect(saved.email, 'sokha.updated@num.edu.kh');
      expect(saved.phoneNumber, '012 987 654');
      expect(saved.major, 'Information Technology');
    },
  );

  testWidgets('validates and stores Major / Department when submitted directly', (tester) async {
    final container = await _createAuthenticatedTestServices();
    addTearDown(container.dispose);

    await container.read(authProvider.future);
    final events = await container.read(eventProvider.future);
    await container.read(registrationProvider.future);
    final targetEvent = events.firstWhere((e) => e.id == 3);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: EventRegistrationScreen(event: targetEvent),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), '+855 12 345 678');
    await tester.enterText(fields.at(3), 'Computer Science');
    final submitButton = find.text('Confirm registration');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    final registrations = container.read(registrationProvider).value!;
    final saved = registrations.firstWhere((r) => r.eventId == targetEvent.id);
    expect(saved.major, 'Computer Science');
    expect(saved.phoneNumber, '+855 12 345 678');
  });
}

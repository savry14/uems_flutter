import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uems_flutter_3/models/event_model.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/screens/event_details_screen.dart';
import 'package:uems_flutter_3/screens/registered_screen.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';
import 'package:uems_flutter_3/widgets/event_artwork.dart';
import 'package:uems_flutter_3/widgets/event_card.dart';

Future<ProviderContainer> _createAuthenticatedContainer() async {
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
  await container.read(authProvider.future);
  await container.read(eventProvider.future);
  await container.read(registrationProvider.future);
  return container;
}

void main() {
  testWidgets(
    'RegisteredScreen reuses compact EventCard with status badge, no arrow, no image category badges, and no cancel action',
    (tester) async {
      final container = await _createAuthenticatedContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: RegisteredScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Seed data for user 1 has 4 non-cancelled registrations (2 upcoming, 2 completed).
      expect(find.byType(EventCard), findsWidgets);

      // Navigation arrow must be replaced by registration status with no cancel action.
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);

      // No category badges overlaid on EventArtwork.
      final artworks = find.byType(EventArtwork);
      expect(artworks, findsWidgets);
      for (final element in artworks.evaluate()) {
        final artwork = element.widget as EventArtwork;
        expect(artwork.showOverlays, isFalse);
      }
      expect(find.text(EventCategory.career), findsNothing);
      expect(find.text(EventCategory.universityActivities), findsNothing);

      // Compact image dimensions match EventsScreen's EventCard.
      final firstArtworkSize = tester.getSize(artworks.first);
      expect(firstArtworkSize.width, 108);
      expect(firstArtworkSize.height, 116);

      // First visible upcoming registration shows title, date/time, location, spots, status, and no cancel button.
      expect(find.text('AI & Data Science Career Seminar'), findsOneWidget);
      expect(find.text('NUM Main Auditorium'), findsOneWidget);
      expect(find.text('38 spots left'), findsOneWidget);
      expect(find.text('Upcoming'), findsNWidgets(2));
      expect(find.text('Cancel registration'), findsNothing);
    },
  );

  testWidgets(
    'RegisteredScreen lays out without overflow on narrow 320px mobile width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = await _createAuthenticatedContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: RegisteredScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(EventCard), findsWidgets);
    },
  );

  testWidgets(
    'EventArtwork on EventDetailsScreen also omits category badges on event images',
    (tester) async {
      final container = await _createAuthenticatedContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: EventDetailsScreen(eventId: 2),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final artwork = find.byType(EventArtwork);
      expect(artwork, findsOneWidget);
      expect(
        find.descendant(of: artwork, matching: find.text(EventCategory.career)),
        findsNothing,
      );
    },
  );
}

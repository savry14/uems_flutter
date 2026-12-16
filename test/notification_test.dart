import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uems_flutter_3/models/notification_model.dart';
import 'package:uems_flutter_3/providers/auth_provider.dart';
import 'package:uems_flutter_3/providers/event_provider.dart';
import 'package:uems_flutter_3/providers/notification_provider.dart';
import 'package:uems_flutter_3/providers/registration_provider.dart';
import 'package:uems_flutter_3/screens/event_details_screen.dart';
import 'package:uems_flutter_3/screens/home_screen.dart';
import 'package:uems_flutter_3/screens/notifications_screen.dart';
import 'package:uems_flutter_3/services/auth_service.dart';
import 'package:uems_flutter_3/services/event_service.dart';
import 'package:uems_flutter_3/services/notification_service.dart';
import 'package:uems_flutter_3/services/registration_service.dart';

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
  final notificationService = LocalNotificationService();

  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(authService),
      eventServiceProvider.overrideWithValue(eventService),
      registrationServiceProvider.overrideWithValue(registrationService),
      notificationServiceProvider.overrideWithValue(notificationService),
    ],
  );

  await container.read(authProvider.future);
  await container.read(eventProvider.future);
  await container.read(registrationProvider.future);
  await container.read(notificationProvider.future);
  return container;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('notification model and local persistence', () {
    test('serializes and deserializes all notification types', () {
      final createdAt = DateTime(2026, 12, 16, 10, 30);
      for (final type in NotificationType.values) {
        final model = AppNotification(
          id: 'id_${type.key}',
          type: type,
          title: type.label,
          message: 'Message for ${type.label}',
          createdAt: createdAt,
          isRead: false,
          eventId: 2,
          eventTitle: 'AI & Data Science Career Seminar',
          isSample: true,
        );

        final restored = AppNotification.fromJson(model.toJson());
        expect(restored, model);
      }
    });

    test('persists seeded notifications, read status, and deletions across restarts', () async {
      final firstSession = LocalNotificationService();
      final initial = await firstSession.getNotifications();

      expect(initial.length, 5);
      expect(
        initial.map((n) => n.type).toSet(),
        NotificationType.values.toSet(),
      );
      expect(initial.where((n) => n.isUnread).length, 3);

      // Mark one unread item as read and delete another.
      await firstSession.markAsRead('sample_registration_1');
      await firstSession.deleteNotification('sample_reminder_2');

      // Re-instantiate service to simulate reopening the app.
      final reopenedSession = LocalNotificationService();
      final restored = await reopenedSession.getNotifications();
      expect(restored.length, 4);
      expect(
        restored.any((n) => n.id == 'sample_reminder_2'),
        isFalse,
      );
      expect(
        restored.firstWhere((n) => n.id == 'sample_registration_1').isRead,
        isTrue,
      );
      expect(restored.where((n) => n.isUnread).length, 1);

      // Mark all remaining as read and verify across restart.
      await reopenedSession.markAllAsRead();
      final thirdSession = LocalNotificationService();
      final allRead = await thirdSession.getNotifications();
      expect(allRead.every((n) => n.isRead), isTrue);

      // Delete all notifications and verify empty state persists across restart.
      for (final item in allRead) {
        await thirdSession.deleteNotification(item.id);
      }
      final fourthSession = LocalNotificationService();
      expect(await fourthSession.getNotifications(), isEmpty);
    });
  });

  group('notifications UI and navigation', () {
    testWidgets(
      'HomeScreen preserves 4 tabs and updates unread badge on read and delete',
      (tester) async {
        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Four existing bottom navigation destinations remain intact.
        expect(find.byType(NavigationDestination), findsNWidgets(4));
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Events'), findsOneWidget);
        expect(find.text('Registered'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Unread badge displays 3 initially.
        expect(find.text('3'), findsOneWidget);

        // Open NotificationsScreen via AppBar bell button.
        await tester.tap(find.byTooltip('Notifications'));
        await tester.pumpAndSettle();

        expect(find.byType(NotificationsScreen), findsOneWidget);
        expect(find.text('3 unread of 5'), findsOneWidget);
        expect(find.text('Registration Successful'), findsOneWidget);
        expect(find.text('Event Reminder'), findsOneWidget);
        expect(find.text('New Event Available'), findsOneWidget);

        final notificationsScrollable = find.descendant(
          of: find.byType(NotificationsScreen),
          matching: find.byType(Scrollable),
        );

        await tester.scrollUntilVisible(
          find.text('Event Cancelled'),
          200,
          scrollable: notificationsScrollable,
        );
        expect(find.text('Event Updated'), findsOneWidget);
        expect(find.text('Event Cancelled'), findsOneWidget);
        expect(
          find.text('Campus Photography Meetup has been cancelled.'),
          findsOneWidget,
        );

        await tester.drag(notificationsScrollable, const Offset(0, 600));
        await tester.pumpAndSettle();

        // Mark one notification read.
        await tester.tap(find.byTooltip('Mark as read').first);
        await tester.pumpAndSettle();
        expect(container.read(unreadNotificationCountProvider), 2);
        expect(find.text('2 unread of 5'), findsOneWidget);

        // Delete the read first item -> unread stays 2, total drops to 4.
        await tester.tap(find.byTooltip('Delete notification').first);
        await tester.pumpAndSettle();
        expect(container.read(unreadNotificationCountProvider), 2);
        expect(find.text('2 unread of 4'), findsOneWidget);

        // Delete the next item (which is unread) -> unread drops to 1.
        await tester.tap(find.byTooltip('Delete notification').first);
        await tester.pumpAndSettle();
        expect(container.read(unreadNotificationCountProvider), 1);
        expect(find.text('1 unread of 3'), findsOneWidget);

        // Mark all remaining notifications read.
        await tester.tap(find.text('Mark all read'));
        await tester.pumpAndSettle();
        expect(container.read(unreadNotificationCountProvider), 0);
        expect(find.text('All 3 caught up'), findsOneWidget);
        expect(find.text('Mark all read'), findsNothing);

        // Navigate back to HomeScreen and confirm badge is hidden.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('3'), findsNothing);
        expect(find.text('1'), findsNothing);
      },
    );

    testWidgets(
      'tapping an event notification marks it read and navigates to EventDetailsScreen',
      (tester) async {
        final container = await _createAuthenticatedContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: NotificationsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Registration Successful'));
        await tester.pumpAndSettle();

        expect(find.byType(EventDetailsScreen), findsOneWidget);
        expect(find.text('AI & Data Science Career Seminar'), findsOneWidget);

        final updated = container.read(notificationProvider).value!;
        expect(
          updated.firstWhere((n) => n.id == 'sample_registration_1').isRead,
          isTrue,
        );
      },
    );

    testWidgets(
      'shows empty state after deleting all notifications and lays out cleanly on 320px width',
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
            child: const MaterialApp(home: NotificationsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        while (find.byTooltip('Delete notification').evaluate().isNotEmpty) {
          await tester.tap(find.byTooltip('Delete notification').first);
          await tester.pumpAndSettle();
        }

        expect(find.text('No notifications yet'), findsOneWidget);
        expect(find.text('Load sample notifications'), findsOneWidget);
      },
    );
  });
}

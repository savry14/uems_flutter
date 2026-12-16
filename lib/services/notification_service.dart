import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_model.dart';

/// Exception thrown by local notification storage operations.
class NotificationException implements Exception {
  const NotificationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contract for local in-app notification retrieval and persistence.
abstract interface class NotificationService {
  Future<List<AppNotification>> getNotifications();

  Future<List<AppNotification>> markAsRead(String notificationId);

  Future<List<AppNotification>> markAllAsRead();

  Future<List<AppNotification>> deleteNotification(String notificationId);

  Future<List<AppNotification>> restoreSampleNotifications();
}

/// `SharedPreferences`-backed local storage implementation of [NotificationService].
class LocalNotificationService implements NotificationService {
  LocalNotificationService({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String _notificationsKey = 'num_events_notifications_v1';
  static const String _initializedKey =
      'num_events_notifications_initialized_v1';
  static const String _deletedIdsKey = 'num_events_notifications_deleted_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<SharedPreferences> _prefs() async {
    try {
      return await _preferencesProvider();
    } catch (_) {
      throw const NotificationException(
        'Unable to access local notification storage.',
      );
    }
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    final prefs = await _prefs();
    final isInitialized = prefs.getBool(_initializedKey) ?? false;
    final deletedIds =
        (prefs.getStringList(_deletedIdsKey) ?? const <String>[]).toSet();

    if (!isInitialized) {
      final seeded = _createSampleNotifications()
          .where((item) => !deletedIds.contains(item.id))
          .toList(growable: false);
      await _persistNotifications(prefs, seeded);
      await prefs.setBool(_initializedKey, true);
      return List<AppNotification>.unmodifiable(_sorted(seeded));
    }

    final raw = prefs.getString(_notificationsKey);
    if (raw == null || raw.trim().isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const NotificationException(
          'Saved notifications are in an unexpected format.',
        );
      }

      final items = decoded
          .whereType<Map>()
          .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.id.isNotEmpty && !deletedIds.contains(item.id))
          .toList(growable: false);
      return List<AppNotification>.unmodifiable(_sorted(items));
    } on NotificationException {
      rethrow;
    } catch (_) {
      throw const NotificationException(
        'Unable to read saved notifications from local storage.',
      );
    }
  }

  @override
  Future<List<AppNotification>> markAsRead(String notificationId) async {
    final prefs = await _prefs();
    final current = await getNotifications();
    final updated = current
        .map(
          (item) =>
              item.id == notificationId ? item.copyWith(isRead: true) : item,
        )
        .toList(growable: false);
    await _persistNotifications(prefs, updated);
    return List<AppNotification>.unmodifiable(_sorted(updated));
  }

  @override
  Future<List<AppNotification>> markAllAsRead() async {
    final prefs = await _prefs();
    final current = await getNotifications();
    final updated = current
        .map((item) => item.isRead ? item : item.copyWith(isRead: true))
        .toList(growable: false);
    await _persistNotifications(prefs, updated);
    return List<AppNotification>.unmodifiable(_sorted(updated));
  }

  @override
  Future<List<AppNotification>> deleteNotification(String notificationId) async {
    final prefs = await _prefs();
    final current = await getNotifications();
    final updated = current
        .where((item) => item.id != notificationId)
        .toList(growable: false);

    final deletedIds = <String>{
      ...(prefs.getStringList(_deletedIdsKey) ?? const <String>[]),
      notificationId,
    };
    await prefs.setStringList(_deletedIdsKey, deletedIds.toList(growable: false));
    await _persistNotifications(prefs, updated);
    return List<AppNotification>.unmodifiable(_sorted(updated));
  }

  @override
  Future<List<AppNotification>> restoreSampleNotifications() async {
    final prefs = await _prefs();
    await prefs.remove(_deletedIdsKey);
    final seeded = _createSampleNotifications();
    await _persistNotifications(prefs, seeded);
    await prefs.setBool(_initializedKey, true);
    return List<AppNotification>.unmodifiable(_sorted(seeded));
  }

  Future<void> _persistNotifications(
    SharedPreferences prefs,
    List<AppNotification> items,
  ) async {
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    final saved = await prefs.setString(_notificationsKey, encoded);
    if (!saved) {
      throw const NotificationException('Could not save notification changes.');
    }
  }

  List<AppNotification> _sorted(List<AppNotification> items) {
    final copy = List<AppNotification>.from(items);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  /// Local sample notifications used for frontend demonstration.
  static List<AppNotification> _createSampleNotifications() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'sample_registration_1',
        type: NotificationType.registrationSuccessful,
        title: 'Registration Successful',
        message:
            'Your registration for AI & Data Science Career Seminar was successful.',
        createdAt: now.subtract(const Duration(minutes: 18)),
        isRead: false,
        eventId: 2,
        eventTitle: 'AI & Data Science Career Seminar',
        isSample: true,
      ),
      AppNotification(
        id: 'sample_reminder_2',
        type: NotificationType.eventReminder,
        title: 'Event Reminder',
        message:
            'Reminder: Entrepreneurship & Startup Pitch Night is coming soon.',
        createdAt: now.subtract(const Duration(hours: 2)),
        isRead: false,
        eventId: 5,
        eventTitle: 'Entrepreneurship & Startup Pitch Night',
        isSample: true,
      ),
      AppNotification(
        id: 'sample_new_event_3',
        type: NotificationType.newEventAvailable,
        title: 'New Event Available',
        message: 'A new university event is now available. Check it out!',
        createdAt: now.subtract(const Duration(hours: 6)),
        isRead: false,
        eventId: 1,
        eventTitle: 'Flutter & Mobile App Innovation Workshop',
        isSample: true,
      ),
      AppNotification(
        id: 'sample_updated_4',
        type: NotificationType.eventUpdated,
        title: 'Event Updated',
        message:
            'The details of NUM Inter-Faculty Basketball Cup have been updated.',
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
        eventId: 3,
        eventTitle: 'NUM Inter-Faculty Basketball Cup',
        isSample: true,
      ),
      AppNotification(
        id: 'sample_cancelled_5',
        type: NotificationType.eventCancelled,
        title: 'Event Cancelled',
        message: 'Campus Photography Meetup has been cancelled.',
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
        eventId: null,
        eventTitle: 'Campus Photography Meetup',
        isSample: true,
      ),
    ];
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_model.dart';
import '../services/notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(),
);

final notificationProvider =
    AsyncNotifierProvider<NotificationController, List<AppNotification>>(
      NotificationController.new,
    );

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationProvider).value ?? const [];
  return notifications.where((item) => item.isUnread).length;
});

class NotificationController extends AsyncNotifier<List<AppNotification>> {
  NotificationService get _service => ref.read(notificationServiceProvider);

  @override
  Future<List<AppNotification>> build() => _service.getNotifications();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.getNotifications);
  }

  Future<void> markAsRead(String notificationId) async {
    final current = state.value;
    if (current != null) {
      final target = current.where((n) => n.id == notificationId).firstOrNull;
      if (target != null && target.isRead) return;
    }

    final updated = await _service.markAsRead(notificationId);
    state = AsyncData(updated);
  }

  Future<void> markAllAsRead() async {
    final current = state.value;
    if (current == null || current.every((n) => n.isRead)) return;

    final updated = await _service.markAllAsRead();
    state = AsyncData(updated);
  }

  Future<void> deleteNotification(String notificationId) async {
    final updated = await _service.deleteNotification(notificationId);
    state = AsyncData(updated);
  }

  Future<void> restoreSamples() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.restoreSampleNotifications);
  }
}

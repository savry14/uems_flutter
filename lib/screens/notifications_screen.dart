import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/notification_model.dart';
import '../providers/event_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/branding.dart';
import 'event_details_screen.dart';

/// Displays local in-app notifications with read/unread tracking, deletion,
/// and navigation to related university events.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: () => _markAllAsRead(context, ref),
                child: const Text('Mark all read'),
              ),
            ),
        ],
      ),
      body: notifications.when(
        loading: () => const AppLoadingList(count: 4),
        error: (error, _) => Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppEmptyState(
                  title: 'Could not load notifications',
                  message: error.toString(),
                  icon: Icons.cloud_off_outlined,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: ElevatedButton(
                    onPressed: () =>
                        ref.read(notificationProvider.notifier).refresh(),
                    child: const Text('Try again'),
                  ),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return _EmptyNotificationsView(
              onRestoreSamples: () => _restoreSamples(context, ref),
            );
          }

          final hasSamples = items.any((item) => item.isSample);

          return RefreshIndicator(
            onRefresh: () => ref.read(notificationProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              itemCount: items.length + 1,
              separatorBuilder: (_, index) =>
                  SizedBox(height: index == 0 ? 12 : 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _NotificationsSummaryBar(
                    totalCount: items.length,
                    unreadCount: unreadCount,
                    hasSamples: hasSamples,
                  );
                }

                final notification = items[index - 1];
                return Dismissible(
                  key: ValueKey(notification.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                    ),
                  ),
                  onDismissed: (_) =>
                      _deleteNotification(context, ref, notification.id),
                  child: _NotificationCard(
                    notification: notification,
                    onTap: () => _handleNotificationTap(
                      context,
                      ref,
                      notification,
                    ),
                    onMarkRead: notification.isUnread
                        ? () => _markAsRead(context, ref, notification.id)
                        : null,
                    onDelete: () =>
                        _deleteNotification(context, ref, notification.id),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleNotificationTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    await _markAsRead(context, ref, notification.id);
    if (!context.mounted) return;

    final eventId = notification.eventId;
    if (eventId == null ||
        notification.type == NotificationType.eventCancelled) {
      final label = notification.eventTitle ?? 'This event';
      final message = notification.type == NotificationType.eventCancelled
          ? '$label has been cancelled and is no longer available.'
          : 'No event details are linked to this notification.';
      _showFeedback(context, message);
      return;
    }

    final events = ref.read(eventProvider).value;
    if (events != null && !events.any((event) => event.id == eventId)) {
      _showFeedback(context, 'This event is no longer available.');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(eventId: eventId),
      ),
    );
  }

  Future<void> _markAsRead(
    BuildContext context,
    WidgetRef ref,
    String notificationId,
  ) async {
    try {
      await ref.read(notificationProvider.notifier).markAsRead(notificationId);
    } catch (error) {
      if (context.mounted) {
        _showFeedback(context, error.toString());
      }
    }
  }

  Future<void> _markAllAsRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationProvider.notifier).markAllAsRead();
    } catch (error) {
      if (context.mounted) {
        _showFeedback(context, error.toString());
      }
    }
  }

  Future<void> _deleteNotification(
    BuildContext context,
    WidgetRef ref,
    String notificationId,
  ) async {
    try {
      await ref
          .read(notificationProvider.notifier)
          .deleteNotification(notificationId);
      if (context.mounted) {
        _showFeedback(context, 'Notification deleted');
      }
    } catch (error) {
      if (context.mounted) {
        _showFeedback(context, error.toString());
      }
    }
  }

  Future<void> _restoreSamples(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationProvider.notifier).restoreSamples();
    } catch (error) {
      if (context.mounted) {
        _showFeedback(context, error.toString());
      }
    }
  }

  void _showFeedback(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _NotificationsSummaryBar extends StatelessWidget {
  const _NotificationsSummaryBar({
    required this.totalCount,
    required this.unreadCount,
    required this.hasSamples,
  });

  final int totalCount;
  final int unreadCount;
  final bool hasSamples;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusText = unreadCount > 0
        ? '$unreadCount unread of $totalCount'
        : 'All $totalCount caught up';

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        Text(
          statusText,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (hasSamples)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'Local sample feed',
              style: TextStyle(
                color: scheme.onPrimaryContainer,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDelete,
    this.onMarkRead,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onMarkRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isUnread = notification.isUnread;
    final accentColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final visual = _NotificationVisual.fromType(notification.type, isDark: isDark);

    return Material(
      color: isUnread
          ? (isDark
                ? scheme.primaryContainer.withValues(alpha: 0.45)
                : scheme.primaryContainer)
          : scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isUnread
                  ? (isDark ? accentColor.withValues(alpha: 0.45) : AppColors.royalBlueSoft)
                  : scheme.outline,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: visual.iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  visual.icon,
                  color: visual.iconColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: isUnread
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              notification.relativeTimestamp(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isUnread
                                    ? accentColor
                                    : theme.textTheme.bodySmall?.color,
                                fontWeight: isUnread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                            if (isUnread) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isUnread ? scheme.onSurface : scheme.secondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (notification.hasEventLink &&
                              notification.type !=
                                  NotificationType.eventCancelled)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View event',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: accentColor,
                                ),
                              ],
                            )
                          else if (notification.title != notification.type.label)
                            Text(
                              notification.type.label,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (onMarkRead != null)
                                IconButton(
                                  tooltip: 'Mark as read',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(
                                    minWidth: 34,
                                    minHeight: 34,
                                  ),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    Icons.mark_email_read_outlined,
                                    size: 19,
                                    color: accentColor,
                                  ),
                                  onPressed: onMarkRead,
                                ),
                              IconButton(
                                tooltip: 'Delete notification',
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                  color: scheme.secondary,
                                ),
                                onPressed: onDelete,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotificationsView extends StatelessWidget {
  const _EmptyNotificationsView({required this.onRestoreSamples});

  final VoidCallback onRestoreSamples;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppEmptyState(
              title: 'No notifications yet',
              message:
                  'Event registration confirmations, updates, and reminders will appear here.',
              icon: Icons.notifications_none_rounded,
            ),
            TextButton.icon(
              onPressed: onRestoreSamples,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Load sample notifications'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationVisual {
  const _NotificationVisual({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  factory _NotificationVisual.fromType(
    NotificationType type, {
    required bool isDark,
  }) {
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final infoColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final dangerColor = isDark ? AppColors.darkDanger : AppColors.danger;
    final warningColor = isDark ? AppColors.darkWarning : AppColors.warning;

    return switch (type) {
      NotificationType.registrationSuccessful => _NotificationVisual(
        icon: Icons.check_circle_outline_rounded,
        iconColor: successColor,
        iconBackground: successColor.withValues(alpha: 0.14),
      ),
      NotificationType.eventUpdated => _NotificationVisual(
        icon: Icons.edit_calendar_outlined,
        iconColor: infoColor,
        iconBackground: infoColor.withValues(alpha: 0.14),
      ),
      NotificationType.eventCancelled => _NotificationVisual(
        icon: Icons.event_busy_outlined,
        iconColor: dangerColor,
        iconBackground: dangerColor.withValues(alpha: 0.14),
      ),
      NotificationType.newEventAvailable => _NotificationVisual(
        icon: Icons.campaign_outlined,
        iconColor: infoColor,
        iconBackground: infoColor.withValues(alpha: 0.14),
      ),
      NotificationType.eventReminder => _NotificationVisual(
        icon: Icons.notifications_active_outlined,
        iconColor: warningColor,
        iconBackground: warningColor.withValues(alpha: 0.14),
      ),
    };
  }
}

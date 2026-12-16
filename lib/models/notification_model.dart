import 'package:intl/intl.dart';

/// Supported in-app notification categories for NUM Events.
enum NotificationType {
  registrationSuccessful(
    key: 'registration_successful',
    label: 'Registration Successful',
  ),
  eventUpdated(
    key: 'event_updated',
    label: 'Event Updated',
  ),
  eventCancelled(
    key: 'event_cancelled',
    label: 'Event Cancelled',
  ),
  newEventAvailable(
    key: 'new_event_available',
    label: 'New Event Available',
  ),
  eventReminder(
    key: 'event_reminder',
    label: 'Event Reminder',
  );

  const NotificationType({
    required this.key,
    required this.label,
  });

  final String key;
  final String label;

  static NotificationType fromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final value in NotificationType.values) {
      if (value.key == normalized) return value;
    }
    return NotificationType.newEventAvailable;
  }
}

/// Reusable local notification record stored on-device for NUM Events.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.eventId,
    this.eventTitle,
    this.isSample = false,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;
  final int? eventId;
  final String? eventTitle;

  /// Marks clearly identified local sample notifications used when backend
  /// notification feeds are not present.
  final bool isSample;

  bool get isUnread => !isRead;

  bool get hasEventLink => eventId != null;

  String get formattedDate => DateFormat('MMM d, yyyy · h:mm a').format(createdAt);

  String relativeTimestamp([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.isNegative || diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return 'Yesterday';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    }
    return DateFormat('MMM d, yyyy').format(createdAt);
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawEventId = json['event_id'] ?? json['eventId'];
    final parsedEventId = switch (rawEventId) {
      int value => value,
      num value => value.toInt(),
      _ => int.tryParse(rawEventId?.toString() ?? ''),
    };

    return AppNotification(
      id: (json['id'] ?? '').toString(),
      type: NotificationType.fromKey(json['type']?.toString()),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      isRead: json['is_read'] == true || json['isRead'] == true,
      eventId: parsedEventId,
      eventTitle: json['event_title']?.toString() ?? json['eventTitle']?.toString(),
      isSample: json['is_sample'] == true || json['isSample'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.key,
      'title': title,
      'message': message,
      'created_at': createdAt.toIso8601String(),
      'is_read': isRead,
      if (eventId != null) 'event_id': eventId,
      if (eventTitle != null) 'event_title': eventTitle,
      'is_sample': isSample,
    };
  }

  AppNotification copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? message,
    DateTime? createdAt,
    bool? isRead,
    int? eventId,
    String? eventTitle,
    bool? isSample,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      eventId: eventId ?? this.eventId,
      eventTitle: eventTitle ?? this.eventTitle,
      isSample: isSample ?? this.isSample,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppNotification &&
        other.id == id &&
        other.type == type &&
        other.title == title &&
        other.message == message &&
        other.createdAt == createdAt &&
        other.isRead == isRead &&
        other.eventId == eventId &&
        other.eventTitle == eventTitle &&
        other.isSample == isSample;
  }

  @override
  int get hashCode => Object.hash(
        id,
        type,
        title,
        message,
        createdAt,
        isRead,
        eventId,
        eventTitle,
        isSample,
      );
}

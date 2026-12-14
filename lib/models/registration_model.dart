import 'package:intl/intl.dart';

import 'event_model.dart';

/// Normalized registration lifecycle statuses matching the `registration` table.
class RegistrationStatus {
  RegistrationStatus._();

  static const String upcoming = 'upcoming';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
}

/// Represents a student event registration (`registration` table).
class RegistrationModel {
  const RegistrationModel({
    required this.id,
    required this.userId,
    required this.eventId,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.major,
    required this.registrationDate,
    required this.status,
    this.event,
  });

  final int id;
  final int userId;
  final int eventId;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String major;
  final DateTime registrationDate;
  final String status;

  /// Optional eager-loaded event for API responses or joined UI views.
  final EventModel? event;

  String get normalizedStatus => status.trim().toLowerCase();

  bool get isCancelled => normalizedStatus == RegistrationStatus.cancelled;

  /// Resolves the effective tab bucket (`upcoming`, `completed`, or `cancelled`)
  /// using both the stored registration status and the associated event date.
  String effectiveStatus(EventModel? resolvedEvent) {
    if (isCancelled) return RegistrationStatus.cancelled;
    if (normalizedStatus == RegistrationStatus.completed) {
      return RegistrationStatus.completed;
    }
    final targetEvent = resolvedEvent ?? event;
    if (targetEvent != null && targetEvent.isPast) {
      return RegistrationStatus.completed;
    }
    return RegistrationStatus.upcoming;
  }

  String get formattedRegistrationDate =>
      DateFormat('MMM d, yyyy').format(registrationDate);

  factory RegistrationModel.fromJson(Map<String, dynamic> json) {
    return RegistrationModel(
      id: _parseInt(json['id']),
      userId: _parseInt(json['user_id'] ?? json['userId']),
      eventId: _parseInt(json['event_id'] ?? json['eventId']),
      fullName: (json['full_name'] ?? json['fullName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'] ?? '')
          .toString(),
      major: (json['major'] ?? '').toString().trim(),
      registrationDate: DateTime.tryParse(
            (json['registration_date'] ?? json['registrationDate'] ?? '')
                .toString(),
          ) ??
          DateTime.now(),
      status: (json['status'] ?? RegistrationStatus.upcoming).toString(),
      event: json['event'] is Map<String, dynamic>
          ? EventModel.fromJson(json['event'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'event_id': eventId,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'major': major,
      'registration_date': registrationDate.toIso8601String(),
      'status': status,
      if (event != null) 'event': event!.toJson(),
    };
  }

  RegistrationModel copyWith({
    int? id,
    int? userId,
    int? eventId,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? major,
    DateTime? registrationDate,
    String? status,
    EventModel? event,
  }) {
    return RegistrationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      eventId: eventId ?? this.eventId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      major: major ?? this.major,
      registrationDate: registrationDate ?? this.registrationDate,
      status: status ?? this.status,
      event: event ?? this.event,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RegistrationModel &&
        other.id == id &&
        other.userId == userId &&
        other.eventId == eventId &&
        other.fullName == fullName &&
        other.email == email &&
        other.phoneNumber == phoneNumber &&
        other.major == major &&
        other.registrationDate == registrationDate &&
        other.status == status &&
        other.event == event;
  }

  @override
  int get hashCode => Object.hash(
        id,
        userId,
        eventId,
        fullName,
        email,
        phoneNumber,
        major,
        registrationDate,
        status,
        event,
      );
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

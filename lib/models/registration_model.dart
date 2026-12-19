import 'package:intl/intl.dart';

import 'event_model.dart';
import 'user_model.dart';

/// Normalized registration lifecycle statuses matching the `registration` table.
class RegistrationStatus {
  RegistrationStatus._();

  static const String active = 'active';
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
    this.fullName = '',
    this.email = '',
    this.phoneNumber = '',
    this.major = '',
    required this.registrationDate,
    required this.status,
    this.apiEffectiveStatus,
    this.apiCanCancel,
    this.user,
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
  final String? apiEffectiveStatus;
  final bool? apiCanCancel;

  /// Optional eager-loaded user for API responses or joined UI views.
  final UserModel? user;

  /// Optional eager-loaded event for API responses or joined UI views.
  final EventModel? event;

  String get normalizedStatus => status.trim().toLowerCase();

  bool get isCancelled => normalizedStatus == RegistrationStatus.cancelled;

  /// Resolves the effective tab bucket (`upcoming`, `completed`, or `cancelled`)
  /// using backend `effective_status` when available, otherwise stored status and event date.
  String effectiveStatus(EventModel? resolvedEvent) {
    if (isCancelled) return RegistrationStatus.cancelled;
    final apiStatus = apiEffectiveStatus?.trim().toLowerCase();
    if (apiStatus == RegistrationStatus.cancelled ||
        apiStatus == RegistrationStatus.completed ||
        apiStatus == RegistrationStatus.upcoming) {
      return apiStatus!;
    }
    if (normalizedStatus == RegistrationStatus.completed) {
      return RegistrationStatus.completed;
    }
    final targetEvent = resolvedEvent ?? event;
    if (targetEvent != null && targetEvent.isPast) {
      return RegistrationStatus.completed;
    }
    return RegistrationStatus.upcoming;
  }

  /// Whether this registration can be cancelled via `/api/registrations/{id}/cancel`.
  bool canCancel(EventModel? resolvedEvent) {
    if (isCancelled) return false;
    if (apiCanCancel != null) return apiCanCancel!;
    return effectiveStatus(resolvedEvent) == RegistrationStatus.upcoming;
  }

  String get formattedRegistrationDate =>
      DateFormat('MMM d, yyyy').format(registrationDate);

  factory RegistrationModel.fromJson(Map<String, dynamic> json) {
    final parsedRegDate = DateTime.tryParse(
      (json['registration_date'] ?? json['registrationDate'] ?? '').toString(),
    );
    final localRegDate = parsedRegDate == null
        ? DateTime.now()
        : (parsedRegDate.isUtc ? parsedRegDate.toLocal() : parsedRegDate);

    return RegistrationModel(
      id: _parseInt(json['id']),
      userId: _parseInt(json['user_id'] ?? json['userId']),
      eventId: _parseInt(json['event_id'] ?? json['eventId']),
      fullName: (json['full_name'] ?? json['fullName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'] ?? '')
          .toString(),
      major: (json['major'] ?? '').toString().trim(),
      registrationDate: localRegDate,
      status: (json['status'] ?? RegistrationStatus.upcoming).toString(),
      apiEffectiveStatus:
          json['effective_status']?.toString() ??
          json['effectiveStatus']?.toString(),
      apiCanCancel: json['can_cancel'] is bool
          ? json['can_cancel'] as bool
          : (json['canCancel'] is bool ? json['canCancel'] as bool : null),
      user: json['user'] is Map<String, dynamic>
          ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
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
      if (apiEffectiveStatus != null) 'effective_status': apiEffectiveStatus,
      if (apiCanCancel != null) 'can_cancel': apiCanCancel,
      if (user != null) 'user': user!.toJson(),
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
    String? apiEffectiveStatus,
    bool? apiCanCancel,
    UserModel? user,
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
      apiEffectiveStatus: apiEffectiveStatus ?? this.apiEffectiveStatus,
      apiCanCancel: apiCanCancel ?? this.apiCanCancel,
      user: user ?? this.user,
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
        other.apiEffectiveStatus == apiEffectiveStatus &&
        other.apiCanCancel == apiCanCancel &&
        other.user == user &&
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
    apiEffectiveStatus,
    apiCanCancel,
    user,
    event,
  );
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

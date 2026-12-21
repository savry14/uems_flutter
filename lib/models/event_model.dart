import 'package:intl/intl.dart';

import '../services/api_config.dart';

/// Supported university event categories matching the Laravel `Event::CATEGORIES`.
class EventCategory {
  EventCategory._();

  static const String all = 'All';
  static const String workshop = 'Workshop';
  static const String seminar = 'Seminar';
  static const String sports = 'Sports';
  static const String others = 'Others';

  // Legacy category constants preserved for backward compatibility with unit tests.
  static const String technology = 'Technology';
  static const String education = 'Education';
  static const String competition = 'Competition';
  static const String career = 'Career';
  static const String universityActivities = 'University Activities';

  static const List<String> browseFilters = [
    all,
    workshop,
    seminar,
    sports,
    others,
  ];

  static const List<String> homeCategories = [
    workshop,
    seminar,
    sports,
    others,
  ];
}

/// Represents a university event (`events` table).
class EventModel {
  const EventModel({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.image,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.capacity,
    this.registeredCount = 0,
    this.isFeatured = false,
    this.isUpcoming,
  });

  final int id;
  final String title;
  final String category;
  final String description;
  final String image;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String location;
  final int capacity;
  final int registeredCount;
  final bool isFeatured;
  final bool? isUpcoming;

  int get remainingSpots => (capacity - registeredCount).clamp(0, capacity);

  bool get isFull => registeredCount >= capacity;

  double get occupancyRatio =>
      capacity <= 0 ? 1.0 : (registeredCount / capacity).clamp(0.0, 1.0);

  /// True when the event has ended according to the API `is_upcoming` flag,
  /// or when the event date is strictly before today's calendar date.
  bool get isPast {
    if (isUpcoming != null) return !isUpcoming!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(date.year, date.month, date.day);
    return eventDay.isBefore(today);
  }

  String get formattedDate => DateFormat('EEE, MMM d, yyyy').format(date);

  String get shortDate => DateFormat('MMM d, yyyy').format(date);

  String get timeRange => '$startTime - $endTime';

  String get capacityText => '$registeredCount / $capacity seats';

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['date'] ?? '').toString();
    final parsedDate = DateTime.tryParse(rawDate);
    final localDate = parsedDate == null
        ? DateTime.now()
        : (parsedDate.isUtc ? parsedDate.toLocal() : parsedDate);

    return EventModel(
      id: _parseInt(json['id']),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? EventCategory.others).toString(),
      description: (json['description'] ?? '').toString(),
      image: _firstStorageImageUrl([
        json['image_url'],
        json['image_path'],
        json['image'],
      ]),
      date: localDate,
      startTime: _formatTime(
        (json['start_time'] ?? json['startTime'] ?? '').toString(),
      ),
      endTime: _formatTime(
        (json['end_time'] ?? json['endTime'] ?? '').toString(),
      ),
      location: (json['location'] ?? '').toString(),
      capacity: _parseInt(json['seats'] ?? json['capacity']),
      registeredCount: _parseInt(
        json['registration_count'] ??
            json['registered_count'] ??
            json['registeredCount'],
      ),
      isFeatured: json['is_featured'] == true || json['isFeatured'] == true,
      isUpcoming: json['is_upcoming'] is bool
          ? json['is_upcoming'] as bool
          : (json['isUpcoming'] is bool ? json['isUpcoming'] as bool : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'description': description,
      'image': image,
      'date': DateFormat('yyyy-MM-dd').format(date),
      'start_time': startTime,
      'end_time': endTime,
      'location': location,
      'seats': capacity,
      'capacity': capacity,
      'registration_count': registeredCount,
      'registered_count': registeredCount,
      'is_featured': isFeatured,
      if (isUpcoming != null) 'is_upcoming': isUpcoming,
    };
  }

  EventModel copyWith({
    int? id,
    String? title,
    String? category,
    String? description,
    String? image,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? location,
    int? capacity,
    int? registeredCount,
    bool? isFeatured,
    bool? isUpcoming,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      image: image ?? this.image,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      capacity: capacity ?? this.capacity,
      registeredCount: registeredCount ?? this.registeredCount,
      isFeatured: isFeatured ?? this.isFeatured,
      isUpcoming: isUpcoming ?? this.isUpcoming,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EventModel &&
        other.id == id &&
        other.title == title &&
        other.category == category &&
        other.description == description &&
        other.image == image &&
        other.date == date &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.location == location &&
        other.capacity == capacity &&
        other.registeredCount == registeredCount &&
        other.isFeatured == isFeatured &&
        other.isUpcoming == isUpcoming;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    category,
    description,
    image,
    date,
    startTime,
    endTime,
    location,
    capacity,
    registeredCount,
    isFeatured,
    isUpcoming,
  );
}

String _firstStorageImageUrl(Iterable<dynamic> values) {
  for (final value in values) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) continue;

    // Resolve local backend storage paths and rewrite 127.0.0.1/localhost
    // media URLs so they match the active runtime origin (e.g. 10.0.2.2 on
    // Android emulator).
    final resolved = ApiConfig.resolveMediaUrl(text);
    if (resolved.isNotEmpty) return resolved;

    // Keep external image URLs (such as Unsplash) working as well.
    if (text.startsWith('http://') || text.startsWith('https://')) {
      return text;
    }
  }
  return '';
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _formatTime(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final match = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(trimmed);
  if (match == null) return trimmed;
  final hour = int.tryParse(match.group(1)!);
  final minute = int.tryParse(match.group(2)!);
  if (hour == null || minute == null || hour > 23 || minute > 59) {
    return trimmed;
  }
  return DateFormat('hh:mm a').format(DateTime(2000, 1, 1, hour, minute));
}

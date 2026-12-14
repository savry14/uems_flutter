import 'package:intl/intl.dart';

/// Supported university event categories.
class EventCategory {
  EventCategory._();

  static const String all = 'All';
  static const String technology = 'Technology';
  static const String education = 'Education';
  static const String workshop = 'Workshop';
  static const String seminar = 'Seminar';
  static const String competition = 'Competition';
  static const String career = 'Career';
  static const String universityActivities = 'University Activities';

  static const List<String> browseFilters = [
    all,
    technology,
    education,
    workshop,
    seminar,
    competition,
    career,
    universityActivities,
  ];

  static const List<String> homeCategories = [
    technology,
    education,
    workshop,
    seminar,
    competition,
    career,
    universityActivities,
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

  int get remainingSpots => (capacity - registeredCount).clamp(0, capacity);

  bool get isFull => registeredCount >= capacity;

  double get occupancyRatio =>
      capacity <= 0 ? 1.0 : (registeredCount / capacity).clamp(0.0, 1.0);

  /// True when the event date is strictly before today's calendar date.
  bool get isPast {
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
    return EventModel(
      id: _parseInt(json['id']),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? EventCategory.universityActivities)
          .toString(),
      description: (json['description'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      startTime: (json['start_time'] ?? json['startTime'] ?? '').toString(),
      endTime: (json['end_time'] ?? json['endTime'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      capacity: _parseInt(json['capacity']),
      registeredCount: _parseInt(
        json['registered_count'] ?? json['registeredCount'],
      ),
      isFeatured: json['is_featured'] == true || json['isFeatured'] == true,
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
      'capacity': capacity,
      'registered_count': registeredCount,
      'is_featured': isFeatured,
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
        other.isFeatured == isFeatured;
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
  );
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

/// Aggregate dashboard statistics returned by `GET /api/admin/stats`.
class AdminStatsModel {
  const AdminStatsModel({
    required this.totalUsers,
    required this.totalStudents,
    required this.totalAdmins,
    required this.totalEvents,
    required this.upcomingEvents,
    required this.totalRegistrations,
    required this.activeRegistrations,
  });

  final int totalUsers;
  final int totalStudents;
  final int totalAdmins;
  final int totalEvents;
  final int upcomingEvents;
  final int totalRegistrations;
  final int activeRegistrations;

  factory AdminStatsModel.fromJson(Map<String, dynamic> json) {
    int parse(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return AdminStatsModel(
      totalUsers: parse(json['total_users']),
      totalStudents: parse(json['total_students']),
      totalAdmins: parse(json['total_admins']),
      totalEvents: parse(json['total_events']),
      upcomingEvents: parse(json['upcoming_events']),
      totalRegistrations: parse(json['total_registrations']),
      activeRegistrations: parse(json['active_registrations']),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/admin_stats_model.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';

final adminStatsProvider = FutureProvider.autoDispose<AdminStatsModel?>(
  (ref) async {
    final user = ref.watch(authProvider).value;
    if (user == null || !user.isAdmin) {
      return null;
    }

    final response = await ApiClient().get('/admin/stats');
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Invalid admin stats response from server.');
    }
    return AdminStatsModel.fromJson(data);
  },
);

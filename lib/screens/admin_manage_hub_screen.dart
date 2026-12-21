import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../providers/admin_stats_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/access_denied_view.dart';
import 'events_management_screen.dart';
import 'registrations_management_screen.dart';
import 'users_management_screen.dart';

/// Dedicated management hub tab for administrators.
class AdminManageHubScreen extends ConsumerWidget {
  const AdminManageHubScreen({super.key});

  Future<void> _openCreateUser(BuildContext context) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const UserFormScreen()),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('User created successfully.'),
        ),
      );
    }
  }

  Future<void> _openCreateEvent(BuildContext context) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const EventFormScreen()),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Event created successfully.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null || !user.isAdmin) {
      return const AccessDeniedView();
    }

    final stats = ref.watch(adminStatsProvider).value;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final brandColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminStatsProvider);
        await ref.read(adminStatsProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Text('Management Center', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Choose a section below to view, create, edit, or delete records.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          _ManageSectionCard(
            icon: Icons.event_available_outlined,
            accentColor: brandColor,
            title: 'Events',
            badgeText: stats != null ? '${stats.totalEvents} total' : null,
            subtitle: stats != null
                ? '${stats.upcomingEvents} upcoming · Create, edit posters, and track seats'
                : 'Create, edit posters, track seats, and delete events',
            primaryLabel: 'Open Events',
            onOpen: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EventsManagementScreen()),
            ),
            secondaryLabel: 'Create Event',
            secondaryIcon: Icons.add_rounded,
            onSecondary: () => _openCreateEvent(context),
          ),
          const SizedBox(height: 14),
          _ManageSectionCard(
            icon: Icons.manage_accounts_outlined,
            accentColor: brandColor,
            title: 'Users',
            badgeText: stats != null ? '${stats.totalUsers} total' : null,
            subtitle: stats != null
                ? '${stats.totalStudents} students · ${stats.totalAdmins} admins'
                : 'Search users, assign roles, and manage accounts',
            primaryLabel: 'Open Users',
            onOpen: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UsersManagementScreen()),
            ),
            secondaryLabel: 'Add User',
            secondaryIcon: Icons.person_add_outlined,
            onSecondary: () => _openCreateUser(context),
          ),
          const SizedBox(height: 14),
          _ManageSectionCard(
            icon: Icons.assignment_ind_outlined,
            accentColor: brandColor,
            title: 'Registrations',
            badgeText: stats != null
                ? '${stats.activeRegistrations} active'
                : null,
            subtitle: stats != null
                ? '${stats.totalRegistrations} total sign-ups · Filter, edit, or cancel'
                : 'Review, filter by event/status, edit, or cancel sign-ups',
            primaryLabel: 'Open Registrations',
            onOpen: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RegistrationsManagementScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageSectionCard extends StatelessWidget {
  const _ManageSectionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onOpen,
    this.badgeText,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final VoidCallback onOpen;
  final String? badgeText;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: accentColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (badgeText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                badgeText!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: accentColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (secondaryLabel != null && onSecondary != null)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: onOpen,
                      child: Text(
                        primaryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: onSecondary,
                      icon: Icon(secondaryIcon ?? Icons.add_rounded, size: 18),
                      label: Text(
                        secondaryLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              )
            else
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: AppColors.white,
                ),
                onPressed: onOpen,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(primaryLabel),
              ),
          ],
        ),
      ),
    );
  }
}

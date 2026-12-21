import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/profile_avatar.dart';
import 'edit_profile_screen.dart';
import 'events_management_screen.dart';
import 'registrations_management_screen.dart';
import 'users_management_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final themeMode = ref.watch(themeProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: scheme.outline),
              ),
              child: Column(
                children: [
                  UserAvatar(user: user, radius: 42, showEditButton: true),
                  const SizedBox(height: 14),
                  Text(user.name, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(user.email),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: user.isAdmin
                              ? AppColors.royalBlue
                              : scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              user.isAdmin
                                  ? Icons.admin_panel_settings_outlined
                                  : Icons.school_outlined,
                              size: 14,
                              color: user.isAdmin
                                  ? AppColors.white
                                  : scheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              user.roleDisplay,
                              style: TextStyle(
                                color: user.isAdmin
                                    ? AppColors.white
                                    : scheme.onPrimaryContainer,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          'User #${user.id}',
                          style: TextStyle(
                            color: scheme.onPrimaryContainer,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Account details', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  _ProfileRow(
                    icon: Icons.person_outline,
                    label: 'Name',
                    value: user.name,
                  ),
                  const Divider(height: 1),
                  _ProfileRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: user.email,
                  ),
                  const Divider(height: 1),
                  _ProfileRow(
                    icon: user.isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.school_outlined,
                    label: 'Role',
                    value: user.roleDisplay,
                  ),
                  const Divider(height: 1),
                  _ProfileRow(
                    icon: Icons.badge_outlined,
                    label: 'Account ID',
                    value: '#${user.id}',
                  ),
                ],
              ),
            ),
            if (user.isAdmin) ...[
              const SizedBox(height: 24),
              Text('Management', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    _ManagementTile(
                      icon: Icons.manage_accounts_outlined,
                      title: 'User Management',
                      subtitle: 'Create, view, edit, and delete users',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const UsersManagementScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _ManagementTile(
                      icon: Icons.event_available_outlined,
                      title: 'Event Management',
                      subtitle: 'Create, update, search, and delete events',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EventsManagementScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _ManagementTile(
                      icon: Icons.assignment_ind_outlined,
                      title: 'Registration Management',
                      subtitle: 'Create, edit, cancel, and delete registrations',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const RegistrationsManagementScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit profile'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => _logout(context, ref),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    return ListTile(
      leading: Icon(icon, color: accent),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_circle_rounded, color: accent)
          : const Icon(Icons.radio_button_unchecked),
      onTap: onTap,
    );
  }
}

class _ManagementTile extends StatelessWidget {
  const _ManagementTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    return ListTile(
      leading: Icon(icon, color: accent),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

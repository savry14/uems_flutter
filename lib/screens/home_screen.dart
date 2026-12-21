import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/admin_stats_model.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../providers/admin_stats_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/registration_provider.dart';
import '../widgets/branding.dart';
import '../widgets/event_card.dart';
import '../widgets/theme_toggle_button.dart';
import 'admin_manage_hub_screen.dart';
import 'event_details_screen.dart';
import 'events_management_screen.dart';
import 'events_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'registered_screen.dart';
import 'registrations_management_screen.dart';
import 'users_management_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final isAdmin = ref.watch(authProvider).value?.isAdmin ?? false;
    final pages = [
      if (isAdmin)
        const _AdminDashboardTab()
      else
        _StudentHomeTab(onBrowse: () => setState(() => _index = 1)),
      const EventsScreen(),
      if (isAdmin) const AdminManageHubScreen() else const RegisteredScreen(),
      const ProfileScreen(),
    ];
    final titles = [
      isAdmin ? 'Admin Dashboard' : 'Discover',
      'Explore events',
      if (isAdmin) 'Manage' else 'My registrations',
      'Profile',
    ];
    return Scaffold(
      appBar: AppBar(
        title: _index == 0
            ? const NumBrand(compact: true)
            : Text(titles[_index]),
        actions: [
          const ThemeToggleButton(),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Notifications',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              ),
              icon: Badge.count(
                count: unreadCount,
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.danger,
                textColor: AppColors.white,
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(
            icon: Icon(
              isAdmin ? Icons.dashboard_outlined : Icons.home_outlined,
            ),
            selectedIcon: Icon(
              isAdmin ? Icons.dashboard_rounded : Icons.home_rounded,
            ),
            label: isAdmin ? 'Dashboard' : 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Events',
          ),
          NavigationDestination(
            icon: Icon(
              isAdmin
                  ? Icons.admin_panel_settings_outlined
                  : Icons.bookmark_outline,
            ),
            selectedIcon: Icon(
              isAdmin
                  ? Icons.admin_panel_settings_rounded
                  : Icons.bookmark_rounded,
            ),
            label: isAdmin ? 'Manage' : 'Registered',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardTab extends ConsumerWidget {
  const _AdminDashboardTab();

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final adminStats = ref.watch(adminStatsProvider);
    final events = ref.watch(eventProvider).value ?? const <EventModel>[];
    final allRegs = ref.watch(allRegistrationsProvider);
    final stats = adminStats.value;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminStatsProvider);
        await Future.wait([
          ref.read(eventProvider.notifier).refresh(),
          ref.read(allRegistrationsProvider.notifier).refresh(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          _WelcomePanel(
            name: user?.name.split(' ').first ?? 'Admin',
            isAdmin: true,
            subtitle: stats != null
                ? '${stats.upcomingEvents} upcoming events · ${stats.activeRegistrations} active sign-ups'
                : 'Overview of campus events, users, and registrations.',
          ),
          const SizedBox(height: 16),
          Text('Overview', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          _AdminKpiGrid(statsAsync: adminStats),
          const SizedBox(height: 16),
          Text('Quick actions', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.add_circle_outline_rounded,
                  label: 'Create Event',
                  subtitle: 'Publish a new event',
                  primary: true,
                  onTap: () => _openCreateEvent(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.person_add_alt_1_outlined,
                  label: 'Add User',
                  subtitle: 'Student or admin',
                  primary: false,
                  onTap: () => _openCreateUser(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AppSectionHeader(
            title: 'Recent registrations',
            actionLabel: 'See all',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RegistrationsManagementScreen(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _RecentRegistrationsCard(
            registrationsAsync: allRegs,
            events: events,
          ),
        ],
      ),
    );
  }
}

class _StudentHomeTab extends ConsumerWidget {
  const _StudentHomeTab({required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final events = ref.watch(eventProvider);
    return events.when(
      loading: () => const AppLoadingList(count: 4),
      error: (e, _) => RefreshIndicator(
        onRefresh: () => ref.read(eventProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            AppEmptyState(
              title: 'Events unavailable',
              message: 'Please pull down to try again.\n${e.toString()}',
              icon: Icons.cloud_off_outlined,
            ),
          ],
        ),
      ),
      data: (items) {
        final featured = items
            .where((event) => event.isFeatured && !event.isPast)
            .toList();
        final upcoming = items.where((event) => !event.isPast).take(4).toList();
        return RefreshIndicator(
          onRefresh: () => ref.read(eventProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _WelcomePanel(name: user?.name.split(' ').first ?? 'Student'),
              const SizedBox(height: 24),
              AppSectionHeader(
                title: 'Explore by category',
                actionLabel: 'View all',
                onAction: onBrowse,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: EventCategory.homeCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, index) {
                    final category = EventCategory.homeCategories[index];
                    return ActionChip(
                      avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
                      label: Text(category),
                      onPressed: () {
                        ref
                            .read(selectedEventCategoryProvider.notifier)
                            .select(category);
                        onBrowse();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 26),
              AppSectionHeader(
                title: 'Featured events',
                actionLabel: 'See all',
                onAction: onBrowse,
              ),
              const SizedBox(height: 10),
              if (featured.isEmpty)
                const _InlineMessage(
                  message: 'Featured events will appear here soon.',
                )
              else
                SizedBox(
                  height: 308,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: featured.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, index) => SizedBox(
                      width: 270,
                      child: EventCard(
                        event: featured[index],
                        onTap: () => _open(context, featured[index]),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 26),
              AppSectionHeader(
                title: 'Coming up',
                actionLabel: 'Browse',
                onAction: onBrowse,
              ),
              const SizedBox(height: 10),
              if (upcoming.isEmpty)
                const _InlineMessage(
                  message: 'There are no upcoming events right now.',
                )
              else
                ...upcoming.map(
                  (event) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: EventCard(
                      event: event,
                      compact: true,
                      onTap: () => _open(context, event),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _open(BuildContext context, EventModel event) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => EventDetailsScreen(eventId: event.id)),
  );
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({
    required this.name,
    this.isAdmin = false,
    this.subtitle,
  });
  final String name;
  final bool isAdmin;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.royalBlue, AppColors.royalBlueDark],
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Hello, $name',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: .2),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'ADMIN',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Text(
                subtitle ??
                    (isAdmin
                        ? 'Overview of campus events, users, and registrations.'
                        : 'Find an experience worth showing up for.'),
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: .84),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: .13),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isAdmin
                ? Icons.admin_panel_settings_rounded
                : Icons.explore_rounded,
            color: AppColors.white,
            size: 28,
          ),
        ),
      ],
    ),
  );
}

class _AdminKpiGrid extends StatelessWidget {
  const _AdminKpiGrid({required this.statsAsync});

  final AsyncValue<AdminStatsModel?> statsAsync;

  @override
  Widget build(BuildContext context) {
    final stats = statsAsync.value;
    final isLoading = statsAsync.isLoading && stats == null;
    final hasError = statsAsync.hasError && stats == null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    String val(int? n) => isLoading ? '…' : (hasError ? '--' : '${n ?? 0}');

    final usersColor = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final eventsColor = isDark
        ? const Color(0xFFA78BFA)
        : const Color(0xFF6D28D9);
    final activeColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final upcomingColor = isDark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                icon: Icons.people_outline_rounded,
                color: usersColor,
                label: 'Total Users',
                value: val(stats?.totalUsers),
                subtitle: stats != null
                    ? '${stats.totalStudents} students · ${stats.totalAdmins} admin'
                    : 'View accounts',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const UsersManagementScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiCard(
                icon: Icons.event_outlined,
                color: eventsColor,
                label: 'Total Events',
                value: val(stats?.totalEvents),
                subtitle: stats != null
                    ? '${stats.upcomingEvents} upcoming'
                    : 'View events',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EventsManagementScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                icon: Icons.how_to_reg_outlined,
                color: activeColor,
                label: 'Active Sign-ups',
                value: val(stats?.activeRegistrations),
                subtitle: stats != null
                    ? '${stats.totalRegistrations} total'
                    : 'View sign-ups',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RegistrationsManagementScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiCard(
                icon: Icons.calendar_today_outlined,
                color: upcomingColor,
                label: 'Upcoming Events',
                value: val(stats?.upcomingEvents),
                subtitle: 'Open for students',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EventsManagementScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;

    return Material(
      color: primary ? AppColors.royalBlue : scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: primary ? null : Border.all(color: scheme.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: primary
                      ? AppColors.white.withValues(alpha: 0.2)
                      : accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: primary ? AppColors.white : accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: primary ? AppColors.white : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: primary
                            ? AppColors.white.withValues(alpha: 0.82)
                            : scheme.onSurfaceVariant,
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

class _RecentRegistrationsCard extends StatelessWidget {
  const _RecentRegistrationsCard({
    required this.registrationsAsync,
    required this.events,
  });

  final AsyncValue<List<RegistrationModel>> registrationsAsync;
  final List<EventModel> events;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final eventById = {for (final e in events) e.id: e};

    return registrationsAsync.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, _) => const _InlineMessage(
        message: 'Could not load recent registrations.',
      ),
      data: (items) {
        final recent = items.take(5).toList(growable: false);
        if (recent.isEmpty) {
          return const _InlineMessage(message: 'No registrations yet.');
        }

        return Card(
          child: Column(
            children: [
              for (var i = 0; i < recent.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Builder(
                  builder: (context) {
                    final reg = recent[i];
                    final event = eventById[reg.eventId] ?? reg.event;
                    final effective = reg.effectiveStatus(event);
                    final isCancelled = effective == RegistrationStatus.cancelled;
                    final isCompleted = effective == RegistrationStatus.completed;
                    final badgeColor = isCancelled
                        ? scheme.error
                        : (isCompleted
                              ? scheme.onSurfaceVariant
                              : (isDark
                                    ? AppColors.darkSuccess
                                    : AppColors.success));

                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          reg.fullName.trim().isNotEmpty
                              ? reg.fullName.trim()[0].toUpperCase()
                              : 'U',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      title: Text(
                        reg.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        event?.title ?? 'Event #${reg.eventId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        effective[0].toUpperCase() + effective.substring(1),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RegistrationsManagementScreen(
                            initialEventId: reg.eventId,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outline),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

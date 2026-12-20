import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/branding.dart';
import '../widgets/event_card.dart';
import '../widgets/theme_toggle_button.dart';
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
    final pages = [
      _HomeTab(onBrowse: () => setState(() => _index = 1)),
      const EventsScreen(),
      const RegisteredScreen(),
      const ProfileScreen(),
    ];
    const titles = [
      'Discover',
      'Explore events',
      'My registrations',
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
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Events',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark_rounded),
            label: 'Registered',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends ConsumerWidget {
  const _HomeTab({required this.onBrowse});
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
              const SizedBox(height: 20),
              Text('Manage', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ManageQuickCard(
                      icon: Icons.manage_accounts_outlined,
                      label: 'Manage User',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const UsersManagementScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ManageQuickCard(
                      icon: Icons.event_available_outlined,
                      label: 'Manage Event',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EventsManagementScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ManageQuickCard(
                      icon: Icons.assignment_ind_outlined,
                      label: 'Registrations',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegistrationsManagementScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
  const _WelcomePanel({required this.name});
  final String name;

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
              Text(
                'Hello, $name',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Find an experience worth showing up for.',
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: .8),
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
          child: const Icon(
            Icons.explore_rounded,
            color: AppColors.white,
            size: 28,
          ),
        ),
      ],
    ),
  );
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

class _ManageQuickCard extends StatelessWidget {
  const _ManageQuickCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

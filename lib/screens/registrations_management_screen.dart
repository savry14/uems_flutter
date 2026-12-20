import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../providers/registration_provider.dart';
import '../providers/user_provider.dart';
import '../utils/registration_validators.dart';
import '../widgets/branding.dart';

class RegistrationsManagementScreen extends ConsumerStatefulWidget {
  const RegistrationsManagementScreen({super.key});

  @override
  ConsumerState<RegistrationsManagementScreen> createState() =>
      _RegistrationsManagementScreenState();
}

class _RegistrationsManagementScreenState
    extends ConsumerState<RegistrationsManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RegistrationModel> _filter(
    List<RegistrationModel> items,
    Map<int, EventModel> eventById,
  ) {
    final trimmed = _query.trim().toLowerCase();
    return items.where((item) {
      final resolvedEvent = eventById[item.eventId] ?? item.event;
      final effective = item.effectiveStatus(resolvedEvent);
      if (_statusFilter != 'All' &&
          effective != _statusFilter.toLowerCase()) {
        return false;
      }
      if (trimmed.isNotEmpty) {
        final matches = item.fullName.toLowerCase().contains(trimmed) ||
            item.email.toLowerCase().contains(trimmed) ||
            item.phoneNumber.toLowerCase().contains(trimmed) ||
            item.major.toLowerCase().contains(trimmed) ||
            (resolvedEvent?.title.toLowerCase().contains(trimmed) ?? false) ||
            (item.user?.name.toLowerCase().contains(trimmed) ?? false);
        if (!matches) return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> _openForm({RegistrationModel? registration}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _RegistrationFormScreen(registration: registration),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            registration == null
                ? 'Registration created successfully.'
                : 'Registration updated successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmCancel(
    RegistrationModel registration,
    EventModel? event,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel registration?'),
        content: Text(
          'Cancel "${registration.fullName}" for "${event?.title ?? 'Event #${registration.eventId}'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep active'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel registration'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(allRegistrationsProvider.notifier).cancelRegistration(
            registrationId: registration.id,
            userId: registration.userId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Registration cancelled successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _confirmDelete(
    RegistrationModel registration,
    EventModel? event,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete registration?'),
        content: Text(
          'Permanently delete registration #${registration.id} for "${registration.fullName}" (${event?.title ?? 'Event #${registration.eventId}'})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(allRegistrationsProvider.notifier).deleteRegistration(
            registration.id,
            eventId: registration.eventId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Registration deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _openDetails(RegistrationModel registration, EventModel? event) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _RegistrationDetailsSheet(
        registrationId: registration.id,
        initialRegistration: registration,
        fallbackEvent: event,
        onEdit: () {
          Navigator.pop(sheetContext);
          _openForm(registration: registration);
        },
        onCancel: registration.canCancel(event)
            ? () {
                Navigator.pop(sheetContext);
                _confirmCancel(registration, event);
              }
            : null,
        onDelete: () {
          Navigator.pop(sheetContext);
          _confirmDelete(registration, event);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registrationsAsync = ref.watch(allRegistrationsProvider);
    final events = ref.watch(eventProvider).value;
    final eventById = {
      if (events != null)
        for (final e in events) e.id: e,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registration Management'),
        // actions: [
        //   IconButton(
        //     tooltip: 'Add registration',
        //     onPressed: () => _openForm(),
        //     icon: const Icon(Icons.add_circle_outline),
        //   ),
        // ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.royalBlue,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Registration'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search participant, email, phone, or event',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              children: [
                for (final status in const [
                  'All',
                  'Upcoming',
                  'Completed',
                  'Cancelled',
                ]) ...[
                  ChoiceChip(
                    label: Text(status),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: registrationsAsync.when(
              loading: () => const AppLoadingList(count: 4),
              error: (error, _) => RefreshIndicator(
                onRefresh: () =>
                    ref.read(allRegistrationsProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 60),
                    AppEmptyState(
                      title: 'Could not load registrations',
                      message: 'Pull down to try again.\n${error.toString()}',
                      icon: Icons.cloud_off_outlined,
                    ),
                  ],
                ),
              ),
              data: (registrations) {
                final filtered = _filter(registrations, eventById);
                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(allRegistrationsProvider.notifier).refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        AppEmptyState(
                          title: registrations.isEmpty
                              ? 'No registrations yet'
                              : 'No matching registrations',
                          message: registrations.isEmpty
                              ? 'Tap Add Registration to create one.'
                              : 'Try another search or status filter.',
                          icon: Icons.assignment_outlined,
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(allRegistrationsProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final reg = filtered[index];
                      final event = eventById[reg.eventId] ?? reg.event;
                      return _RegistrationCard(
                        registration: reg,
                        event: event,
                        onTap: () => _openDetails(reg, event),
                        onEdit: () => _openForm(registration: reg),
                        onCancel: reg.canCancel(event)
                            ? () => _confirmCancel(reg, event)
                            : null,
                        onDelete: () => _confirmDelete(reg, event),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({
    required this.registration,
    required this.event,
    required this.onTap,
    required this.onEdit,
    required this.onCancel,
    required this.onDelete,
  });

  final RegistrationModel registration;
  final EventModel? event;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = registration.effectiveStatus(event);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentBlue = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;

    final displayName = registration.fullName.isNotEmpty
        ? registration.fullName
        : (registration.user?.name ?? 'User #${registration.userId}');
    final displayEmail = registration.email.isNotEmpty
        ? registration.email
        : (registration.user?.email ?? '');

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event?.title ?? 'Event #${registration.eventId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accentBlue,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _RegistrationStatusPill(status: status),
                ],
              ),
              const SizedBox(height: 8),
              if (displayEmail.isNotEmpty)
                Text(
                  displayEmail,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (registration.phoneNumber.isNotEmpty)
                Text(
                  'Phone: ${registration.phoneNumber}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (registration.major.isNotEmpty)
                Text(
                  'Major: ${registration.major}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              Text(
                'Registered: ${registration.formattedRegistrationDate} · User #${registration.userId}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Details'),
                  ),
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                  if (onCancel != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: isDark
                            ? AppColors.darkWarning
                            : AppColors.warning,
                      ),
                      onPressed: onCancel,
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: const Text('Cancel'),
                    ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegistrationStatusPill extends StatelessWidget {
  const _RegistrationStatusPill({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (label, color) = switch (status) {
      RegistrationStatus.completed => (
        'Completed',
        isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue,
      ),
      RegistrationStatus.cancelled => (
        'Cancelled',
        isDark ? AppColors.darkDanger : AppColors.danger,
      ),
      _ => (
        'Upcoming',
        isDark ? AppColors.darkSuccess : AppColors.success,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _RegistrationDetailsSheet extends ConsumerWidget {
  const _RegistrationDetailsSheet({
    required this.registrationId,
    required this.initialRegistration,
    required this.fallbackEvent,
    required this.onEdit,
    required this.onCancel,
    required this.onDelete,
  });

  final int registrationId;
  final RegistrationModel initialRegistration;
  final EventModel? fallbackEvent;
  final VoidCallback onEdit;
  final VoidCallback? onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(registrationDetailsProvider(registrationId));
    final reg = detailAsync.value ?? initialRegistration;
    final event = reg.event ?? fallbackEvent;
    final status = reg.effectiveStatus(event);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Registration #${reg.id}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                _RegistrationStatusPill(status: status),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('Full Name'),
                    subtitle: Text(
                      reg.fullName.isEmpty ? 'Not provided' : reg.fullName,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('Email Address'),
                    subtitle: Text(
                      reg.email.isEmpty ? 'Not provided' : reg.email,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: const Text('Phone Number'),
                    subtitle: Text(
                      reg.phoneNumber.isEmpty
                          ? 'Not provided'
                          : reg.phoneNumber,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text('Major / Department'),
                    subtitle: Text(
                      reg.major.isEmpty ? 'Not specified' : reg.major,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: const Text('Associated User'),
                    subtitle: Text(
                      reg.user != null
                          ? '${reg.user!.name} (${reg.user!.email}) · #${reg.userId}'
                          : 'User #${reg.userId}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Event'),
                    subtitle: Text(
                      event != null
                          ? '${event.title}\n${event.formattedDate} · ${event.timeRange}'
                          : 'Event #${reg.eventId}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Registration Date'),
                    subtitle: Text(reg.formattedRegistrationDate),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
            if (onCancel != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel registration'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RegistrationFormScreen extends ConsumerStatefulWidget {
  const _RegistrationFormScreen({this.registration});

  final RegistrationModel? registration;

  @override
  ConsumerState<_RegistrationFormScreen> createState() =>
      _RegistrationFormScreenState();
}

class _RegistrationFormScreenState
    extends ConsumerState<_RegistrationFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _majorController;

  int? _selectedUserId;
  int? _selectedEventId;
  String _status = RegistrationStatus.active;
  bool _busy = false;
  bool _didPrefillFromDefaultUser = false;

  bool get _isEditing => widget.registration != null;

  @override
  void initState() {
    super.initState();
    final reg = widget.registration;
    _selectedUserId = reg?.userId ?? ref.read(authProvider).value?.id;
    _selectedEventId = reg?.eventId;
    _status = reg != null && reg.isCancelled
        ? RegistrationStatus.cancelled
        : RegistrationStatus.active;

    _fullNameController = TextEditingController(text: reg?.fullName ?? '');
    _emailController = TextEditingController(text: reg?.email ?? '');
    _phoneController = TextEditingController(text: reg?.phoneNumber ?? '');
    _majorController = TextEditingController(text: reg?.major ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _majorController.dispose();
    super.dispose();
  }

  void _applyUserDefaults(UserModel user, {bool force = false}) {
    if (_isEditing) return;
    if (force || _fullNameController.text.trim().isEmpty) {
      _fullNameController.text = user.name;
    }
    if (force || _emailController.text.trim().isEmpty) {
      _emailController.text = user.email;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUserId == null || _selectedEventId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both a user and an event.')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      if (_isEditing) {
        await ref.read(allRegistrationsProvider.notifier).updateRegistration(
              registrationId: widget.registration!.id,
              userId: _selectedUserId!,
              eventId: _selectedEventId!,
              fullName: _fullNameController.text.trim(),
              email: _emailController.text.trim(),
              phoneNumber: _phoneController.text.trim(),
              major: _majorController.text.trim(),
              status: _status,
            );
      } else {
        await ref.read(allRegistrationsProvider.notifier).createRegistration(
              userId: _selectedUserId!,
              eventId: _selectedEventId!,
              fullName: _fullNameController.text.trim(),
              email: _emailController.text.trim(),
              phoneNumber: _phoneController.text.trim(),
              major: _majorController.text.trim(),
            );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersProvider);
    final eventsAsync = ref.watch(eventProvider);

    final users = usersAsync.value ?? const <UserModel>[];
    final events = eventsAsync.value ?? const <EventModel>[];

    if (!_isEditing && !_didPrefillFromDefaultUser && users.isNotEmpty) {
      _didPrefillFromDefaultUser = true;
      _selectedUserId ??= users.first.id;
      final selectedUser = users.where((u) => u.id == _selectedUserId).firstOrNull;
      if (selectedUser != null) {
        _applyUserDefaults(selectedUser);
      }
    }
    if (_selectedEventId == null && events.isNotEmpty) {
      _selectedEventId = events.firstWhere(
        (e) => !e.isPast && !e.isFull,
        orElse: () => events.first,
      ).id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Registration' : 'Create Registration'),
      ),
      body: SafeArea(
        child: (usersAsync.isLoading || eventsAsync.isLoading) &&
                (users.isEmpty || events.isEmpty)
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              initialValue: users.any((u) => u.id == _selectedUserId)
                                  ? _selectedUserId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'User Account *',
                                prefixIcon: Icon(Icons.account_circle_outlined),
                              ),
                              items: users
                                  .map(
                                    (u) => DropdownMenuItem(
                                      value: u.id,
                                      child: Text(
                                        '${u.name} (${u.email})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _busy
                                  ? null
                                  : (value) {
                                      setState(() => _selectedUserId = value);
                                      final picked = users
                                          .where((u) => u.id == value)
                                          .firstOrNull;
                                      if (picked != null) {
                                        _applyUserDefaults(picked, force: true);
                                      }
                                    },
                              validator: (v) =>
                                  v == null ? 'Select a user' : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              initialValue: events.any((e) => e.id == _selectedEventId)
                                  ? _selectedEventId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Event *',
                                prefixIcon: Icon(Icons.event_outlined),
                              ),
                              items: events
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e.id,
                                      child: Text(
                                        '${e.title} (${e.remainingSpots}/${e.capacity} left)',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _busy
                                  ? null
                                  : (value) =>
                                      setState(() => _selectedEventId = value),
                              validator: (v) =>
                                  v == null ? 'Select an event' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _fullNameController,
                              enabled: !_busy,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Full Name *',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: RegistrationValidators.validateFullName,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              enabled: !_busy,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email Address *',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                              validator: RegistrationValidators.validateEmail,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _phoneController,
                              enabled: !_busy,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number *',
                                hintText: 'e.g. 012 345 678',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator:
                                  RegistrationValidators.validatePhoneNumber,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _majorController,
                              enabled: !_busy,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Major / Department (optional)',
                                hintText: 'e.g. Computer Science',
                                prefixIcon: Icon(Icons.school_outlined),
                              ),
                              validator: RegistrationValidators.validateMajor,
                            ),
                            if (_isEditing) ...[
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _status,
                                decoration: const InputDecoration(
                                  labelText: 'Registration Status',
                                  prefixIcon: Icon(Icons.flag_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: RegistrationStatus.active,
                                    child: Text('Active'),
                                  ),
                                  DropdownMenuItem(
                                    value: RegistrationStatus.cancelled,
                                    child: Text('Cancelled'),
                                  ),
                                ],
                                onChanged: _busy
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          setState(() => _status = value);
                                        }
                                      },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _submit,
                      icon: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Icon(
                              _isEditing
                                  ? Icons.save_outlined
                                  : Icons.how_to_reg_outlined,
                            ),
                      label: Text(
                        _busy
                            ? 'Saving...'
                            : (_isEditing
                                  ? 'Update Registration'
                                  : 'Create Registration'),
                      ),
                    ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

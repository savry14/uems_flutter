import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../apps/app_colors.dart';
import '../models/event_model.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../providers/registration_provider.dart';
import '../services/event_service.dart';
import '../widgets/access_denied_view.dart';
import '../widgets/branding.dart';
import '../widgets/event_artwork.dart';
import 'event_details_screen.dart';
import 'registrations_management_screen.dart';

class EventsManagementScreen extends ConsumerStatefulWidget {
  const EventsManagementScreen({super.key});

  @override
  ConsumerState<EventsManagementScreen> createState() =>
      _EventsManagementScreenState();
}

class _EventsManagementScreenState
    extends ConsumerState<EventsManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = EventCategory.all;
  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EventModel> _filter(List<EventModel> events) {
    final trimmed = _query.trim().toLowerCase();
    return events.where((event) {
      if (_selectedCategory != EventCategory.all &&
          event.category.toLowerCase() != _selectedCategory.toLowerCase()) {
        return false;
      }
      if (_statusFilter == 'Upcoming' && event.isPast) return false;
      if (_statusFilter == 'Completed' && !event.isPast) return false;
      if (trimmed.isNotEmpty) {
        final matches = event.title.toLowerCase().contains(trimmed) ||
            event.location.toLowerCase().contains(trimmed) ||
            event.description.toLowerCase().contains(trimmed) ||
            event.category.toLowerCase().contains(trimmed);
        if (!matches) return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> _openForm({EventModel? event}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EventFormScreen(event: event),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            event == null
                ? 'Event created successfully.'
                : 'Event updated successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDelete(EventModel event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete event?'),
        content: Text(
          'Are you sure you want to delete "${event.title}"? All registrations for this event will also be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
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
      await ref.read(eventProvider.notifier).deleteEvent(event.id);
      ref.invalidate(registrationProvider);
      ref.invalidate(allRegistrationsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Event deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authProvider).value;
    if (currentUser == null || !currentUser.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Management')),
        body: const AccessDeniedView(),
      );
    }

    final eventsAsync = ref.watch(eventProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Management'),
        // actions: [
        //   IconButton(
        //     tooltip: 'Add event',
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
        label: const Text('Add Event'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search events by title or location',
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
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: EventCategory.browseFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = EventCategory.browseFilters[index];
                final isSelected = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  selectedColor: scheme.primaryContainer,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              children: [
                for (final status in const ['All', 'Upcoming', 'Completed']) ...[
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
            child: eventsAsync.when(
              loading: () => const AppLoadingList(count: 4),
              error: (error, _) => RefreshIndicator(
                onRefresh: () => ref.read(eventProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 60),
                    AppEmptyState(
                      title: 'Could not load events',
                      message: 'Pull down to try again.\n${error.toString()}',
                      icon: Icons.cloud_off_outlined,
                    ),
                  ],
                ),
              ),
              data: (events) {
                final filtered = _filter(events);
                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () => ref.read(eventProvider.notifier).refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        AppEmptyState(
                          title: events.isEmpty
                              ? 'No events yet'
                              : 'No matching events',
                          message: events.isEmpty
                              ? 'Tap Add Event to create the first event.'
                              : 'Try another search or filter.',
                          icon: Icons.event_busy_outlined,
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(eventProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final event = filtered[index];
                      return _EventManagementCard(
                        event: event,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EventDetailsScreen(eventId: event.id),
                          ),
                        ),
                        onEdit: () => _openForm(event: event),
                        onDelete: () => _confirmDelete(event),
                        onParticipants: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RegistrationsManagementScreen(
                              initialEventId: event.id,
                            ),
                          ),
                        ),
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

class _EventManagementCard extends StatelessWidget {
  const _EventManagementCard({
    required this.event,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onParticipants,
  });

  final EventModel event;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onParticipants;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentBlue = isDark ? AppColors.darkRoyalBlue : AppColors.royalBlue;
    final occupancy = event.occupancyRatio;
    final fillColor = event.isFull
        ? AppColors.danger
        : (occupancy >= 0.8 ? const Color(0xFFD97706) : accentBlue);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    child: EventArtwork(
                      event: event,
                      height: 96,
                      showOverlays: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                event.category,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              event.isPast ? 'Completed' : 'Upcoming',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: event.isPast
                                    ? scheme.error
                                    : (isDark
                                          ? AppColors.darkSuccess
                                          : AppColors.success),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${event.shortDate} · ${event.timeRange}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${event.location} · ${event.capacityText}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: occupancy,
                            minHeight: 6,
                            backgroundColor: scheme.primaryContainer,
                            color: fillColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                alignment: WrapAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onParticipants,
                    icon: Icon(
                      Icons.groups_outlined,
                      size: 18,
                      color: accentBlue,
                    ),
                    label: Text('${event.registeredCount}'),
                  ),
                  TextButton.icon(
                    onPressed: onTap,
                    icon: Icon(
                      Icons.visibility_outlined,
                      size: 18,
                      color: accentBlue,
                    ),
                    label: const Text('View'),
                  ),
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: accentBlue,
                    ),
                    label: const Text('Edit'),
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

class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({super.key, this.event});

  final EventModel? event;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _seatsController;

  late String _category;
  late DateTime _selectedDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _busy = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _titleController = TextEditingController(text: event?.title ?? '');
    _descriptionController = TextEditingController(
      text: event?.description ?? '',
    );
    _locationController = TextEditingController(text: event?.location ?? '');
    _seatsController = TextEditingController(
      text: event != null ? '${event.capacity}' : '50',
    );
    _category = event != null &&
            EventCategory.homeCategories.contains(event.category)
        ? event.category
        : EventCategory.workshop;
    _selectedDate = event?.date ?? DateTime.now().add(const Duration(days: 7));
    _startTime = _parseTimeOfDay(
      event?.startTime ?? '09:00 AM',
      fallback: const TimeOfDay(hour: 9, minute: 0),
    );
    _endTime = _parseTimeOfDay(
      event?.endTime ?? '11:00 AM',
      fallback: const TimeOfDay(hour: 11, minute: 0),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _seatsController.dispose();
    super.dispose();
  }

  static TimeOfDay _parseTimeOfDay(
    String raw, {
    required TimeOfDay fallback,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;

    final amPmMatch = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (amPmMatch != null) {
      var hour = int.tryParse(amPmMatch.group(1)!) ?? fallback.hour;
      final minute = int.tryParse(amPmMatch.group(2)!) ?? fallback.minute;
      final period = amPmMatch.group(3)!.toUpperCase();
      if (period == 'PM' && hour < 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      return TimeOfDay(hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
    }

    final h24Match = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(
      trimmed,
    );
    if (h24Match != null) {
      final hour = int.tryParse(h24Match.group(1)!) ?? fallback.hour;
      final minute = int.tryParse(h24Match.group(2)!) ?? fallback.minute;
      return TimeOfDay(hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
    }
    return fallback;
  }

  String _formatApiTime(TimeOfDay t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm:00';
  }

  String _formatDisplayTime(TimeOfDay t) {
    final dt = DateTime(2000, 1, 1, t.hour, t.minute);
    return DateFormat('hh:mm a').format(dt);
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  static const Set<String> _supportedImageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

  static String _resolvePosterFileName(XFile file, Uint8List bytes) {
    final rawName = file.name.trim();
    if (rawName.isNotEmpty) {
      final dotIndex = rawName.lastIndexOf('.');
      if (dotIndex > 0 && dotIndex < rawName.length - 1) {
        final ext = rawName.substring(dotIndex).toLowerCase();
        if (_supportedImageExtensions.contains(ext)) {
          return rawName;
        }
      }
    }

    var ext = '.jpg';
    final mime = file.mimeType?.toLowerCase().trim() ?? '';
    if (mime == 'image/png' ||
        (bytes.length >= 4 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47)) {
      ext = '.png';
    } else if (mime == 'image/webp' ||
        (bytes.length >= 12 &&
            bytes[0] == 0x52 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x46 &&
            bytes[8] == 0x57 &&
            bytes[9] == 0x45 &&
            bytes[10] == 0x42 &&
            bytes[11] == 0x50)) {
      ext = '.webp';
    }

    final baseName = rawName.isNotEmpty
        ? rawName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        : 'event_poster';
    return '$baseName$ext';
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) {
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw const EventException(
          'The selected image could not be read. Please choose another image.',
        );
      }
      if (bytes.lengthInBytes > 2 * 1024 * 1024) {
        throw const EventException(
          'Poster image is larger than 2 MB. Please choose a smaller image.',
        );
      }
      if (!mounted) return;
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = _resolvePosterFileName(file, bytes);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick image: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_toMinutes(_endTime) <= _toMinutes(_startTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time.'),
        ),
      );
      return;
    }

    final seats = int.tryParse(_seatsController.text.trim()) ?? 0;
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final startStr = _formatApiTime(_startTime);
    final endStr = _formatApiTime(_endTime);

    setState(() => _busy = true);
    try {
      if (_isEditing) {
        await ref.read(eventProvider.notifier).updateEvent(
              eventId: widget.event!.id,
              title: _titleController.text.trim(),
              category: _category,
              description: _descriptionController.text.trim(),
              date: dateStr,
              startTime: startStr,
              endTime: endStr,
              location: _locationController.text.trim(),
              seats: seats,
              image: _selectedImage,
            );
      } else {
        await ref.read(eventProvider.notifier).createEvent(
              title: _titleController.text.trim(),
              category: _category,
              description: _descriptionController.text.trim(),
              date: dateStr,
              startTime: startStr,
              endTime: endStr,
              location: _locationController.text.trim(),
              seats: seats,
              image: _selectedImage,
            );
      }
      ref.invalidate(registrationProvider);
      ref.invalidate(allRegistrationsProvider);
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

  PickedEventImage? get _selectedImage {
    final bytes = _pickedImageBytes;
    if (bytes == null || bytes.isEmpty) return null;
    return PickedEventImage(
      bytes: bytes,
      fileName: _pickedImageName ?? 'event_image.jpg',
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Event' : 'Create Event'),
      ),
      body: SafeArea(
        child: Form(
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        enabled: !_busy,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Event Title *',
                          prefixIcon: Icon(Icons.title_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length < 3) {
                            return 'Enter an event title (at least 3 characters)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Category *',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: EventCategory.homeCategories
                            .map(
                              (cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat),
                              ),
                            )
                            .toList(),
                        onChanged: _busy
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _category = value);
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _locationController,
                        enabled: !_busy,
                        decoration: const InputDecoration(
                          labelText: 'Location / Venue *',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Location is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _seatsController,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Total Seats *',
                          prefixIcon: Icon(Icons.groups_2_outlined),
                        ),
                        validator: (value) {
                          final seats = int.tryParse(value?.trim() ?? '');
                          if (seats == null || seats < 1 || seats > 100000) {
                            return 'Enter a valid seat count (1 - 100000)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _pickDate,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(
                          'Date: ${DateFormat('EEE, MMM d, yyyy').format(_selectedDate)}',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _pickTime(isStart: true),
                              icon: const Icon(Icons.schedule_outlined),
                              label: Text(
                                'Start: ${_formatDisplayTime(_startTime)}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _pickTime(isStart: false),
                              icon: const Icon(Icons.schedule_outlined),
                              label: Text(
                                'End: ${_formatDisplayTime(_endTime)}',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descriptionController,
                        enabled: !_busy,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Description *',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().length < 5) {
                            return 'Enter an event description';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: scheme.outline),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Event Poster (optional)',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            if (_pickedImageBytes != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  _pickedImageBytes!,
                                  height: 130,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else if (widget.event != null &&
                                widget.event!.image.isNotEmpty)
                              SizedBox(
                                height: 130,
                                child: EventArtwork(
                                  event: widget.event!,
                                  height: 130,
                                  showOverlays: false,
                                ),
                              ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _busy ? null : _pickImage,
                                    icon: const Icon(Icons.photo_library_outlined),
                                    label: Text(
                                      _pickedImageBytes != null
                                          ? 'Change Poster'
                                          : 'Choose Poster',
                                    ),
                                  ),
                                ),
                                if (_pickedImageBytes != null) ...[
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: 'Clear selected image',
                                    onPressed: _busy
                                        ? null
                                        : () => setState(
                                            () {
                                              _pickedImageBytes = null;
                                              _pickedImageName = null;
                                            },
                                          ),
                                    icon: const Icon(Icons.close),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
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
                    : Icon(_isEditing ? Icons.save_outlined : Icons.add_task),
                label: Text(
                  _busy
                      ? 'Saving...'
                      : (_isEditing ? 'Update Event' : 'Create Event'),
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

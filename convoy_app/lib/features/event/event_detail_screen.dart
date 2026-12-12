import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/live_refresh.dart';
import 'package:convoy_app/core/widgets/map.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/local_photo.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/features/event/event_card.dart';
import 'package:convoy_app/features/event/event_data.dart';
import 'package:convoy_app/features/profile/garage.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> with LiveRefresh {
  @override
  void initState() {
    super.initState();
    watchServer(reloadEvents);
  }

  Future<void> _join(AppEvent event) async {
    if (dataCars.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a car in your profile first.')),
      );
      return;
    }
    final car = await showModalBottomSheet<UserCar>(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Which car are you taking?',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                for (final car in dataCars)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _JoinCarRow(
                      car: car,
                      onTap: () => Navigator.pop(sheetContext, car),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || car == null) {
      return;
    }
    final message = await joinEvent(event, carId: car.id);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('You joined the event')));
  }

  Future<void> _start(AppEvent event) async {
    final message = await startEvent(event);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _leave(AppEvent event) async {
    final message = await leaveEvent(event);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _stop(AppEvent event) async {
    final shouldStop = await showConfirmDialog(
      context: context,
      title: 'Stop this event?',
      message: 'Navigation ends for everyone until you start it again.',
      confirmLabel: 'Stop',
      isDestructive: true,
    );
    if (!shouldStop || !mounted) {
      return;
    }
    final message = await stopEvent(event);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _removeJoiner(AppEvent event, EventJoiner joiner) async {
    final shouldRemove = await showConfirmDialog(
      context: context,
      title: 'Remove ${joiner.name}?',
      message: 'They leave this event.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!shouldRemove || !mounted) {
      return;
    }
    final message = await removeJoiner(event, joiner);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _delete(AppEvent event) async {
    final shouldDelete = await showConfirmDialog(
      context: context,
      title: 'Delete this event?',
      message: 'It leaves your map and Browse.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!shouldDelete || !mounted) {
      return;
    }
    final message = await deleteEvent(event.id);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final event = findEventById(widget.eventId);
    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: CupertinoIcons.map,
          title: 'Event not found',
          message: 'This event is not in the sample list.',
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final route = event.places.map((place) => place.point).toList();
    final pins = <MapPin>[];
    for (var i = 0; i < event.places.length; i++) {
      pins.add(
        MapPin(
          point: event.places[i].point,
          label: event.places[i].name,
          child: _IndexPin(number: '${i + 1}'),
        ),
      );
    }

    final when = event.kind == EventKind.carMeet && event.ends != null
        ? '${formatDateTime(event.starts)} – ${formatTime(event.ends!)}'
        : formatDateTime(event.starts);

    return Scaffold(
      appBar: AppBar(title: Text(event.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          8,
          AppSpacing.page,
          24,
        ),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 180,
              child: DemoMap(route: route, pins: pins),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              KindChip(label: event.kindLabel),
              const SizedBox(width: 8),
              Text(
                event.isPublic ? 'Public' : 'Private',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(event.name, style: textTheme.headlineMedium),
          if (event.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(event.description, style: textTheme.bodyLarge),
          ],
          const SizedBox(height: 14),
          Text(when, style: textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(
            '${event.going} going  ·  ${event.capacity == null ? 'No limit' : '${event.capacity} cars'}',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text('Host ${event.hostName}', style: textTheme.bodyMedium),
          if (event.myCarLabel != null) ...[
            const SizedBox(height: 4),
            Text('Your car  ${event.myCarLabel}', style: textTheme.bodyMedium),
          ] else if (event.carLabel != null) ...[
            const SizedBox(height: 4),
            Text('Car ${event.carLabel}', style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 18),
          SectionHeader(
            title: event.kind == EventKind.drive ? 'Stops' : 'Location',
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < event.places.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _IndexPin(number: '${i + 1}'),
              title: Text(event.places[i].name),
              subtitle: Text(event.places[i].address),
            ),
          const SizedBox(height: 8),
          if (event.hostedByMe) ...[
            const SectionHeader(title: 'Going'),
            const SizedBox(height: 8),
            if (event.joiners.isEmpty)
              Text('No one else has joined yet.', style: textTheme.bodyMedium)
            else
              for (final joiner in event.joiners) ...[
                _JoinerRow(
                  joiner: joiner,
                  onRemove: () => _removeJoiner(event, joiner),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 8),
          ],
          if (!event.inMyList && event.isPublic)
            PrimaryButton(label: 'Join event', onPressed: () => _join(event)),
          if (event.hostedByMe && !event.started) ...[
            PrimaryButton(
              label: 'Start event',
              onPressed: () => _start(event),
            ),
            const SizedBox(height: 10),
          ],
          if (event.inMyList && event.started) ...[
            PrimaryButton(
              label: 'Open navigation',
              onPressed: () async {
                await context.push('/event/${event.id}/navigate');
                if (mounted) {
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 10),
          ],
          if (event.inMyList && !event.hostedByMe && !event.started) ...[
            Text(
              'Waiting for the host to start this event.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
          ],
          if (event.inMyList && !event.hostedByMe)
            SecondaryButton(
              label: 'Leave event',
              onPressed: () => _leave(event),
            ),
          if (event.hostedByMe && event.started) ...[
            SecondaryButton(label: 'Stop event', onPressed: () => _stop(event)),
            const SizedBox(height: 10),
          ],
          if (event.hostedByMe)
            SecondaryButton(
              label: 'Delete event',
              onPressed: () => _delete(event),
            ),
        ],
      ),
    );
  }
}

class _JoinerRow extends StatelessWidget {
  const _JoinerRow({required this.joiner, required this.onRemove});

  final EventJoiner joiner;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          MemberAvatar(name: joiner.name, radius: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  joiner.name,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  joiner.carLabel,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            visualDensity: VisualDensity.compact,
            icon: const Icon(CupertinoIcons.minus_circle, size: 20),
          ),
        ],
      ),
    );
  }
}

class _JoinCarRow extends StatelessWidget {
  const _JoinCarRow({required this.car, required this.onTap});

  final UserCar car;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: LocalPhoto(
                  path: car.photoPath,
                  fallback: const Icon(CupertinoIcons.car_detailed, size: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      car.variant,
                      style: Theme.of(context).textTheme.bodyMedium,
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

class _IndexPin extends StatelessWidget {
  const _IndexPin({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white),
      ),
      child: Text(
        number,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

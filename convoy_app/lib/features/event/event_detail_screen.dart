import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/demo_map.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/features/event/event_card.dart';
import 'package:convoy_app/features/event/event_data.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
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
    deleteEvent(event.id);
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
          if (event.carLabel != null) ...[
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
          if (!event.inMyList && event.isPublic)
            PrimaryButton(
              label: 'Join event',
              onPressed: () {
                joinEvent(event);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('You joined the event')),
                );
              },
            ),
          if (event.hostedByMe && !event.started) ...[
            PrimaryButton(
              label: 'Start event',
              onPressed: () {
                startEvent(event);
                setState(() {});
              },
            ),
            const SizedBox(height: 10),
          ],
          if (event.inMyList && event.started) ...[
            PrimaryButton(
              label: isNavigating(event.id, 'You')
                  ? 'Open navigation'
                  : 'Start navigation',
              onPressed: () async {
                startNavigation(event, 'You');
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
              onPressed: () {
                leaveEvent(event);
                setState(() {});
              },
            ),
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

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/demo_map.dart';
import 'package:convoy_app/core/widgets/mode_switch.dart';
import 'package:convoy_app/core/widgets/walkie_button.dart';
import 'package:convoy_app/features/event/event_card.dart';
import 'package:convoy_app/features/event/event_data.dart';

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  final _search = TextEditingController();
  String _mode = 'Mine';
  String _kind = 'All';
  String _query = '';
  double _extent = 0.30;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AppEvent> get _visible {
    final events = <AppEvent>[];
    final text = _query.trim().toLowerCase();
    for (final event in mockEvents) {
      final mine = _mode == 'Mine';
      if (mine && !event.inMyList) {
        continue;
      }
      if (!mine && (event.inMyList || !event.isPublic)) {
        continue;
      }
      if (_kind == 'Car Meet' && event.kind != EventKind.carMeet) {
        continue;
      }
      if (_kind == 'Drive' && event.kind != EventKind.drive) {
        continue;
      }
      if (text.isNotEmpty) {
        final place = event.places
            .map((item) => '${item.name} ${item.address}')
            .join(' ')
            .toLowerCase();
        if (!event.name.toLowerCase().contains(text) && !place.contains(text)) {
          continue;
        }
      }
      events.add(event);
    }
    events.sort((a, b) => a.starts.compareTo(b.starts));
    return events;
  }

  Future<void> _open(AppEvent event) {
    return pushAndRefresh(
      context: context,
      route: '/event/${event.id}',
      onReturn: () => setState(() {}),
    );
  }

  Future<void> _create() {
    return pushAndRefresh(
      context: context,
      route: '/maps/create',
      onReturn: () => setState(() => _mode = 'Mine'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = _visible;
    final height = MediaQuery.sizeOf(context).height;
    final aboveNav = MediaQuery.paddingOf(context).bottom + 20;
    final aboveSheet = height * _extent + 12;
    final drag = ((_extent - 0.30) / 0.24).clamp(0.0, 1.0);
    final eased = drag * drag * (3 - 2 * drag);
    final tracked = aboveSheet + (aboveNav - aboveSheet) * eased;
    final buttonBottom = tracked < aboveNav ? aboveNav : tracked;
    final pins = <MapPin>[];
    for (final event in events) {
      final place = event.pinPlace;
      if (place == null) {
        continue;
      }
      pins.add(
        MapPin(
          point: place.point,
          child: _EventPin(
            label: event.name,
            kind: event.kind,
            onTap: () => _open(event),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      body: Stack(
        children: [
          Positioned.fill(child: DemoMap(pins: pins)),
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top + 8,
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search events or areas...',
                    prefixIcon: const Icon(CupertinoIcons.search),
                    filled: true,
                    fillColor: const Color(0xF01C1C1E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ChipTheme(
                    data: Theme.of(context).chipTheme.copyWith(
                      backgroundColor: const Color(0xFF1C1C1E),
                      side: const BorderSide(color: Color(0xFF3A3A3C)),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final option in const [
                            'All',
                            'Car Meet',
                            'Drive',
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(option),
                                selected: option == _kind,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _kind = option),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          NotificationListener<DraggableScrollableNotification>(
            onNotification: (notification) {
              if ((notification.extent - _extent).abs() > 0.002) {
                setState(() => _extent = notification.extent);
              }
              return false;
            },
            child: DraggableScrollableSheet(
              initialChildSize: 0.30,
              minChildSize: 0.18,
              maxChildSize: 0.92,
              snap: true,
              snapSizes: const [0.18, 0.30, 0.92],
              builder: (context, scrollController) {
                return DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Color(0xFF000000),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      aboveNav + 140,
                    ),
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3A3A3C),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      ModeSwitch(
                        options: const ['Mine', 'Browse'],
                        selected: _mode,
                        onSelected: (value) => setState(() => _mode = value),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        events.length == 1
                            ? '1 event'
                            : '${events.length} events',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      if (events.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            _mode == 'Mine'
                                ? 'No events of yours yet. Create one from the button.'
                                : 'No public events match.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      else
                        for (final event in events)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _EventTile(
                              event: event,
                              onTap: () => _open(event),
                            ),
                          ),
                    ],
                  ),
                );
              },
            ),
          ),
          Positioned(
            right: 16,
            bottom: buttonBottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const WalkieButton(),
                const SizedBox(height: 10),
                _CreateButton(onPressed: _create),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(28),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.plus, color: Colors.black, size: 18),
              SizedBox(width: 6),
              Text(
                'Create',
                style: TextStyle(
                  fontFamily: appFont,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventPin extends StatelessWidget {
  const _EventPin({
    required this.label,
    required this.kind,
    required this.onTap,
  });

  final String label;
  final EventKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 88,
        child: Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white),
              ),
              child: Icon(
                kind == EventKind.carMeet
                    ? CupertinoIcons.car_detailed
                    : CupertinoIcons.location_solid,
                size: 14,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: appFont,
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event, required this.onTap});

  final AppEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final when =
        '${formatWeekdayDate(event.starts)}  ·  ${formatTime(event.starts)}';

    return Material(
      color: const Color(0xFF141414),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      event.name,
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  KindChip(label: event.kindLabel),
                ],
              ),
              const SizedBox(height: 6),
              Text(when, style: textTheme.bodyMedium),
              const SizedBox(height: 2),
              Text(
                '${event.whereLabel}  ·  ${formatKm(event.distanceKm)}  ·  ${event.going} going',
                style: textTheme.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

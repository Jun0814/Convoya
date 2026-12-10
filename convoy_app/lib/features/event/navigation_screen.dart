import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/demo_map.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/walkie_button.dart';
import 'package:convoy_app/features/event/event_data.dart';
import 'package:convoy_app/features/event/live_location.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, required this.eventId});

  final String eventId;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final _live = LiveLocation();
  List<LiveDriver> _drivers = [];

  @override
  void initState() {
    super.initState();
    _live.watch(
      eventId: widget.eventId,
      onUpdate: (drivers) {
        if (mounted) {
          setState(() => _drivers = drivers);
        }
      },
    );
  }

  @override
  void dispose() {
    _live.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = findEventById(widget.eventId);
    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.route_outlined,
          title: 'Event not found',
          message: 'This drive is not in the sample list.',
        ),
      );
    }

    final drivers = _drivers;
    final pins = [
      for (final driver in drivers)
        MapPin(
          point: Offset(driver.mapX, driver.mapY),
          child: _DriverPin(driver: driver),
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(title: Text(event.name)),
      body: Stack(
        children: [
          Positioned.fill(child: DemoMap(pins: pins)),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: WalkieButton(),
                ),
                const SizedBox(height: 10),
                _DriverList(drivers: drivers),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverPin extends StatelessWidget {
  const _DriverPin({required this.driver});

  final LiveDriver driver;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MemberAvatar(name: driver.name, radius: 16),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xE6000000),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            '${driver.speedKmh} km/h',
            style: const TextStyle(
              fontFamily: appFont,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DriverList extends StatelessWidget {
  const _DriverList({required this.drivers});

  final List<LiveDriver> drivers;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF0000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              drivers.length == 1
                  ? '1 person navigating'
                  : '${drivers.length} people navigating',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            if (drivers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No one has started navigation yet.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            else
              for (final driver in drivers)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      MemberAvatar(name: driver.name, radius: 16),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          driver.name == 'You' ? 'You' : driver.name,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        '${driver.speedKmh} km/h',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

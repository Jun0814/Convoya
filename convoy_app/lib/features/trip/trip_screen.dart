import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/choice_chips.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/trip_card.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';
import 'package:convoy_app/features/notification/notification_screen.dart';

// A planned drive. stops are optional places on the way.
class Trip {
  const Trip({
    required this.id,
    required this.name,
    required this.destination,
    required this.date,
    required this.status,
    required this.stops,
    required this.convoyId,
  });

  final String id;
  final String name;
  final String destination;
  final String date;
  final String status;
  final List<String> stops;
  final String convoyId;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<Trip> mockTrips = [
  const Trip(
    id: 't1',
    name: 'Melaka Heritage Drive',
    destination: 'Melaka',
    date: '10 Nov 2026',
    status: 'Active',
    stops: ['Ayer Keroh R&R', 'Jonker Street'],
    convoyId: 'c1',
  ),
  const Trip(
    id: 't2',
    name: 'Penang Food Trail',
    destination: 'Penang',
    date: '22 Nov 2026',
    status: 'Upcoming',
    stops: ['Ipoh lunch'],
    convoyId: 'c2',
  ),
  const Trip(
    id: 't3',
    name: 'Genting Day Drive',
    destination: 'Genting Highlands',
    date: '5 Dec 2026',
    status: 'Upcoming',
    stops: ['Bentong break'],
    convoyId: 'c2',
  ),
];

Trip? findTripById(String id) {
  for (final trip in mockTrips) {
    if (trip.id == id) {
      return trip;
    }
  }
  return null;
}

class TripScreen extends StatefulWidget {
  const TripScreen({super.key});

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  static const List<String> _filters = [
    'All',
    'Active',
    'Upcoming',
    'Completed',
  ];

  String _selected = 'All';

  Future<void> _push(String route) {
    return pushAndRefresh(
      context: context,
      route: route,
      onReturn: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Trip> visible = [];
    for (final trip in mockTrips) {
      if (_selected == 'All' || trip.status == _selected) {
        visible.add(trip);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trips'),
        actions: [
          NotificationButton(onPressed: () => _push('/notifications')),
          IconButton(
            onPressed: () => _push('/trips/plan'),
            icon: const Icon(CupertinoIcons.plus),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              4,
              AppSpacing.page,
              12,
            ),
            child: ChoiceChips(
              options: _filters,
              selected: _selected,
              onSelected: (value) => setState(() => _selected = value),
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom,
                    ),
                    child: EmptyState(
                      icon: CupertinoIcons.map,
                      title: 'No trips here',
                      message: 'Plan a trip and it will show up in this list.',
                      buttonLabel: 'Plan a trip',
                      onButtonPressed: () => _push('/trips/plan'),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      MediaQuery.paddingOf(context).bottom + 12,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final trip = visible[index];
                      final convoy = findConvoyById(trip.convoyId);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TripCard(
                          name: trip.name,
                          destination: trip.destination,
                          date: trip.date,
                          status: trip.status,
                          stopCount: trip.stops.length,
                          convoyName: convoy?.name,
                          onTap: () => context.push('/trip/${trip.id}'),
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

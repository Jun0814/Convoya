import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/choice_chips.dart';
import 'package:convoy_app/core/widgets/convoy_card.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/features/notification/notification_screen.dart';

class Convoy {
  const Convoy({
    required this.id,
    required this.name,
    required this.destination,
    required this.memberCount,
    required this.leader,
    required this.status,
    required this.tripDate,
  });

  final String id;
  final String name;
  final String destination;
  final int memberCount;
  final String leader;
  final String status;
  final String tripDate;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<Convoy> mockConvoys = [
  const Convoy(
    id: 'c1',
    name: 'Weekend Drive',
    destination: 'Melaka',
    memberCount: 5,
    leader: 'Aina Rahman',
    status: 'Active',
    tripDate: '10 Nov 2026',
  ),
  const Convoy(
    id: 'c2',
    name: 'Northern Road Trip',
    destination: 'Penang',
    memberCount: 8,
    leader: 'Daniel Tan',
    status: 'Upcoming',
    tripDate: '22 Nov 2026',
  ),
  const Convoy(
    id: 'c3',
    name: 'East Coast Weekend',
    destination: 'Kuantan',
    memberCount: 4,
    leader: 'Mei Ling',
    status: 'Completed',
    tripDate: '2 Nov 2026',
  ),
];

Convoy? findConvoyById(String id) {
  for (final convoy in mockConvoys) {
    if (convoy.id == id) {
      return convoy;
    }
  }
  return null;
}

// List of the user's convoys. Tap a card to open the detail screen.
class ConvoyScreen extends StatefulWidget {
  const ConvoyScreen({super.key});

  @override
  State<ConvoyScreen> createState() => _ConvoyScreenState();
}

class _ConvoyScreenState extends State<ConvoyScreen> {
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

  void _showAddMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(CupertinoIcons.plus_circle),
                title: const Text('Create a convoy'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _push('/convoys/create');
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.person_add),
                title: const Text('Join with a code'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _push('/convoys/join');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Convoy> visible = [];
    for (final convoy in mockConvoys) {
      if (_selected == 'All' || convoy.status == _selected) {
        visible.add(convoy);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Convoys'),
        actions: [
          NotificationButton(onPressed: () => _push('/notifications')),
          IconButton(
            onPressed: _showAddMenu,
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
                    child: const EmptyState(
                      icon: CupertinoIcons.car_detailed,
                      title: 'No convoys here',
                      message: 'Try another filter, or create a new convoy.',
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
                      final convoy = visible[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ConvoyCard(
                          name: convoy.name,
                          destination: convoy.destination,
                          memberCount: convoy.memberCount,
                          leader: convoy.leader,
                          status: convoy.status,
                          tripDate: convoy.tripDate,
                          onTap: () => context.push('/convoy/${convoy.id}'),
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

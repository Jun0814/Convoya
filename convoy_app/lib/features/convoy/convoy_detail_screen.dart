import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/core/widgets/status_indicator.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';

// A person in a convoy.
// mapX and mapY are positions on the demo map, from 0 to 1.
// They are sample positions, not GPS.
class ConvoyMember {
  const ConvoyMember({
    required this.convoyId,
    required this.name,
    required this.role,
    required this.speedKmh,
    required this.isOnline,
    required this.mapX,
    required this.mapY,
  });

  final String convoyId;
  final String name;
  final String role;
  final int speedKmh;
  final bool isOnline;
  final double mapX;
  final double mapY;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
const List<ConvoyMember> mockMembers = [
  ConvoyMember(
    convoyId: 'c1',
    name: 'Aina Rahman',
    role: 'Leader',
    speedKmh: 82,
    isOnline: true,
    mapX: 0.72,
    mapY: 0.18,
  ),
  ConvoyMember(
    convoyId: 'c1',
    name: 'Jun Wei',
    role: 'Member',
    speedKmh: 78,
    isOnline: true,
    mapX: 0.50,
    mapY: 0.36,
  ),
  ConvoyMember(
    convoyId: 'c1',
    name: 'Sarah Ong',
    role: 'Member',
    speedKmh: 80,
    isOnline: true,
    mapX: 0.30,
    mapY: 0.52,
  ),
  ConvoyMember(
    convoyId: 'c1',
    name: 'Hafiz',
    role: 'Member',
    speedKmh: 75,
    isOnline: true,
    mapX: 0.18,
    mapY: 0.70,
  ),
  ConvoyMember(
    convoyId: 'c1',
    name: 'Priya Nair',
    role: 'Member',
    speedKmh: 79,
    isOnline: true,
    mapX: 0.62,
    mapY: 0.62,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Daniel Tan',
    role: 'Leader',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.15,
    mapY: 0.20,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Mei Ling',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.35,
    mapY: 0.18,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Adam Lee',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.55,
    mapY: 0.32,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Farah',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.75,
    mapY: 0.24,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Jason',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.20,
    mapY: 0.50,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Nurul',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.42,
    mapY: 0.58,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Wei Xin',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.64,
    mapY: 0.66,
  ),
  ConvoyMember(
    convoyId: 'c2',
    name: 'Kavita',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.82,
    mapY: 0.74,
  ),
  ConvoyMember(
    convoyId: 'c3',
    name: 'Mei Ling',
    role: 'Leader',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.30,
    mapY: 0.30,
  ),
  ConvoyMember(
    convoyId: 'c3',
    name: 'Adam Lee',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.55,
    mapY: 0.40,
  ),
  ConvoyMember(
    convoyId: 'c3',
    name: 'Farah',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.40,
    mapY: 0.62,
  ),
  ConvoyMember(
    convoyId: 'c3',
    name: 'Jason',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.70,
    mapY: 0.68,
  ),
  ConvoyMember(
    convoyId: 'c-cameron',
    name: 'Hafiz',
    role: 'Leader',
    speedKmh: 0,
    isOnline: true,
    mapX: 0.40,
    mapY: 0.30,
  ),
  ConvoyMember(
    convoyId: 'c-cameron',
    name: 'Nurul',
    role: 'Member',
    speedKmh: 0,
    isOnline: true,
    mapX: 0.62,
    mapY: 0.48,
  ),
  ConvoyMember(
    convoyId: 'c-cameron',
    name: 'Ben',
    role: 'Member',
    speedKmh: 0,
    isOnline: false,
    mapX: 0.28,
    mapY: 0.66,
  ),
];

List<ConvoyMember> membersForConvoy(String convoyId) {
  final List<ConvoyMember> members = [];
  for (final member in mockMembers) {
    if (member.convoyId == convoyId) {
      members.add(member);
    }
  }

  // A convoy created in the app has no sample members yet.
  // Show the leader so the screen is not empty.
  if (members.isEmpty) {
    final convoy = findConvoyById(convoyId);
    if (convoy != null) {
      members.add(
        ConvoyMember(
          convoyId: convoyId,
          name: convoy.leader,
          role: 'Leader',
          speedKmh: 0,
          isOnline: true,
          mapX: 0.45,
          mapY: 0.45,
        ),
      );
    }
  }
  return members;
}

class ConvoyDetailScreen extends StatelessWidget {
  const ConvoyDetailScreen({super.key, required this.convoyId});

  final String convoyId;

  @override
  Widget build(BuildContext context) {
    final convoy = findConvoyById(convoyId);
    if (convoy == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: CupertinoIcons.search,
          title: 'Convoy not found',
          message: 'This convoy is not in the sample list.',
        ),
      );
    }

    final members = membersForConvoy(convoy.id);

    return Scaffold(
      appBar: AppBar(title: Text(convoy.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          8,
          AppSpacing.page,
          24,
        ),
        children: [
          _Summary(convoy: convoy),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Open live map',
            onPressed: () => context.push('/map/${convoy.id}'),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Walkie-talkie',
            onPressed: () => context.push('/walkie/${convoy.id}'),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Recommendations',
            onPressed: () => context.push('/recommendations/${convoy.id}'),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: 'Members'),
          const SizedBox(height: 8),
          if (members.isEmpty)
            const Text('No sample members for this convoy yet.')
          else
            for (final member in members) ...[
              _MemberTile(member: member),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.convoy});

  final Convoy convoy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(convoy.destination, style: textTheme.titleLarge),
              ),
              StatusIndicator(status: convoy.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${convoy.tripDate}  ·  ${convoy.memberCount} members',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text('Leader ${convoy.leader}', style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});

  final ConvoyMember member;

  @override
  Widget build(BuildContext context) {
    final String detail;
    if (!member.isOnline) {
      detail = 'Offline';
    } else if (member.speedKmh == 0) {
      detail = 'Online · stopped';
    } else {
      detail = 'Online · ${member.speedKmh} km/h';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          MemberAvatar(name: member.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name, style: Theme.of(context).textTheme.titleSmall),
                Text(detail, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          Text(member.role, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

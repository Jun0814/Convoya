import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/greeting.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/core/widgets/status_indicator.dart';
import 'package:convoy_app/core/widgets/trip_card.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';
import 'package:convoy_app/features/notification/notification_screen.dart';
import 'package:convoy_app/features/trip/trip_screen.dart';

class Activity {
  const Activity({
    required this.title,
    required this.timeAgo,
    required this.icon,
  });

  final String title;
  final String timeAgo;
  final IconData icon;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
const List<Activity> mockActivities = [
  Activity(
    title: 'Aina shared a stop: Jonker Street',
    timeAgo: '20 min ago',
    icon: CupertinoIcons.location,
  ),
  Activity(
    title: 'Daniel joined Northern Road Trip',
    timeAgo: '2 hours ago',
    icon: CupertinoIcons.person_add,
  ),
  Activity(
    title: 'Weekend Drive is on the way to Melaka',
    timeAgo: 'Today',
    icon: CupertinoIcons.car_detailed,
  ),
];

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Future<void> _push(String route) {
    return pushAndRefresh(
      context: context,
      route: route,
      onReturn: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider);
    final name = user?.name ?? 'Driver';

    Convoy? activeConvoy;
    for (final convoy in mockConvoys) {
      if (convoy.status == 'Active') {
        activeConvoy = convoy;
        break;
      }
    }

    final List<Trip> upcoming = [];
    for (final trip in mockTrips) {
      if (trip.status == 'Upcoming') {
        upcoming.add(trip);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          NotificationButton(onPressed: () => _push('/notifications')),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          4,
          AppSpacing.page,
          MediaQuery.paddingOf(context).bottom + 12,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greetingFor(DateTime.now()),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      name,
                      style: Theme.of(context).textTheme.headlineMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => context.go('/profile'),
                customBorder: const CircleBorder(),
                child: MemberAvatar(name: name, radius: 26),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (activeConvoy == null)
            AppCard(
              onTap: () => _push('/convoys/create'),
              child: const Text('No active convoy. Tap here to create one.'),
            )
          else
            _ActiveBanner(convoy: activeConvoy),
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Upcoming trips',
            actionLabel: 'See all',
            onAction: () => context.go('/trips'),
          ),
          const SizedBox(height: 8),
          if (upcoming.isEmpty)
            Text(
              'No upcoming trips yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            SizedBox(
              height: 168,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: upcoming.length,
                itemBuilder: (context, index) {
                  final trip = upcoming[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == upcoming.length - 1 ? 0 : 12,
                    ),
                    child: SizedBox(
                      width: 250,
                      child: TripCard(
                        name: trip.name,
                        destination: trip.destination,
                        date: trip.date,
                        status: trip.status,
                        stopCount: trip.stops.length,
                        onTap: () => context.push('/trip/${trip.id}'),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Quick actions'),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _QuickAction(
                icon: CupertinoIcons.plus_circle,
                label: 'Create convoy',
                onTap: () => _push('/convoys/create'),
              ),
              _QuickAction(
                icon: CupertinoIcons.person_add,
                label: 'Join convoy',
                onTap: () => _push('/convoys/join'),
              ),
              _QuickAction(
                icon: CupertinoIcons.map,
                label: 'Plan a trip',
                onTap: () => _push('/trips/plan'),
              ),
              _QuickAction(
                icon: CupertinoIcons.car_detailed,
                label: 'View convoys',
                onTap: () => context.go('/convoys'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Recent activity'),
          const SizedBox(height: 8),
          for (final activity in mockActivities) ...[
            _ActivityTile(activity: activity),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ActiveBanner extends StatelessWidget {
  const _ActiveBanner({required this.convoy});

  final Convoy convoy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => context.push('/convoy/${convoy.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Active convoy'.toUpperCase(), style: textTheme.labelSmall),
                  const Spacer(),
                  StatusIndicator(status: convoy.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(convoy.name, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${convoy.destination}  ·  ${convoy.memberCount} members',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, color: AppColors.textPrimary, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall,
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(activity.icon, color: AppColors.textPrimary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(activity.title, style: Theme.of(context).textTheme.titleSmall),
              Text(activity.timeAgo, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

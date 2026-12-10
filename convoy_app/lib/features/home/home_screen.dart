import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/api/session_data.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/utils/greeting.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/event/event_card.dart';
import 'package:convoy_app/features/event/event_data.dart';
import 'package:convoy_app/features/notification/notification_data.dart';
import 'package:convoy_app/features/notification/notification_screen.dart';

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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      await loadSession();
    } on ApiException {
      // The lists stay empty and the home screen still opens.
    }
    if (mounted) {
      setState(() {});
    }
  }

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
    final mine = myEvents();
    final next = mine.isEmpty ? null : mine.first;
    final later = mine.length <= 1 ? <AppEvent>[] : mine.sublist(1);
    final clubs = memberClubs();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [NotificationButton(onPressed: () => _push('/notifications'))],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          4,
          AppSpacing.page,
          MediaQuery.paddingOf(context).bottom + 96,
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
                child: MemberAvatar(
                  name: name,
                  radius: 26,
                  imagePath: user?.photoPath,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (next == null)
            AppCard(
              onTap: () => _push('/maps/create'),
              child: const Text(
                'No events yet. Tap here to plan a meet or a drive.',
              ),
            )
          else
            _NextEvent(event: next),
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Your clubs',
            actionLabel: 'See all',
            onAction: () => context.go('/clubs'),
          ),
          const SizedBox(height: 8),
          if (clubs.isEmpty)
            Text(
              'You have not joined a club yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (final club in clubs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  onTap: () => context.push('/club/${club.id}'),
                  child: Text(club.name),
                ),
              ),
          if (later.isNotEmpty) ...[
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Also coming up',
              actionLabel: 'Map',
              onAction: () => context.go('/maps'),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: later.length,
                itemBuilder: (context, index) {
                  final event = later[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == later.length - 1 ? 0 : 12,
                    ),
                    child: SizedBox(
                      width: 250,
                      child: EventCard(
                        event: event,
                        onTap: () => context.push('/event/${event.id}'),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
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
                label: 'Create a club',
                onTap: () => _push('/clubs/create'),
              ),
              _QuickAction(
                icon: CupertinoIcons.person_3,
                label: 'Browse clubs',
                onTap: () => context.go('/clubs?tab=browse'),
              ),
              _QuickAction(
                icon: CupertinoIcons.map,
                label: 'Create event',
                onTap: () => _push('/maps/create'),
              ),
              _QuickAction(
                icon: CupertinoIcons.person_2,
                label: 'Friends',
                onTap: () => _push('/friends'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'Recent activity'),
          const SizedBox(height: 8),
          if (mockNotifications.isEmpty)
            Text('No activity yet.', style: Theme.of(context).textTheme.bodyMedium)
          else
            for (final note in mockNotifications.take(3)) ...[
              _ActivityTile(
                activity: Activity(
                  title: note.title,
                  timeAgo: note.timeAgo,
                  icon: CupertinoIcons.bell,
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _NextEvent extends StatelessWidget {
  const _NextEvent({required this.event});

  final AppEvent event;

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
        onTap: () => context.push('/event/${event.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Next event'.toUpperCase(), style: textTheme.labelSmall),
              const SizedBox(height: 8),
              Text(event.name, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${event.kindLabel}  ·  ${formatDateTime(event.starts)}',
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
              Text(
                activity.title,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                activity.timeAgo,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

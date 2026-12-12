import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/widgets/live_refresh.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/notification/notification_data.dart';
import 'package:convoy_app/features/profile/people.dart';

// Bell icon. Shows how many notifications are still unread.
class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final unread = unreadNotificationCount();
    return IconButton(
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(CupertinoIcons.bell),
      ),
    );
  }
}

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen>
    with LiveRefresh {
  @override
  void initState() {
    super.initState();
    watchServer(_refresh);
  }

  Future<void> _refresh() async {
    await reloadNotes();
    await reloadClubs();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _markAllRead() async {
    for (final item in dataNotifications) {
      if (!item.isRead) {
        await Api.post('/api/notifications/${item.id}/read');
      }
    }
    await reloadNotes();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _answer(AppNotification item, {required bool accept}) async {
    String? message;
    if (item.friendRequestId != null) {
      try {
        await Api.post(
          '/api/friends/${item.friendRequestId}/${accept ? 'accept' : 'decline'}',
        );
        if (accept) {
          await reloadFriends();
        }
        item.friendStatus = accept ? 'accepted' : 'declined';
        message = null;
      } on ApiException catch (error) {
        message = error.message;
      }
    } else {
      final name = ref.read(authSessionProvider)?.name ?? 'You';
      message = accept
          ? await acceptClubInvite(item.inviteId!, name)
          : await declineClubInvite(item.inviteId!);
    }
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    await Api.post('/api/notifications/${item.id}/read');
    await reloadNotes();
    if (mounted) {
      setState(() {});
    }
  }

  String _message(AppNotification item) {
    if (item.friendStatus == 'accepted') {
      return 'You are now friends.';
    }
    if (item.friendStatus == 'declined') {
      return 'You declined this friend request.';
    }
    final inviteId = item.inviteId;
    if (inviteId == null) {
      return item.message;
    }
    final invite = findInviteById(inviteId);
    if (invite == null) {
      return item.message;
    }
    if (invite.status == 'accepted') {
      return 'You joined ${invite.clubName}.';
    }
    if (invite.status == 'declined') {
      return 'You declined the invite to ${invite.clubName}.';
    }
    return item.message;
  }

  bool _pending(AppNotification item) {
    if (item.friendStatus == 'pending') {
      return true;
    }
    final inviteId = item.inviteId;
    if (inviteId == null) {
      return false;
    }
    return findInviteById(inviteId)?.status == 'pending';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: unreadNotificationCount() == 0 ? null : _markAllRead,
            child: const Text('Read all'),
          ),
        ],
      ),
      body: dataNotifications.isEmpty
          ? const Center(child: Text('No notifications.'))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: dataNotifications.length,
              itemBuilder: (context, index) {
                final item = dataNotifications[index];
                final pending = _pending(item);
                return InkWell(
                  onTap: () => setState(() => item.isRead = true),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          item.isRead
                              ? CupertinoIcons.bell
                              : CupertinoIcons.bell_fill,
                          color: item.isRead
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: item.isRead
                                      ? FontWeight.w500
                                      : FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(_message(item)),
                              const SizedBox(height: 2),
                              Text(
                                item.timeAgo,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              if (pending)
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () => _answer(item, accept: true),
                                      child: const Text('Accept'),
                                    ),
                                    TextButton(
                                      onPressed: () => _answer(item, accept: false),
                                      child: const Text('Decline'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

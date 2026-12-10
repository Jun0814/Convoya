import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/notification/notification_data.dart';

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

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  Future<void> _markAllRead() async {
    for (final item in mockNotifications) {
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
    final name = ref.read(authSessionProvider)?.name ?? 'You';
    final message = accept
        ? await acceptClubInvite(item.inviteId!, name)
        : await declineClubInvite(item.inviteId!);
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
      body: mockNotifications.isEmpty
          ? const Center(child: Text('No notifications.'))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: mockNotifications.length,
              itemBuilder: (context, index) {
                final item = mockNotifications[index];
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

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';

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

// One row in the notification list.
class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    required this.isRead,
  });

  final String id;
  final String title;
  final String message;
  final String timeAgo;
  bool isRead;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<AppNotification> mockNotifications = [
  AppNotification(
    id: 'n1',
    title: 'Convoy is moving',
    message: 'Aina started Weekend Drive. Open the live map to follow.',
    timeAgo: '12 min ago',
    isRead: false,
  ),
  AppNotification(
    id: 'n2',
    title: 'Daniel is behind',
    message: 'Daniel Tan is about 2 km behind the group.',
    timeAgo: '30 min ago',
    isRead: false,
  ),
  AppNotification(
    id: 'n3',
    title: 'New trip plan',
    message: 'Penang Food Trail was added for 22 Nov 2026.',
    timeAgo: 'Yesterday',
    isRead: true,
  ),
  AppNotification(
    id: 'n4',
    title: 'Welcome',
    message: 'This demo uses sample data stored inside the app.',
    timeAgo: '2 days ago',
    isRead: true,
  ),
];

int unreadNotificationCount() {
  var count = 0;
  for (final item in mockNotifications) {
    if (!item.isRead) {
      count = count + 1;
    }
  }
  return count;
}

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  void _markAllRead() {
    setState(() {
      for (final item in mockNotifications) {
        item.isRead = true;
      }
    });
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
                return ListTile(
                  onTap: () => setState(() => item.isRead = true),
                  leading: Icon(
                    item.isRead
                        ? CupertinoIcons.bell
                        : CupertinoIcons.bell_fill,
                    color: item.isRead
                        ? AppColors.textSecondary
                        : AppColors.primary,
                  ),
                  title: Text(
                    item.title,
                    style: TextStyle(
                      fontWeight: item.isRead
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                  subtitle: Text('${item.message}\n${item.timeAgo}'),
                  isThreeLine: true,
                );
              },
            ),
    );
  }
}

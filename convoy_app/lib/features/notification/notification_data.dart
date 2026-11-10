// One row in the notification list.
class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    required this.isRead,
    this.inviteId,
  });

  final String id;
  final String title;
  String message;
  final String timeAgo;
  bool isRead;

  // Set when this row is a club invite the user can accept or decline.
  final String? inviteId;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<AppNotification> mockNotifications = [
  AppNotification(
    id: 'n-invite',
    title: 'Club invitation',
    message: 'Hafiz invited you to Motor Drive Group.',
    timeAgo: '1 hour ago',
    isRead: false,
    inviteId: 'inv-motor',
  ),
  AppNotification(
    id: 'n-event',
    title: 'This Saturday',
    message: 'Sunset Espresso is on your map for Sat, 14 Nov.',
    timeAgo: 'Today',
    isRead: false,
  ),
  AppNotification(
    id: 'n-welcome',
    title: 'Welcome',
    message: 'Create a club, add a car, and put your next meet on the map.',
    timeAgo: '2 days ago',
    isRead: true,
  ),
];

void pushNotification(AppNotification notification) {
  mockNotifications.insert(0, notification);
}

int unreadNotificationCount() {
  var count = 0;
  for (final item in mockNotifications) {
    if (!item.isRead) {
      count = count + 1;
    }
  }
  return count;
}

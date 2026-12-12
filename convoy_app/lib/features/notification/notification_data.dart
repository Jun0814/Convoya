import 'package:convoy_app/core/api/api.dart';

// One row in the notification list.
class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    required this.isRead,
    this.inviteId,
    this.friendRequestId,
    this.friendStatus,
  });

  final String id;
  final String title;
  String message;
  final String timeAgo;
  bool isRead;

  // Set when this row is a club invite the user can accept or decline.
  final String? inviteId;
  final String? friendRequestId;
  String? friendStatus;
}

final List<AppNotification> dataNotifications = [];

Future<void> reloadNotes() async {
  final data = await Api.get('/api/notifications');
  final notes = (data['notifications'] as List).map((item) {
    final json = item as Map<String, dynamic>;
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      timeAgo: _timeAgo(json['createdAt'] as String?),
      isRead: json['isRead'] as bool,
      inviteId: json['inviteId'] as String?,
      friendRequestId: json['friendRequestId'] as String?,
      friendStatus: json['friendStatus'] as String?,
    );
  }).toList();
  dataNotifications
    ..clear()
    ..addAll(notes);
}

String _timeAgo(String? iso) {
  if (iso == null) {
    return 'Just now';
  }
  final diff = DateTime.now().difference(DateTime.parse(iso).toLocal());
  if (diff.inMinutes < 1) {
    return 'Just now';
  }
  if (diff.inHours < 1) {
    return '${diff.inMinutes} min ago';
  }
  if (diff.inDays < 1) {
    return '${diff.inHours} hr ago';
  }
  return '${diff.inDays} days ago';
}

void pushNotification(AppNotification notification) {
  dataNotifications.insert(0, notification);
}

int unreadNotificationCount() {
  var count = 0;
  for (final item in dataNotifications) {
    if (!item.isRead) {
      count = count + 1;
    }
  }
  return count;
}

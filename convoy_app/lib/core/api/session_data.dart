import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/event/event_data.dart';
import 'package:convoy_app/features/notification/notification_data.dart';
import 'package:convoy_app/features/profile/garage.dart';
import 'package:convoy_app/features/profile/people.dart';

UserAccount accountFrom(Map<String, dynamic> json) {
  return UserAccount(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    username: json['username'] as String,
    photoPath: json['photoPath'] as String?,
  );
}

Future<void> loadSession() {
  return Future.wait([
    reloadClubs(),
    reloadEvents(),
    reloadCars(),
    reloadFriends(),
    reloadNotes(),
  ]);
}

void clearSession() {
  Api.token = null;
  dataClubs.clear();
  dataInvites.clear();
  dataEvents.clear();
  dataCars.clear();
  dataPeople.clear();
  dataFriendIds.clear();
  dataRequestedIds.clear();
  dataNotifications.clear();
}

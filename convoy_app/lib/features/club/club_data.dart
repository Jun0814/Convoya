import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/features/notification/notification_data.dart';

class Club {
  Club({
    required this.id,
    required this.handle,
    required this.name,
    required this.description,
    required this.isPublic,
    required this.ownerId,
    required this.ownerName,
    required this.isMember,
    required this.memberCount,
    required this.meetCount,
    required this.memberNames,
    this.coverPath,
  });

  final String id;
  final String handle;
  final String name;
  final String description;
  final bool isPublic;
  final String ownerId;
  final String ownerName;
  bool isMember;
  int memberCount;
  final int meetCount;
  final List<String> memberNames;
  final String? coverPath;
}

class ClubInvite {
  ClubInvite({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.handle,
    required this.fromName,
    required this.toUsername,
    required this.status,
  });

  final String id;
  final String clubId;
  final String clubName;
  final String handle;
  final String fromName;
  final String toUsername;

  // pending, accepted, or declined.
  String status;
}

final List<Club> mockClubs = [];
final List<ClubInvite> mockInvites = [];

Club _clubFrom(Map<String, dynamic> json) {
  return Club(
    id: json['id'] as String,
    handle: json['handle'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    isPublic: json['isPublic'] as bool,
    ownerId: json['ownerId'] as String,
    ownerName: json['ownerName'] as String,
    isMember: json['isMember'] as bool,
    memberCount: json['memberCount'] as int,
    meetCount: json['meetCount'] as int? ?? 0,
    memberNames: (json['memberNames'] as List).cast<String>(),
    coverPath: json['coverPath'] as String?,
  );
}

Future<void> reloadClubs() async {
  final data = await Api.get('/api/clubs');
  final clubs = (data['clubs'] as List)
      .map((item) => _clubFrom(item as Map<String, dynamic>))
      .toList();
  mockClubs
    ..clear()
    ..addAll(clubs);
  final invites = await Api.get('/api/invites');
  mockInvites
    ..clear()
    ..addAll(
      (invites['invites'] as List).map((item) {
        final json = item as Map<String, dynamic>;
        return ClubInvite(
          id: json['id'] as String,
          clubId: json['clubId'] as String,
          clubName: json['clubName'] as String,
          handle: json['handle'] as String,
          fromName: json['fromName'] as String,
          toUsername: json['toUsername'] as String,
          status: json['status'] as String,
        );
      }),
    );
}

String normalizeHandle(String value) {
  return value.trim().toLowerCase().replaceFirst(RegExp(r'^@'), '');
}

bool handleTaken(String handle) {
  final key = normalizeHandle(handle);
  for (final club in mockClubs) {
    if (club.handle == key) {
      return true;
    }
  }
  return false;
}

Club? findClubById(String id) {
  for (final club in mockClubs) {
    if (club.id == id) {
      return club;
    }
  }
  return null;
}

ClubInvite? findInviteById(String id) {
  for (final invite in mockInvites) {
    if (invite.id == id) {
      return invite;
    }
  }
  return null;
}

List<Club> memberClubs() {
  final clubs = <Club>[];
  for (final club in mockClubs) {
    if (club.isMember) {
      clubs.add(club);
    }
  }
  return clubs;
}

Future<String?> joinClub(Club club, String memberName) async {
  return _run(() => Api.post('/api/clubs/${club.id}/join'));
}

Future<String?> leaveClub(Club club, String memberName) async {
  return _run(() => Api.post('/api/clubs/${club.id}/leave'));
}

Future<String?> removeClubMember(Club club, String memberName) async {
  return _run(() => Api.delete('/api/clubs/${club.id}/members', {'name': memberName}));
}

Future<String?> deleteClub(String id) async {
  return _run(() => Api.delete('/api/clubs/$id'));
}

Future<String?> acceptClubInvite(String inviteId, String memberName) async {
  final message = await _run(() => Api.post('/api/invites/$inviteId/accept'));
  await reloadNotes();
  return message;
}

Future<String?> declineClubInvite(String inviteId) async {
  final message = await _run(() => Api.post('/api/invites/$inviteId/decline'));
  await reloadNotes();
  return message;
}

Future<String?> _run(Future<Map<String, dynamic>> Function() call) async {
  try {
    await call();
    await reloadClubs();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

int pendingInvitesFor(String clubId) {
  var count = 0;
  for (final invite in mockInvites) {
    if (invite.clubId == clubId && invite.status == 'pending') {
      count = count + 1;
    }
  }
  return count;
}

Future<String?> sendClubInvites({
  required String clubId,
  required List<String> usernames,
}) async {
  return _run(
    () => Api.post('/api/clubs/$clubId/invites', {'invites': usernames}),
  );
}

Future<String?> createClub({
  required String handle,
  required String name,
  required String description,
  required bool isPublic,
  String? coverPath,
  List<String> invites = const [],
}) async {
  try {
    await Api.post('/api/clubs', {
      'handle': handle,
      'name': name,
      'description': description,
      'isPublic': isPublic,
      'coverUrl': coverPath ?? '',
      'invites': invites,
    });
    await reloadClubs();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

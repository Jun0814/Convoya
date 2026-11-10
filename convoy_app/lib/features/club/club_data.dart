import 'package:uuid/uuid.dart';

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

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<Club> mockClubs = [
  Club(
    id: 'club-gostreet',
    handle: 'gostreetauto',
    name: 'GoStreet Auto Official Club',
    description: 'Weekend drives, shop talk, and the occasional sunrise meet.',
    isPublic: true,
    ownerId: 'gostreet',
    ownerName: 'GoStreet',
    isMember: false,
    memberCount: 270,
    meetCount: 2,
    memberNames: ['GoStreet', 'Aina Rahman', 'Daniel Tan'],
  ),
  Club(
    id: 'club-motor',
    handle: 'motordrivegroup',
    name: 'Motor Drive Group',
    description: 'Drives, meets, and the long way home.',
    isPublic: true,
    ownerId: 'hafiz',
    ownerName: 'Hafiz',
    isMember: false,
    memberCount: 195,
    meetCount: 4,
    memberNames: ['Hafiz', 'Mei Ling', 'Sarah Ong'],
  ),
];

final List<ClubInvite> mockInvites = [
  ClubInvite(
    id: 'inv-motor',
    clubId: 'club-motor',
    clubName: 'Motor Drive Group',
    handle: 'motordrivegroup',
    fromName: 'Hafiz',
    toUsername: 'you',
    status: 'pending',
  ),
];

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

void joinClub(Club club, String memberName) {
  if (club.isMember) {
    return;
  }
  club.isMember = true;
  club.memberCount = club.memberCount + 1;
  if (!club.memberNames.contains(memberName)) {
    club.memberNames.insert(0, memberName);
  }
}

void leaveClub(Club club, String memberName) {
  if (!club.isMember) {
    return;
  }
  club.isMember = false;
  if (club.memberCount > 1) {
    club.memberCount = club.memberCount - 1;
  }
  club.memberNames.remove(memberName);
}

void removeClubMember(Club club, String memberName) {
  if (memberName == club.ownerName) {
    return;
  }
  final removed = club.memberNames.remove(memberName);
  if (!removed) {
    return;
  }
  if (club.memberCount > 1) {
    club.memberCount = club.memberCount - 1;
  }
}

void deleteClub(String id) {
  mockClubs.removeWhere((club) => club.id == id);
  mockInvites.removeWhere((invite) => invite.clubId == id);
}

void acceptClubInvite(String inviteId, String memberName) {
  final invite = findInviteById(inviteId);
  if (invite == null || invite.status != 'pending') {
    return;
  }
  invite.status = 'accepted';
  final club = findClubById(invite.clubId);
  if (club != null) {
    joinClub(club, memberName);
  }
}

void declineClubInvite(String inviteId) {
  final invite = findInviteById(inviteId);
  if (invite == null || invite.status != 'pending') {
    return;
  }
  invite.status = 'declined';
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

// Records an invite and drops a note in the sender's notification list.
// The other person would accept it on their own phone. This demo keeps
// one incoming invite (Hafiz -> you) so Accept and Decline can be tried.
void sendClubInvites({
  required Club club,
  required String fromName,
  required List<String> usernames,
}) {
  for (final raw in usernames) {
    final username = normalizeHandle(raw);
    if (username.isEmpty || _pending(club.id, username)) {
      continue;
    }
    final invite = ClubInvite(
      id: const Uuid().v4(),
      clubId: club.id,
      clubName: club.name,
      handle: club.handle,
      fromName: fromName,
      toUsername: username,
      status: 'pending',
    );
    mockInvites.add(invite);
    pushNotification(
      AppNotification(
        id: const Uuid().v4(),
        title: 'Invitation sent',
        message: '@$username was invited to ${club.name}.',
        timeAgo: 'Just now',
        isRead: false,
      ),
    );
  }
}

bool _pending(String clubId, String username) {
  for (final invite in mockInvites) {
    if (invite.clubId == clubId &&
        invite.toUsername == username &&
        invite.status == 'pending') {
      return true;
    }
  }
  return false;
}

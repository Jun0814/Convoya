import 'package:flutter_riverpod/flutter_riverpod.dart';

// The person using the app.
class UserAccount {
  const UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.username,
    this.photoPath,
  });

  final String id;
  final String name;
  final String email;
  final String username;
  final String? photoPath;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
// The account created on the Register screen. Closing the app forgets it.
UserAccount? mockRegisteredAccount;

// Turns "june@email.com" into "June" for the demo login.
String displayNameFromEmail(String email) {
  final raw = email.split('@').first.trim();
  if (raw.isEmpty) {
    return 'Driver';
  }
  return raw[0].toUpperCase() + raw.substring(1);
}

// "june@example.com" -> "june". Used as the invite username.
String usernameFromEmail(String email) {
  final raw = email.split('@').first.trim().toLowerCase();
  final cleaned = raw.replaceAll(RegExp(r'[^a-z0-9_]'), '');
  if (cleaned.length < 3) {
    return 'driver';
  }
  if (cleaned.length > 20) {
    return cleaned.substring(0, 20);
  }
  return cleaned;
}

// Remembers who is logged in while the app is open.
//
// Riverpod shares this object with every screen.
// ref.watch(authSessionProvider) redraws a screen when the user changes.
// ref.read(authSessionProvider.notifier) is for a button tap, such as sign in.
class AuthSession extends Notifier<UserAccount?> {
  @override
  UserAccount? build() {
    return null;
  }

  void signIn(UserAccount user) {
    state = user;
  }

  void updateName(String name) {
    final user = state;
    if (user == null) {
      return;
    }
    _replace(user, name: name.trim());
  }

  void updatePhoto(String? photoPath) {
    final user = state;
    if (user == null) {
      return;
    }
    _replace(user, photoPath: photoPath);
  }

  void _replace(UserAccount user, {String? name, String? photoPath}) {
    final updated = UserAccount(
      id: user.id,
      name: name ?? user.name,
      email: user.email,
      username: user.username,
      photoPath: photoPath ?? user.photoPath,
    );
    state = updated;

    final registered = mockRegisteredAccount;
    if (registered != null &&
        registered.email.toLowerCase() == updated.email.toLowerCase()) {
      mockRegisteredAccount = updated;
    }
  }

  void signOut() {
    state = null;
  }
}

final authSessionProvider = NotifierProvider<AuthSession, UserAccount?>(
  AuthSession.new,
);

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/app/app_constants.dart';
import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/api/session_data.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/utils/pick_photo.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/live_refresh.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/profile/garage.dart';
import 'package:convoy_app/features/profile/people.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with LiveRefresh {
  @override
  void initState() {
    super.initState();
    watchServer(loadSession);
  }

  Future<void> _changePhoto() async {
    final path = await pickPhoto(context);
    if (!mounted || path == null) {
      return;
    }
    final user = ref.read(authSessionProvider);
    if (user == null) {
      return;
    }
    try {
      final data = await Api.patch('/api/me', {
        'name': user.name,
        'photoUrl': path,
      });
      ref
          .read(authSessionProvider.notifier)
          .signIn(accountFrom(data['user'] as Map<String, dynamic>));
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    }
  }

  Future<void> _logout() async {
    final shouldLeave = await showConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'You can log in again with your email and password.',
      confirmLabel: 'Log out',
      isDestructive: true,
    );
    if (!shouldLeave || !mounted) {
      return;
    }
    clearSession();
    ref.read(authSessionProvider.notifier).signOut();
    context.go('/login');
  }

  void _about() {
    showMessageDialog(
      context: context,
      title: AppConstants.appName,
      message: 'Final year project. Clubs, events, and your garage are saved on the server. The map is a demo, and the walkie button is visual for now.',
    );
  }

  Future<void> _open(String route) async {
    await pushAndRefresh(
      context: context,
      route: route,
      onReturn: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider);
    final name = user?.name ?? 'Driver';
    final email = user?.email ?? '';
    final username = user?.username ?? 'driver';
    final carCount = dataCars.length;
    final friendCount = dataFriends.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          12,
          AppSpacing.page,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          Center(
            child: GestureDetector(
              onTap: _changePhoto,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  MemberAvatar(
                    name: name,
                    radius: 42,
                    imagePath: user?.photoPath,
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                      child: const Icon(
                        CupertinoIcons.camera_fill,
                        size: 14,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            '@$username',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 2),
          Text(
            email,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          _ProfileTile(
            icon: CupertinoIcons.car_detailed,
            label: 'My cars',
            subtitle: carCount == 1 ? '1 car' : '$carCount cars',
            onTap: () => _open('/cars'),
          ),
          _ProfileTile(
            icon: CupertinoIcons.person_2,
            label: 'Friends',
            subtitle: friendCount == 1 ? '1 friend' : '$friendCount friends',
            onTap: () => _open('/friends'),
          ),
          _ProfileTile(
            icon: CupertinoIcons.pencil,
            label: 'Edit profile',
            onTap: () => _open('/edit-profile'),
          ),
          _ProfileTile(
            icon: CupertinoIcons.bell,
            label: 'Notifications',
            onTap: () => _open('/notifications'),
          ),
          _ProfileTile(
            icon: CupertinoIcons.info,
            label: 'About ${AppConstants.appName}',
            onTap: _about,
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _logout,
            child: const Text(
              'Log out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Icon(icon, color: AppColors.textPrimary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(CupertinoIcons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/app/app_constants.dart';
import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _logout() async {
    final shouldLeave = await showConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'You can log in again with the demo email and password.',
      confirmLabel: 'Log out',
      isDestructive: true,
    );
    if (!shouldLeave || !mounted) {
      return;
    }
    ref.read(authSessionProvider.notifier).signOut();
    context.go('/login');
  }

  void _about() {
    showMessageDialog(
      context: context,
      title: AppConstants.appName,
      message:
          'Final year project demo. This version is the phone interface with sample data. The server, live GPS, and real voice chat come in a later phase.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authSessionProvider);
    final name = user?.name ?? 'Driver';
    final email = user?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          12,
          AppSpacing.page,
          MediaQuery.paddingOf(context).bottom + 12,
        ),
        children: [
          Center(child: MemberAvatar(name: name, radius: 40)),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            email,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          _ProfileTile(
            icon: CupertinoIcons.pencil,
            label: 'Edit profile',
            onTap: () async {
              await context.push('/edit-profile');
              if (!mounted) {
                return;
              }
              setState(() {});
            },
          ),
          _ProfileTile(
            icon: CupertinoIcons.bell,
            label: 'Notifications',
            onTap: () {
              pushAndRefresh(
                context: context,
                route: '/notifications',
                onReturn: () => setState(() {}),
              );
            },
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
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      trailing: const Icon(CupertinoIcons.chevron_right),
      onTap: onTap,
    );
  }
}

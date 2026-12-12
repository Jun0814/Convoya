import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/live_refresh.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/core/widgets/section_header.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/club/club_mark.dart';
import 'package:convoy_app/features/profile/invite_picker.dart';

class ClubDetailScreen extends ConsumerStatefulWidget {
  const ClubDetailScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends ConsumerState<ClubDetailScreen>
    with LiveRefresh {
  @override
  void initState() {
    super.initState();
    watchServer(reloadClubs);
  }

  Future<void> _invite(Club club) async {
    final selected = <String>[];
    final username = ref.read(authSessionProvider)?.username;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return SizedBox(
                height: 540,
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        children: [
                          Text(
                            'Invite friends',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          InvitePicker(
                            selected: selected,
                            excludeUsername: username,
                            onChanged: (value) {
                              setSheetState(() {
                                selected
                                  ..clear()
                                  ..addAll(value);
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: PrimaryButton(
                        label: 'Send invites',
                        onPressed: selected.isEmpty
                            ? null
                            : () => _sendInvites(
                                sheetContext,
                                club,
                                List<String>.from(selected),
                              ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );

    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<void> _sendInvites(
    BuildContext sheetContext,
    Club club,
    List<String> usernames,
  ) async {
    final message = await sendClubInvites(clubId: club.id, usernames: usernames);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    if (sheetContext.mounted) {
      Navigator.pop(sheetContext);
    }
  }

  Future<void> _join(Club club, String name) async {
    final message = await joinClub(club, name);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You joined the club')),
    );
  }

  Future<void> _leave(Club club, String name) async {
    final message = await leaveClub(club, name);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _removeMember(Club club, String name) async {
    final shouldRemove = await showConfirmDialog(
      context: context,
      title: 'Remove $name?',
      message: 'They leave this club.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!shouldRemove || !mounted) {
      return;
    }
    final message = await removeClubMember(club, name);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _delete(Club club) async {
    final shouldDelete = await showConfirmDialog(
      context: context,
      title: 'Delete this club?',
      message: 'Members lose the club. This demo cannot undo it.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!shouldDelete || !mounted) {
      return;
    }
    final message = await deleteClub(club.id);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    context.pop('deleted');
  }

  @override
  Widget build(BuildContext context) {
    final club = findClubById(widget.clubId);
    if (club == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: CupertinoIcons.search,
          title: 'Club not found',
          message: 'This club is not in the sample list.',
        ),
      );
    }

    final user = ref.watch(authSessionProvider);
    final name = user?.name ?? 'You';
    final isOwner = user != null && club.ownerId == user.id;
    final textTheme = Theme.of(context).textTheme;
    final pending = pendingInvitesFor(club.id);
    final extra = club.memberCount - club.memberNames.length;

    return Scaffold(
      appBar: AppBar(title: Text(club.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          8,
          AppSpacing.page,
          24,
        ),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: ClubCover(imagePath: club.coverPath, height: 140),
          ),
          const SizedBox(height: 16),
          Text(club.name, style: textTheme.titleLarge),
          Text('@${club.handle}', style: textTheme.bodyMedium),
          const SizedBox(height: 12),
          Text(
            club.isPublic ? 'Public club' : 'Private club',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${club.memberCount} members  ·  ${club.meetCount} meets',
            style: textTheme.bodyMedium,
          ),
          if (club.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(club.description, style: textTheme.bodyLarge),
          ],
          const SizedBox(height: 16),
          if (!club.isMember && club.isPublic)
            PrimaryButton(
              label: 'Join club',
              onPressed: () => _join(club, name),
            ),
          if (!club.isMember && !club.isPublic)
            Text(
              'This club is private. You need an invite.',
              style: textTheme.bodyMedium,
            ),
          if (club.isMember && isOwner) ...[
            PrimaryButton(
              label: 'Invite friends',
              onPressed: () => _invite(club),
            ),
            const SizedBox(height: 10),
            SecondaryButton(
              label: 'Delete club',
              onPressed: () => _delete(club),
            ),
          ],
          if (club.isMember && !isOwner)
            SecondaryButton(
              label: 'Leave club',
              onPressed: () => _leave(club, name),
            ),
          if (isOwner && pending > 0) ...[
            const SizedBox(height: 12),
            Text(
              pending == 1
                  ? '1 invite is still waiting for a reply.'
                  : '$pending invites are still waiting for a reply.',
              style: textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 20),
          const SectionHeader(title: 'Members'),
          const SizedBox(height: 8),
          for (final member in club.memberNames) ...[
            _MemberRow(
              name: member,
              role: member == club.ownerName ? 'Owner' : 'Member',
              onRemove: isOwner && member != club.ownerName
                  ? () => _removeMember(club, member)
                  : null,
            ),
            const SizedBox(height: 8),
          ],
          if (extra > 0) Text('and $extra more', style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.name, required this.role, this.onRemove});

  final String name;
  final String role;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          MemberAvatar(name: name),
          const SizedBox(width: 12),
          Expanded(
            child: Text(name, style: Theme.of(context).textTheme.titleSmall),
          ),
          Text(role, style: Theme.of(context).textTheme.bodyMedium),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: const Icon(CupertinoIcons.minus_circle, size: 20),
            ),
        ],
      ),
    );
  }
}

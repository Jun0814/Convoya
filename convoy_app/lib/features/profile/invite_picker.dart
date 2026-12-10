import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/features/profile/people.dart';

// Search friends, or any username, and toggle who gets an invite.
class InvitePicker extends StatefulWidget {
  const InvitePicker({
    super.key,
    required this.selected,
    required this.onChanged,
    this.excludeUsername,
    this.emptyMessage =
        'No friends yet. Add friends from your profile, then invite them here.',
  });

  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final String? excludeUsername;
  final String emptyMessage;

  @override
  State<InvitePicker> createState() => _InvitePickerState();
}

class _InvitePickerState extends State<InvitePicker> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Person> get _people {
    final excluded = widget.excludeUsername?.toLowerCase();
    final source = _query.trim().isEmpty ? mockFriends : searchPeople(_query);
    final people = <Person>[];
    for (final person in source) {
      if (person.username == excluded) {
        continue;
      }
      people.add(person);
    }
    return people;
  }

  void _toggle(String username) {
    final next = List<String>.from(widget.selected);
    if (next.contains(username)) {
      next.remove(username);
    } else {
      next.add(username);
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _search,
          autocorrect: false,
          onChanged: (value) async {
            setState(() => _query = value);
            await lookupPeople(value);
            if (mounted) {
              setState(() {});
            }
          },
          decoration: const InputDecoration(
            hintText: 'Search friends...',
            prefixIcon: Icon(CupertinoIcons.search),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Selected (${widget.selected.length})',
          style: textTheme.titleSmall,
        ),
        if (widget.selected.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final username in widget.selected)
                InputChip(
                  label: Text('@$username'),
                  onDeleted: () => _toggle(username),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (people.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                const Icon(
                  CupertinoIcons.person_2,
                  size: 36,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  _query.trim().isEmpty
                      ? widget.emptyMessage
                      : 'No one matches that search. Try a username.',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          for (final person in people)
            _PersonRow(
              person: person,
              selected: widget.selected.contains(person.username),
              onTap: () => _toggle(person.username),
            ),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.person,
    required this.selected,
    required this.onTap,
  });

  final Person person;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? const Color(0xFF2C2C2E) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                MemberAvatar(name: person.name, radius: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.name,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '@${person.username}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  selected
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

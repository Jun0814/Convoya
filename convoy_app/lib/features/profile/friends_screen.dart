import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/live_refresh.dart';
import 'package:convoy_app/core/widgets/member_avatar.dart';
import 'package:convoy_app/features/authentication/auth_session.dart';
import 'package:convoy_app/features/profile/people.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> with LiveRefresh {
  final _searchBox = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    watchServer(() => lookupPeople(_query));
  }

  @override
  void dispose() {
    _searchBox.dispose();
    super.dispose();
  }

  List<Person> get _people {
    final username = ref.read(authSessionProvider)?.username;
    final source = _query.trim().isEmpty ? dataFriends : searchPeople(_query);
    final people = <Person>[];
    for (final person in source) {
      if (person.username == username) {
        continue;
      }
      people.add(person);
    }
    return people;
  }

  Future<void> _search(String value) async {
    setState(() => _query = value);
    await lookupPeople(value);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _remove(Person person) async {
    final message = await removeFriend(person.id);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  Future<void> _add(Person person) async {
    final message = await addFriend(person.username);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    if (_query.trim().isNotEmpty) {
      await lookupPeople(_query);
    }
    if (!mounted) {
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Friend request sent to ${person.name}')));
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    final searching = _query.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Friends')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              4,
              AppSpacing.page,
              8,
            ),
            child: TextField(
              controller: _searchBox,
              autocorrect: false,
              onChanged: _search,
              decoration: const InputDecoration(
                hintText: 'Search by name or email',
                prefixIcon: Icon(CupertinoIcons.search),
              ),
            ),
          ),
          Expanded(
            child: people.isEmpty
                ? EmptyState(
                    icon: CupertinoIcons.person_2,
                    title: searching ? 'No one found' : 'No friends yet',
                    message: searching
                        ? 'Try another name or email.'
                        : 'Search for someone by name or email and add them.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      4,
                      AppSpacing.page,
                      24,
                    ),
                    itemCount: people.length,
                    itemBuilder: (context, index) {
                      final person = people[index];
                      final friend = isFriend(person.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            MemberAvatar(name: person.name),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    person.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  Text(
                                    person.email,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                  Text(
                                    '@${person.username}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            if (friend && searching)
                              const Text('Friends')
                            else if (friend)
                              TextButton(
                                onPressed: () => _remove(person),
                                child: const Text('Remove'),
                              )
                            else if (isRequested(person.id))
                              const Text('Requested')
                            else
                              TextButton(
                                onPressed: () => _add(person),
                                child: const Text('Add'),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

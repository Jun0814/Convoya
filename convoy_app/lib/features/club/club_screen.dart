import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/mode_switch.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/core/widgets/secondary_button.dart';
import 'package:convoy_app/features/club/club_data.dart';
import 'package:convoy_app/features/club/club_mark.dart';

class ClubScreen extends StatefulWidget {
  const ClubScreen({super.key, this.initialTab});

  // "browse" opens the public list. "mine" opens clubs you belong to.
  final String? initialTab;

  @override
  State<ClubScreen> createState() => _ClubScreenState();
}

class _ClubScreenState extends State<ClubScreen> {
  final _searchController = TextEditingController();
  String _mode = 'My Clubs';
  String _query = '';
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _applyTab(widget.initialTab);
    reloadClubs().then((_) {
      if (mounted) {
        setState(() {});
      }
    }).catchError((_) {});
  }

  @override
  void didUpdateWidget(ClubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      _applyTab(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyTab(String? tab) {
    if (tab == 'browse') {
      _mode = 'Browse';
    } else if (tab == 'mine') {
      _mode = 'My Clubs';
    }
  }

  Future<void> _create() {
    return pushAndRefresh(
      context: context,
      route: '/clubs/create',
      onReturn: () => setState(() => _mode = 'My Clubs'),
    );
  }

  Future<void> _open(Club club) {
    return pushAndRefresh(
      context: context,
      route: '/club/${club.id}',
      onReturn: () => setState(() {}),
    );
  }

  bool _matches(Club club) {
    final text = _query.trim().toLowerCase().replaceAll('@', '');
    if (text.isEmpty) {
      return true;
    }
    return club.name.toLowerCase().contains(text) || club.handle.contains(text);
  }

  @override
  Widget build(BuildContext context) {
    final browsing = _mode == 'Browse';
    final visible = <Club>[];
    for (final club in mockClubs) {
      final inTab = browsing ? club.isPublic && !club.isMember : club.isMember;
      if (inTab && _matches(club)) {
        visible.add(club);
      }
    }

    final showWelcome = !browsing && _query.isEmpty && memberClubs().isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                autocorrect: false,
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Search clubs',
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              )
            : const Text('Clubs'),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _searching = !_searching;
                if (!_searching) {
                  _query = '';
                  _searchController.clear();
                }
              });
            },
            icon: Icon(
              _searching ? CupertinoIcons.xmark : CupertinoIcons.search,
            ),
          ),
          IconButton(onPressed: _create, icon: const Icon(CupertinoIcons.plus)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              4,
              AppSpacing.page,
              12,
            ),
            child: ModeSwitch(
              options: const ['My Clubs', 'Browse'],
              selected: _mode,
              onSelected: (value) => setState(() => _mode = value),
            ),
          ),
          Expanded(
            child: showWelcome
                ? _Welcome(
                    onCreate: _create,
                    onBrowse: () {
                      setState(() => _mode = 'Browse');
                    },
                  )
                : visible.isEmpty
                ? EmptyState(
                    icon: CupertinoIcons.person_3,
                    title: browsing ? 'No public clubs' : 'No clubs yet',
                    message: _query.isEmpty
                        ? 'Create a club and it will show up here.'
                        : 'Nothing matches that search.',
                  )
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      MediaQuery.paddingOf(context).bottom + 96,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final club = visible[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ClubCard(club: club, onTap: () => _open(club)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onCreate, required this.onBrowse});

  final VoidCallback onCreate;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        24,
        AppSpacing.page,
        MediaQuery.paddingOf(context).bottom + 96,
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              Text(
                'No clubs yet',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Clubs are where your crew keeps its people in one place. Start one and pull your friends in.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Create a club', onPressed: onCreate),
              const SizedBox(height: 10),
              SecondaryButton(label: 'Browse clubs', onPressed: onBrowse),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({required this.club, required this.onTap});

  final Club club;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meets = club.meetCount == 1 ? '1 meet' : '${club.meetCount} meets';

    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClubCover(imagePath: club.coverPath, height: 104),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  club.name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text('@${club.handle}', style: textTheme.bodyMedium),
                const SizedBox(height: 8),
                Text(
                  '${club.memberCount} members  ·  $meets',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

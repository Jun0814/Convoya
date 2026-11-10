import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/features/event/event_data.dart';

// Bottom sheet used while picking a meet spot or a drive stop.
Future<MapPlace?> pickPlace(BuildContext context) {
  return showModalBottomSheet<MapPlace>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: const Color(0xFF000000),
    builder: (context) {
      final height = MediaQuery.sizeOf(context).height * 0.78;
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(height: height, child: const _PlaceSearch()),
      );
    },
  );
}

class _PlaceSearch extends StatefulWidget {
  const _PlaceSearch();

  @override
  State<_PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState extends State<_PlaceSearch> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<MapPlace> get _results {
    final text = _query.trim().toLowerCase();
    if (text.isEmpty) {
      return samplePlaces;
    }
    final matches = <MapPlace>[];
    for (final place in samplePlaces) {
      if (place.name.toLowerCase().contains(text) ||
          place.address.toLowerCase().contains(text)) {
        matches.add(place);
      }
    }
    return matches;
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            'Search location',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search for a location...',
              prefixIcon: const Icon(CupertinoIcons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(CupertinoIcons.location_fill),
          title: const Text('Use current location'),
          subtitle: Text(placeCurrent.address),
          onTap: () => Navigator.pop(context, placeCurrent),
        ),
        const Divider(height: 1),
        Expanded(
          child: results.isEmpty
              ? const Center(child: Text('No places match that search.'))
              : ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final place = results[index];
                    return ListTile(
                      leading: const Icon(
                        CupertinoIcons.location,
                        color: AppColors.textSecondary,
                      ),
                      title: Text(place.name),
                      subtitle: Text(place.address),
                      onTap: () => Navigator.pop(context, place),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

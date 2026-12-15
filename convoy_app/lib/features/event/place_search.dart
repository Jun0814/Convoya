import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/api/api.dart';
import 'package:convoy_app/core/widgets/dismiss_keyboard.dart';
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
  Timer? _wait;
  String _query = '';
  List<MapPlace> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _wait?.cancel();
    dismissKeyboard();
    _controller.dispose();
    super.dispose();
  }

  void _search(String value) {
    _wait?.cancel();
    setState(() {
      _query = value;
      _error = null;
    });
    final text = value.trim();
    if (text.isEmpty) {
      setState(() => _results = []);
      return;
    }
    _wait = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _loading = true);
      try {
        final data = await Api.get('/api/places?q=${Uri.encodeQueryComponent(text)}');
        final places = (data['places'] as List).map((item) {
          final json = item as Map<String, dynamic>;
          return MapPlace(
            name: json['name'] as String,
            address: json['address'] as String? ?? '',
            x: (json['x'] as num).toDouble(),
            y: (json['y'] as num).toDouble(),
          );
        }).toList();
        if (mounted) {
          setState(() {
            _results = places;
            _loading = false;
          });
        }
      } on ApiException catch (error) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = error.message;
          });
        }
      }
    });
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
            onTapOutside: (_) => dismissKeyboard(),
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Search for a location...',
              prefixIcon: const Icon(CupertinoIcons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _controller.clear();
                        _search('');
                      },
                      icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(CupertinoIcons.location_fill),
          title: const Text('Kuala Lumpur'),
          subtitle: Text(placeCurrent.address),
          onTap: () => Navigator.pop(context, placeCurrent),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!))
              : results.isEmpty
              ? Center(
                  child: Text(
                    _query.trim().isEmpty
                        ? 'Search for a place in Malaysia.'
                        : 'No places match that search.',
                  ),
                )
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

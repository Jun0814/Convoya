import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/widgets/choice_chips.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/recommendation_card.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';

// A suggested stop near a destination.
class Recommendation {
  const Recommendation({
    required this.name,
    required this.category,
    required this.area,
    required this.rating,
    required this.distance,
    required this.reason,
  });

  final String name;
  final String category;
  final String area;
  final double rating;
  final String distance;
  final String reason;
}

// MOCK DATA ONLY — Replace with backend integration in a later phase.
const List<Recommendation> mockRecommendations = [
  Recommendation(
    name: 'Restoran Capitol',
    category: 'Restaurant',
    area: 'Melaka',
    rating: 4.6,
    distance: '1.2 km',
    reason: 'Nyonya lunch stop with parking nearby.',
  ),
  Recommendation(
    name: 'Petronas Ayer Keroh',
    category: 'Fuel',
    area: 'Melaka',
    rating: 4.2,
    distance: '8 km',
    reason: 'Fuel up before the city roads.',
  ),
  Recommendation(
    name: 'The Daily Fix',
    category: 'Cafe',
    area: 'Melaka',
    rating: 4.4,
    distance: '2 km',
    reason: 'Coffee and a short rest for the drivers.',
  ),
  Recommendation(
    name: 'Jonker Walk',
    category: 'Attraction',
    area: 'Melaka',
    rating: 4.7,
    distance: '1.5 km',
    reason: 'Evening walk if the convoy arrives early.',
  ),
  Recommendation(
    name: 'Ayer Keroh Rest Area',
    category: 'Rest stop',
    area: 'Melaka',
    rating: 4.0,
    distance: '9 km',
    reason: 'Toilets and a stretch break.',
  ),
  Recommendation(
    name: 'Tek Sen Restaurant',
    category: 'Restaurant',
    area: 'Penang',
    rating: 4.5,
    distance: '3 km',
    reason: 'A shared dinner stop in George Town.',
  ),
  Recommendation(
    name: 'Shell Sungai Dua',
    category: 'Fuel',
    area: 'Penang',
    rating: 4.1,
    distance: '6 km',
    reason: 'Easy in-and-out for several cars.',
  ),
  Recommendation(
    name: 'ChinaHouse',
    category: 'Cafe',
    area: 'Penang',
    rating: 4.6,
    distance: '2.4 km',
    reason: 'Cake and coffee before the next leg.',
  ),
  Recommendation(
    name: 'Kek Lok Si',
    category: 'Attraction',
    area: 'Penang',
    rating: 4.8,
    distance: '7 km',
    reason: 'A viewpoint stop if the weather is clear.',
  ),
  Recommendation(
    name: 'Boh Tea',
    category: 'Cafe',
    area: 'Cameron Highlands',
    rating: 4.6,
    distance: '4 km',
    reason: 'A warm drink after the climb.',
  ),
  Recommendation(
    name: 'Petron Brinchang',
    category: 'Fuel',
    area: 'Cameron Highlands',
    rating: 4.0,
    distance: '2 km',
    reason: 'Top up before the mountain road.',
  ),
  Recommendation(
    name: 'Hyatt Beach Break',
    category: 'Rest stop',
    area: 'Kuantan',
    rating: 4.3,
    distance: '5 km',
    reason: 'A seaside pause for the group.',
  ),
];

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({super.key, required this.convoyId});

  final String convoyId;

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  static const List<String> _filters = [
    'All',
    'Restaurant',
    'Fuel',
    'Cafe',
    'Rest stop',
    'Attraction',
  ];

  String _selected = 'All';

  void _showDetail(Recommendation item) {
    showMessageDialog(
      context: context,
      title: item.name,
      message: '${item.reason}\n\nSaving places is added in a later phase.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final convoy = findConvoyById(widget.convoyId);
    final area = convoy?.destination;

    final List<Recommendation> visible = [];
    for (final item in mockRecommendations) {
      final sameArea = area == null || item.area == area;
      final sameCategory = _selected == 'All' || item.category == _selected;
      if (sameArea && sameCategory) {
        visible.add(item);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(area == null ? 'Ideas' : 'Ideas near $area'),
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
            child: ChoiceChips(
              options: _filters,
              selected: _selected,
              onSelected: (value) => setState(() => _selected = value),
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? const EmptyState(
                    icon: CupertinoIcons.star,
                    title: 'No ideas yet',
                    message:
                        'There are no sample places for this filter. Try All.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      24,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: RecommendationCard(
                          name: item.name,
                          category: item.category,
                          rating: item.rating,
                          distance: item.distance,
                          reason: item.reason,
                          onTap: () => _showDetail(item),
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

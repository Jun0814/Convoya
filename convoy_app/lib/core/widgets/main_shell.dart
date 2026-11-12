import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/widgets/custom_bottom_navigation_bar.dart';
import 'package:convoy_app/features/assistant/june_sheet.dart';

// The frame around Home, Clubs, Maps, and Profile.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const List<String> _tabs = ['/home', '/clubs', '/maps', '/profile'];

  int get _index {
    if (location.startsWith('/clubs')) {
      return 1;
    }
    if (location.startsWith('/maps')) {
      return 2;
    }
    if (location.startsWith('/profile')) {
      return 3;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: CustomBottomNavigationBar(
        currentIndex: _index,
        onTap: (index) => context.go(_tabs[index]),
        onJune: () => showJuneChat(context),
      ),
    );
  }
}

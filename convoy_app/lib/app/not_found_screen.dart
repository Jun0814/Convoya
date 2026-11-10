import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/widgets/empty_state.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: EmptyState(
        icon: CupertinoIcons.search,
        title: 'Page not found',
        message: 'This page does not exist.',
        buttonLabel: 'Go home',
        onButtonPressed: () => context.go('/home'),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'package:convoy_app/app/app_constants.dart';
import 'package:convoy_app/app/app_router.dart';
import 'package:convoy_app/app/app_theme.dart';
import 'package:convoy_app/core/widgets/dismiss_keyboard.dart';

class ConvoyaApp extends StatelessWidget {
  const ConvoyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      builder: (context, child) {
        return DismissKeyboard(child: child ?? const SizedBox.shrink());
      },
    );
  }
}

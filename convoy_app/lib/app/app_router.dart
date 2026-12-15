import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/app/not_found_screen.dart';
import 'package:convoy_app/core/widgets/dismiss_keyboard.dart';
import 'package:convoy_app/core/widgets/main_shell.dart';
import 'package:convoy_app/features/authentication/forgot_password_screen.dart';
import 'package:convoy_app/features/authentication/login_screen.dart';
import 'package:convoy_app/features/authentication/onboarding_screen.dart';
import 'package:convoy_app/features/authentication/register_screen.dart';
import 'package:convoy_app/features/authentication/splash_screen.dart';
import 'package:convoy_app/features/club/club_detail_screen.dart';
import 'package:convoy_app/features/club/club_screen.dart';
import 'package:convoy_app/features/club/create_club_screen.dart';
import 'package:convoy_app/features/event/create_event_screen.dart';
import 'package:convoy_app/features/event/event_detail_screen.dart';
import 'package:convoy_app/features/event/navigation_screen.dart';
import 'package:convoy_app/features/home/home_screen.dart';
import 'package:convoy_app/features/maps/maps_screen.dart';
import 'package:convoy_app/features/notification/notification_screen.dart';
import 'package:convoy_app/features/profile/add_car_screen.dart';
import 'package:convoy_app/features/profile/cars_screen.dart';
import 'package:convoy_app/features/profile/edit_profile_screen.dart';
import 'package:convoy_app/features/profile/friends_screen.dart';
import 'package:convoy_app/features/profile/profile_screen.dart';

Page<void> _slide(GoRouterState state, Widget child) {
  return CupertinoPage<void>(key: state.pageKey, child: child);
}

Page<void> _still(GoRouterState state, Widget child) {
  return NoTransitionPage<void>(key: state.pageKey, child: child);
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  observers: [HideKeyboardOnLeave()],
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    GoRoute(
      path: '/splash',
      pageBuilder: (context, state) => _slide(state, const SplashScreen()),
    ),
    GoRoute(
      path: '/onboarding',
      pageBuilder: (context, state) => _slide(state, const OnboardingScreen()),
    ),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) => _slide(state, const LoginScreen()),
    ),
    GoRoute(
      path: '/register',
      pageBuilder: (context, state) => _slide(state, const RegisterScreen()),
    ),
    GoRoute(
      path: '/forgot-password',
      pageBuilder: (context, state) =>
          _slide(state, const ForgotPasswordScreen()),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return MainShell(location: state.uri.path, child: child);
      },
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) => _still(state, const HomeScreen()),
        ),
        GoRoute(
          path: '/clubs',
          pageBuilder: (context, state) {
            return _still(
              state,
              ClubScreen(initialTab: state.uri.queryParameters['tab']),
            );
          },
        ),
        GoRoute(
          path: '/maps',
          pageBuilder: (context, state) => _still(state, const MapsScreen()),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => _still(state, const ProfileScreen()),
        ),
      ],
    ),
    GoRoute(
      path: '/notifications',
      pageBuilder: (context, state) =>
          _slide(state, const NotificationScreen()),
    ),
    GoRoute(
      path: '/clubs/create',
      pageBuilder: (context, state) => _slide(state, const CreateClubScreen()),
    ),
    GoRoute(
      path: '/club/:id',
      pageBuilder: (context, state) {
        return _slide(
          state,
          ClubDetailScreen(clubId: state.pathParameters['id'] ?? ''),
        );
      },
    ),
    GoRoute(
      path: '/maps/create',
      pageBuilder: (context, state) => _slide(state, const CreateEventScreen()),
    ),
    GoRoute(
      path: '/event/:id/navigate',
      pageBuilder: (context, state) {
        return _slide(
          state,
          NavigationScreen(eventId: state.pathParameters['id'] ?? ''),
        );
      },
    ),
    GoRoute(
      path: '/event/:id',
      pageBuilder: (context, state) {
        return _slide(
          state,
          EventDetailScreen(eventId: state.pathParameters['id'] ?? ''),
        );
      },
    ),
    GoRoute(
      path: '/friends',
      pageBuilder: (context, state) => _slide(state, const FriendsScreen()),
    ),
    GoRoute(
      path: '/cars',
      pageBuilder: (context, state) => _slide(state, const CarsScreen()),
    ),
    GoRoute(
      path: '/cars/add',
      pageBuilder: (context, state) => _slide(state, const AddCarScreen()),
    ),
    GoRoute(
      path: '/edit-profile',
      pageBuilder: (context, state) => _slide(state, const EditProfileScreen()),
    ),
  ],
);

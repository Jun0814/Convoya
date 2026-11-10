import 'package:go_router/go_router.dart';

import 'package:convoy_app/app/not_found_screen.dart';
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

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return MainShell(location: state.uri.path, child: child);
      },
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/clubs',
          builder: (context, state) {
            return ClubScreen(initialTab: state.uri.queryParameters['tab']);
          },
        ),
        GoRoute(path: '/maps', builder: (context, state) => const MapsScreen()),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationScreen(),
    ),
    GoRoute(
      path: '/clubs/create',
      builder: (context, state) => const CreateClubScreen(),
    ),
    GoRoute(
      path: '/club/:id',
      builder: (context, state) {
        return ClubDetailScreen(clubId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/maps/create',
      builder: (context, state) => const CreateEventScreen(),
    ),
    GoRoute(
      path: '/event/:id/navigate',
      builder: (context, state) {
        return NavigationScreen(eventId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/event/:id',
      builder: (context, state) {
        return EventDetailScreen(eventId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/friends',
      builder: (context, state) => const FriendsScreen(),
    ),
    GoRoute(path: '/cars', builder: (context, state) => const CarsScreen()),
    GoRoute(
      path: '/cars/add',
      builder: (context, state) => const AddCarScreen(),
    ),
    GoRoute(
      path: '/edit-profile',
      builder: (context, state) => const EditProfileScreen(),
    ),
  ],
);

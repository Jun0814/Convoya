import 'package:go_router/go_router.dart';

import 'package:convoy_app/app/not_found_screen.dart';
import 'package:convoy_app/core/widgets/main_shell.dart';
import 'package:convoy_app/features/authentication/forgot_password_screen.dart';
import 'package:convoy_app/features/authentication/login_screen.dart';
import 'package:convoy_app/features/authentication/onboarding_screen.dart';
import 'package:convoy_app/features/authentication/register_screen.dart';
import 'package:convoy_app/features/authentication/splash_screen.dart';
import 'package:convoy_app/features/convoy/convoy_detail_screen.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';
import 'package:convoy_app/features/convoy/create_convoy_screen.dart';
import 'package:convoy_app/features/convoy/join_convoy_screen.dart';
import 'package:convoy_app/features/home/home_screen.dart';
import 'package:convoy_app/features/map/live_map_screen.dart';
import 'package:convoy_app/features/notification/notification_screen.dart';
import 'package:convoy_app/features/profile/edit_profile_screen.dart';
import 'package:convoy_app/features/profile/profile_screen.dart';
import 'package:convoy_app/features/recommendation/recommendation_screen.dart';
import 'package:convoy_app/features/trip/plan_trip_screen.dart';
import 'package:convoy_app/features/trip/trip_detail_screen.dart';
import 'package:convoy_app/features/trip/trip_screen.dart';
import 'package:convoy_app/features/walkie_talkie/walkie_talkie_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  errorBuilder: (context, state) => const NotFoundScreen(),
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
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
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/convoys',
          builder: (context, state) => const ConvoyScreen(),
        ),
        GoRoute(
          path: '/trips',
          builder: (context, state) => const TripScreen(),
        ),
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
      path: '/convoys/create',
      builder: (context, state) => const CreateConvoyScreen(),
    ),
    GoRoute(
      path: '/convoys/join',
      builder: (context, state) => const JoinConvoyScreen(),
    ),
    GoRoute(
      path: '/convoy/:id',
      builder: (context, state) {
        return ConvoyDetailScreen(convoyId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/trips/plan',
      builder: (context, state) => const PlanTripScreen(),
    ),
    GoRoute(
      path: '/trip/:id',
      builder: (context, state) {
        return TripDetailScreen(tripId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/map/:id',
      builder: (context, state) {
        return LiveMapScreen(convoyId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/walkie/:id',
      builder: (context, state) {
        return WalkieTalkieScreen(convoyId: state.pathParameters['id'] ?? '');
      },
    ),
    GoRoute(
      path: '/recommendations/:id',
      builder: (context, state) {
        return RecommendationScreen(
          convoyId: state.pathParameters['id'] ?? '',
        );
      },
    ),
    GoRoute(
      path: '/edit-profile',
      builder: (context, state) => const EditProfileScreen(),
    ),
  ],
);

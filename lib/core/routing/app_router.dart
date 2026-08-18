import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/destination.dart';
import '../../data/models/guide.dart';
import '../../data/models/message.dart';
import '../../data/models/trip.dart';
import '../../data/models/trip_blog.dart';
import '../../features/auth/auth_gate.dart';
import '../../features/blogs/blog_read_screen.dart';
import '../../features/blogs/blogs_feed_screen.dart';
import '../../features/blogs/write_blog_screen.dart';
import '../../features/auth/sign_in_screen.dart';
import '../../features/auth/sign_up_screen.dart';
import '../../features/destinations/destination_detail_screen.dart';
import '../../features/experiences/experiences_screen.dart';
import '../../features/guides/guide_dashboard_screen.dart';
import '../../features/guides/guide_profile_screen.dart';
import '../../features/guides/guides_screen.dart';
import '../../features/home/main_shell.dart';
import '../../features/itinerary/itinerary_screen.dart';
import '../../features/messages/chat_screen.dart';
import '../../features/messages/messages_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/reviews/review_screen.dart';
import '../../features/routes/routes_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/safety/emergency_screen.dart';
import '../../features/safety/safety_center_screen.dart';
import '../../features/safety/trusted_contacts_screen.dart';
import '../../features/stays/stays_screen.dart';
import '../../features/trip_planner/trip_planner_screen.dart';
import '../../features/trip_planner/trip_result_screen.dart';
import '../../features/trip_tracking/trip_tracking_screen.dart';

/// Central route registry.
class AppRoutes {
  static const splash = '/';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const onboarding = '/onboarding';

  // Traveler bottom-nav tabs
  static const home = '/home';
  static const trips = '/trips';
  static const guidesTab = '/guides';
  static const safetyTab = '/safety';
  static const profile = '/profile';

  // Guide-only landing
  static const guideDashboard = '/guide-home';

  // Detail pages
  static const planner = '/plan';
  static const tripResult = '/trip-result';
  static const routes = '/routes';
  static const itinerary = '/itinerary';
  static const guideDetail = '/guide';
  static const destination = '/destination';
  static const stays = '/stays';
  static const experiences = '/experiences';
  static const safetyCenter = '/safety-center';
  static const emergency = '/emergency';
  static const tracking = '/tracking';
  static const review = '/review';
  static const settings = '/settings';
  static const trustedContacts = '/trusted-contacts';
  static const messages = '/messages';
  static const chat = '/chat';
  static const blogs = '/blogs';
  static const writeBlog = '/blog/write';
  static const blogRead = '/blog/read';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const AuthGate(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (_, _) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (_, _) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.guideDashboard,
        builder: (_, _) => const GuideDashboardScreen(),
      ),
      // Stateful shell — each tab keeps its own Navigator stack + widget
      // state, so switching tabs is instant and doesn't rebuild from scratch.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const HomeTab(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.trips,
              builder: (_, _) => const TripsTab(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.guidesTab,
              builder: (_, _) => const GuidesScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.safetyTab,
              builder: (_, _) => const SafetyCenterScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: AppRoutes.planner,
        builder: (_, _) => const TripPlannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.tripResult,
        builder: (_, state) {
          final trip = state.extra as Trip;
          return TripResultScreen(trip: trip);
        },
      ),
      GoRoute(
        path: AppRoutes.routes,
        builder: (_, state) {
          final trip = state.extra as Trip;
          return RoutesScreen(trip: trip);
        },
      ),
      GoRoute(
        path: AppRoutes.itinerary,
        builder: (_, state) {
          final trip = state.extra as Trip;
          return ItineraryScreen(trip: trip);
        },
      ),
      GoRoute(
        path: AppRoutes.guideDetail,
        builder: (_, state) {
          final guide = state.extra as LocalGuide;
          return GuideProfileScreen(guide: guide);
        },
      ),
      GoRoute(
        path: AppRoutes.destination,
        builder: (_, state) {
          final dest = state.extra as Destination;
          return DestinationDetailScreen(destination: dest);
        },
      ),
      GoRoute(
        path: AppRoutes.stays,
        builder: (_, _) => const StaysScreen(),
      ),
      GoRoute(
        path: AppRoutes.experiences,
        builder: (_, _) => const ExperiencesScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergency,
        builder: (_, _) => const EmergencyScreen(),
      ),
      GoRoute(
        path: AppRoutes.tracking,
        builder: (_, state) {
          final trip = state.extra as Trip;
          return TripTrackingScreen(trip: trip);
        },
      ),
      GoRoute(
        path: AppRoutes.review,
        builder: (_, state) {
          final trip = state.extra as Trip;
          return ReviewScreen(trip: trip);
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.trustedContacts,
        builder: (_, _) => const TrustedContactsScreen(),
      ),
      GoRoute(
        path: AppRoutes.messages,
        builder: (_, _) => const MessagesScreen(),
      ),
      GoRoute(
        path: AppRoutes.chat,
        builder: (_, state) {
          final convo = state.extra as Conversation;
          return ChatScreen(conversation: convo);
        },
      ),
      GoRoute(
        path: AppRoutes.blogs,
        builder: (_, _) => const BlogsFeedScreen(),
      ),
      GoRoute(
        path: AppRoutes.writeBlog,
        builder: (_, state) {
          final trip = state.extra as Trip;
          return WriteBlogScreen(trip: trip);
        },
      ),
      GoRoute(
        path: AppRoutes.blogRead,
        builder: (_, state) {
          final blog = state.extra as TripBlog;
          return BlogReadScreen(blog: blog);
        },
      ),
    ],
  );
});

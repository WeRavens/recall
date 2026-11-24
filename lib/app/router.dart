import 'package:go_router/go_router.dart';
import 'package:recall/app/main_navigation_shell.dart';
import 'package:recall/features/dashboard/presentation/dashboard_screen.dart';
import 'package:recall/features/decks/presentation/deck_detail_screen.dart';
import 'package:recall/features/decks/presentation/library_screen.dart';
import 'package:recall/features/inbox/presentation/inbox_screen.dart';
import 'package:recall/features/league/presentation/league_exam_screen.dart';
import 'package:recall/features/league/presentation/league_screen.dart';
import 'package:recall/features/onboarding/presentation/onboarding_screen.dart';
import 'package:recall/features/profile/presentation/profile_screen.dart';
import 'package:recall/features/settings/presentation/settings_screen.dart';
import 'package:recall/features/statistics/presentation/statistics_screen.dart';
import 'package:recall/features/study/presentation/study_session_screen.dart';
import 'package:recall/features/flashcards/presentation/global_card_browser_screen.dart';
import 'package:recall/features/flashcards/presentation/smart_generator_screen.dart';

GoRouter createRouter({required bool isOnboardingDone}) {
  return GoRouter(
    initialLocation: isOnboardingDone ? '/home' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute(
        branches: [
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/league',
                builder: (context, state) => const LeagueScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/statistics',
                builder: (context, state) => const StatisticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
        navigatorContainerBuilder: (context, navigationShell, children) {
          return MainNavigationShell(
            navigationShell: navigationShell,
            children: children,
          );
        },
        builder: (context, state, navigationShell) {
          return navigationShell;
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/inbox',
        builder: (context, state) => const InboxScreen(),
      ),
      GoRoute(
        path: '/league-exam',
        builder: (context, state) {
          final isPreview = state.uri.queryParameters['preview'] == 'true';
          return LeagueExamScreen(isPreviewMode: isPreview);
        },
      ),
      GoRoute(
        path: '/deck/:id',
        builder: (context, state) {
          final deckId = state.pathParameters['id']!;
          final highlightCardId = state.uri.queryParameters['highlightCardId'];
          final highlightSubDeckId =
              state.uri.queryParameters['highlightSubDeckId'];
          return DeckDetailScreen(
            deckId: deckId,
            highlightCardId: highlightCardId,
            highlightSubDeckId: highlightSubDeckId,
          );
        },
      ),
      GoRoute(
        path: '/study',
        builder: (context, state) {
          final deckId = state.uri.queryParameters['deckId'];
          final groupName = state.uri.queryParameters['group'];
          final isCram = state.uri.queryParameters['cram'] == 'true';
          return StudySessionScreen(
            deckId: deckId,
            groupName: groupName,
            isCramMode: isCram,
          );
        },
      ),
      GoRoute(
        path: '/generate',
        builder: (context, state) {
          final deckId = state.uri.queryParameters['deckId'];
          return SmartGeneratorScreen(initialDeckId: deckId);
        },
      ),
      GoRoute(
        path: '/cards-browser',
        builder: (context, state) => const GlobalCardBrowserScreen(),
      ),
    ],
  );
}

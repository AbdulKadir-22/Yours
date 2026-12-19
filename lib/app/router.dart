import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/theme/app_spacing.dart';
import '../core/widgets/floating_nav_bar.dart';
import '../features/about/presentation/screens/about_screen.dart';
import '../features/about/presentation/screens/developer_info_screen.dart';
import '../features/about/presentation/screens/privacy_policy_screen.dart';
import '../features/backup/presentation/screens/backup_screen.dart';
import '../features/characters/presentation/screens/character_detail_screen.dart';
import '../features/characters/presentation/screens/characters_screen.dart';
import '../features/entries/presentation/screens/entry_detail_screen.dart';
import '../features/entries/presentation/screens/new_entry_screen.dart';
import '../features/gallery/presentation/screens/images_gallery_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/lock/presentation/providers/lock_controller.dart';
import '../features/lock/presentation/screens/lock_screen.dart';
import '../features/lock/presentation/screens/pin_setup_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/profile/presentation/providers/profile_provider.dart';
import '../features/search/presentation/screens/search_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/tasks/presentation/screens/task_detail_screen.dart';
import '../features/tasks/presentation/screens/tasks_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(profileProvider, (_, __) => notifyListeners());
    ref.listen(lockControllerProvider, (_, __) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final profileState = ref.read(profileProvider);
      final lockState = ref.read(lockControllerProvider);

      if (profileState.isLoading) return null;

      final hasProfile = profileState.valueOrNull != null;
      final location = state.matchedLocation;
      final isOnboarding = location == '/onboarding';

      // Priority 1: Onboarding
      if (!hasProfile && !isOnboarding) {
        return '/onboarding';
      }
      if (hasProfile && isOnboarding) {
        return '/home';
      }

      // Priority 2: App Lock
      if (lockState.isLocked && location != '/lock') {
        Future.microtask(() {
          ref.read(lockControllerProvider.notifier).setRedirectLocation(
                state.uri.toString(),
              );
        });
        return '/lock';
      }
      if (!lockState.isLocked && location == '/lock') {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/lock',
        builder: (context, state) => const LockScreen(),
      ),
      GoRoute(
        path: '/lock/setup',
        builder: (context, state) {
          final modeStr = state.uri.queryParameters['mode'];
          final mode = switch (modeStr) {
            'change' => PinFlowMode.change,
            'disable' => PinFlowMode.disable,
            _ => PinFlowMode.setup,
          };
          return PinSetupScreen(mode: mode);
        },
      ),
      ShellRoute(
        builder: (context, state, child) {
          final location = state.matchedLocation;
          var currentIndex = 0;
          if (location.startsWith('/characters')) {
            currentIndex = 1;
          } else if (location.startsWith('/tasks')) {
            currentIndex = 2;
          }

          return Stack(
            children: [
              child,
              Positioned(
                left: AppSpacing.screenPadding,
                right: AppSpacing.screenPadding,
                bottom: AppSpacing.md,
                child: SafeArea(
                  top: false,
                  child: FloatingNavBar(
                    currentIndex: currentIndex,
                    onTap: (index) {
                      switch (index) {
                        case 0:
                          context.go('/home');
                        case 1:
                          context.go('/characters');
                        case 2:
                          context.go('/tasks');
                      }
                    },
                  ),
                ),
              ),
            ],
          );
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/characters',
            builder: (context, state) => const CharactersScreen(),
          ),
          GoRoute(
            path: '/tasks',
            builder: (context, state) => const TasksScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return TaskDetailScreen(taskId: id);
        },
      ),
      GoRoute(
        path: '/entries/new',
        builder: (context, state) => NewEntryScreen(
          editingEntryId: state.uri.queryParameters['editId'],
        ),
      ),
      GoRoute(
        path: '/entries/:id',
        builder: (context, state) => EntryDetailScreen(
          entryId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/characters/:id',
        builder: (context, state) => CharacterDetailScreen(
          characterId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/gallery',
        builder: (context, state) => const ImagesGalleryScreen(),
      ),
      GoRoute(
        path: '/backup',
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/developer',
        builder: (context, state) => const DeveloperInfoScreen(),
      ),
    ],
  );
});

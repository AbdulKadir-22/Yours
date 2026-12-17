import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../features/lock/presentation/providers/lock_controller.dart';
import 'router.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

/// Root application widget configured with [MaterialApp.router], [AppTheme.dark],
/// and a privacy overlay when the app is inactive in the app switcher.
class JournalApp extends ConsumerWidget {
  const JournalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final showPrivacyOverlay =
        ref.watch(lockControllerProvider).isPrivacyOverlayVisible;

    return MaterialApp.router(
      title: 'Journal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            if (child != null) child,
            if (showPrivacyOverlay)
              const Positioned.fill(
                child: ColoredBox(
                  color: AppColors.background,
                  child: Center(
                    child: Icon(
                      LucideIcons.lock,
                      size: 40,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

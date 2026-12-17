import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/settings_tile.dart';
import '../../../lock/presentation/providers/lock_controller.dart';
import '../../../profile/domain/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/profile_edit_sheet.dart';

/// Settings screen with profile card, data links, app lock toggle, and about info.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _openEditProfile(BuildContext context, UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProfileEditSheet(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final appLockAsync = ref.watch(appLockProvider);
    final packageInfoAsync = ref.watch(packageInfoProvider);

    return AppScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 104),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Settings', style: theme.textTheme.displayLarge),
                AvatarImage(
                  imagePath: profile?.avatarPath,
                  size: 44,
                  semanticLabel: 'Profile avatar',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        AvatarImage(
                          imagePath: profile?.avatarPath,
                          size: 56,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile?.name ?? 'Journal User',
                                style: theme.textTheme.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Local device profile',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SettingsTile(
                    icon: LucideIcons.userCog,
                    label: 'Edit profile',
                    onTap: profile != null
                        ? () => _openEditProfile(context, profile)
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: LucideIcons.image,
                    label: 'Uploaded images',
                    onTap: () => context.push('/gallery'),
                  ),
                  const Divider(height: 1),
                  SettingsTile(
                    icon: LucideIcons.arrowLeftRight,
                    label: 'Import / Export',
                    onTap: () => context.push('/backup'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: LucideIcons.lock,
                    label: 'App lock',
                    subtitle: '8-digit PIN required on launch',
                    showChevron: false,
                    trailing: Switch(
                      value: appLockAsync.valueOrNull ?? false,
                      onChanged: (value) {
                        context.push(
                          value ? '/lock/setup?mode=setup' : '/lock/setup?mode=disable',
                        );
                      },
                    ),
                    onTap: () {
                      final current = appLockAsync.valueOrNull ?? false;
                      context.push(
                        !current ? '/lock/setup?mode=setup' : '/lock/setup?mode=disable',
                      );
                    },
                  ),
                  if (appLockAsync.valueOrNull ?? false) ...[
                    const Divider(height: 1),
                    SettingsTile(
                      icon: LucideIcons.keyRound,
                      label: 'Change PIN',
                      onTap: () => context.push('/lock/setup?mode=change'),
                    ),
                    const Divider(height: 1),
                    SettingsTile(
                      icon: LucideIcons.fingerprint,
                      label: 'Use biometrics',
                      showChevron: false,
                      trailing: Switch(
                        value: ref.watch(biometricsEnabledProvider).valueOrNull ?? false,
                        onChanged: (v) =>
                            ref.read(biometricsEnabledProvider.notifier).toggle(v),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: LucideIcons.shieldCheck,
                    label: 'Privacy policy',
                    onTap: () => context.push('/privacy'),
                  ),
                  const Divider(height: 1),
                  SettingsTile(
                    icon: LucideIcons.info,
                    label: 'Developer information',
                    onTap: () => context.push('/developer'),
                  ),
                  const Divider(height: 1),
                  SettingsTile(
                    icon: LucideIcons.tag,
                    label: 'Build & version',
                    onTap: () => context.push('/about'),
                    trailing: Text(
                      packageInfoAsync.when(
                        data: (info) => '${info.version} (${info.buildNumber})',
                        loading: () => '...',
                        error: (_, __) => '1.0.0',
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

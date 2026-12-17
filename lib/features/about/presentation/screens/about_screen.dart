import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/settings_tile.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final packageInfo = ref.watch(packageInfoProvider).valueOrNull;

    return AppScaffold(
      header: const AppHeader(title: 'About'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(LucideIcons.bookOpen, size: 32),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Journal', style: theme.textTheme.displayLarge),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              packageInfo != null
                  ? 'Version ${packageInfo.version} (${packageInfo.buildNumber})'
                  : 'Version 1.0.0',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            const InfoCard(
              children: [
                InfoRow(label: 'Storage', value: 'On-device only'),
                InfoRow(label: 'Data collection', value: 'None'),
              ],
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
                    icon: LucideIcons.user,
                    label: 'Developer information',
                    onTap: () => context.push('/developer'),
                  ),
                  const Divider(height: 1),
                  SettingsTile(
                    icon: LucideIcons.fileText,
                    label: 'Open source licenses',
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Journal',
                      applicationVersion: packageInfo?.version ?? '1.0.0',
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


import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/settings_tile.dart';

class DeveloperInfoScreen extends StatelessWidget {
  const DeveloperInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      header: const AppHeader(title: 'Developer info'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.md),
            const AvatarImage(size: 80, semanticLabel: 'Developer avatar'),
            const SizedBox(height: AppSpacing.md),
            Text('Abdulkadir Shaikh', style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Crafting calm, private-first tools for personal reflection.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: LucideIcons.mail,
                    label: 'Contact',
                    subtitle: 'contact@abdulkadir.in',
                    showChevron: false,
                  ),
                  Divider(height: 1),
                  SettingsTile(
                    icon: LucideIcons.globe,
                    label: 'Website',
                    subtitle: 'https://abdulkadir.in',
                    showChevron: false,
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


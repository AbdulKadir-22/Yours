import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'app_card.dart';
import 'avatar_image.dart';

/// Grid card representing a character in the Characters list.
class CharacterCard extends StatelessWidget {
  const CharacterCard({
    super.key,
    required this.name,
    required this.relation,
    required this.entryCount,
    this.photoPath,
    this.onTap,
  });

  final String name;
  final String relation;
  final int entryCount;
  final String? photoPath;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entryLabel = entryCount == 1 ? '1 entry' : '$entryCount entries';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AvatarImage(
            imagePath: photoPath,
            size: 64,
            semanticLabel: '$name avatar',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            name,
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            relation,
            style: theme.textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            entryLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}


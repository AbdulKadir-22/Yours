import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'avatar_image.dart';

/// Small pill displaying a character's mini avatar and @name.
class CharacterChip extends StatelessWidget {
  const CharacterChip({
    super.key,
    required this.name,
    this.avatarPath,
    this.onTap,
    this.prefixAt = true,
  });

  final String name;
  final String? avatarPath;
  final VoidCallback? onTap;
  final bool prefixAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(AppSpacing.pillRadius);

    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: scheme.outline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (avatarPath != null && avatarPath!.isNotEmpty) ...[
                AvatarImage(imagePath: avatarPath, size: 18),
                const SizedBox(width: AppSpacing.xxs),
              ],
              Text(
                prefixAt ? '@$name' : name,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


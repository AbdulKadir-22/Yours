import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../app/theme/app_spacing.dart';
import 'app_card.dart';
import 'character_chip.dart';

/// Card representing a journal entry in a list.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.dateLabel,
    required this.title,
    required this.bodyPreview,
    this.characterNames = const [],
    this.imageCount = 0,
    this.compact = false,
    this.onTap,
  });

  final String dateLabel;
  final String title;
  final String bodyPreview;
  final List<String> characterNames;
  final int imageCount;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateLabel,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!compact && imageCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    border: Border.all(color: scheme.outline, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.image,
                        size: 12,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$imageCount',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title,
            style: theme.textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (bodyPreview.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              bodyPreview,
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (!compact && characterNames.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: characterNames
                  .map((name) => CharacterChip(name: name))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}


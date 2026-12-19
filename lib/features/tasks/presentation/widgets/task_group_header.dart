import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

class TaskGroupHeader extends StatelessWidget {
  const TaskGroupHeader({
    super.key,
    required this.title,
    required this.count,
    this.isDanger = false,
    this.collapsible = false,
    this.isCollapsed = false,
    this.onToggleCollapse,
    this.trailingAction,
  });

  final String title;
  final int count;
  final bool isDanger;
  final bool collapsible;
  final bool isCollapsed;
  final VoidCallback? onToggleCollapse;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDanger ? AppColors.danger : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: collapsible ? onToggleCollapse : null,
            borderRadius: BorderRadius.circular(AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$title · $count',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (collapsible) ...[
                  const SizedBox(width: 4),
                  Icon(
                    isCollapsed
                        ? LucideIcons.chevronRight
                        : LucideIcons.chevronDown,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ],
              ],
            ),
          ),
          if (trailingAction != null) trailingAction!,
        ],
      ),
    );
  }
}


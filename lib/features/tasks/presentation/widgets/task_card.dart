import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/task.dart';
import '../../domain/utils/task_date_utils.dart';

Color priorityColor(TaskPriority priority) {
  return switch (priority) {
    TaskPriority.low => AppColors.priorityLow,
    TaskPriority.medium => AppColors.priorityMedium,
    TaskPriority.high => AppColors.priorityHigh,
    TaskPriority.urgent => AppColors.priorityUrgent,
  };
}

/// Task row card built on [AppCard] with priority edge marker, animated checkbox,
/// title, and metadata row (time, subtask count, linked character count, repeat).
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onToggleComplete,
    required this.onTap,
    this.onLongPress,
    this.isOverdue = false,
  });

  final Task task;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDone = task.isCompleted;
    final pColor = priorityColor(task.priority);

    final metaParts = <Widget>[];
    if (task.deadline != null && task.deadlineHasTime) {
      metaParts.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.clock,
              size: 12,
              color: isOverdue ? AppColors.danger : AppColors.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              isOverdue
                  ? DateFormat('d MMM, h:mm a').format(task.deadline!)
                  : DateFormat('h:mm a').format(task.deadline!),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isOverdue ? AppColors.danger : AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    } else if (isOverdue && task.deadline != null) {
      metaParts.add(
        Text(
          DateFormat('d MMM').format(task.deadline!),
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.danger),
        ),
      );
    }

    if (task.subtasks.isNotEmpty) {
      final doneCount = task.subtasks.where((s) => s.isDone).length;
      metaParts.add(
        Text(
          '$doneCount/${task.subtasks.length}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textMuted,
          ),
        ),
      );
    }

    if (task.characterIds.isNotEmpty) {
      metaParts.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            '${task.characterIds.length} linked',
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    if (task.repeatRule.isRepeating) {
      metaParts.add(
        const Icon(
          LucideIcons.repeat,
          size: 12,
          color: AppColors.textMuted,
        ),
      );
    }

    return AppCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: InkWell(
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Thin priority marker on the left edge
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: isDone ? AppColors.textMuted : pColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(AppSpacing.cardRadius),
                    bottomLeft: Radius.circular(AppSpacing.cardRadius),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        checked: isDone,
                        label: isDone
                            ? 'Mark ${task.title} incomplete'
                            : 'Mark ${task.title} complete',
                        child: InkWell(
                          onTap: onToggleComplete,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.pillRadius),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDone
                                      ? AppColors.primaryButton
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isDone
                                        ? AppColors.primaryButton
                                        : AppColors.border,
                                    width: 1.5,
                                  ),
                                ),
                                child: isDone
                                    ? const Icon(
                                        LucideIcons.check,
                                        size: 14,
                                        color: AppColors.primaryButtonText,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              task.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: isDone
                                    ? AppColors.textMuted
                                    : AppColors.textPrimary,
                                decoration: isDone
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                            if (metaParts.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: metaParts,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (isOverdue && !isDone)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: AppSpacing.xs),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.danger,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


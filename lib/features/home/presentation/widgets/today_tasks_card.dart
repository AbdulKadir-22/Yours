import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../tasks/domain/entities/task.dart';
import 'today_task_row.dart';

/// Single card displaying up to 3 top tasks for today, or an empty state.
class TodayTasksCard extends StatelessWidget {
  const TodayTasksCard({
    super.key,
    required this.tasks,
    required this.onToggleComplete,
    required this.onTaskTap,
    required this.onAddTaskTap,
  });

  final List<Task> tasks;
  final ValueChanged<Task> onToggleComplete;
  final ValueChanged<Task> onTaskTap;
  final VoidCallback onAddTaskTap;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Nothing planned today.',
              style: AppTextStyles.bodySecondary,
            ),
            TextButton(
              onPressed: onAddTaskTap,
              child: Text(
                'Add task',
                style: AppTextStyles.label,
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.border,
              ),
            TodayTaskRow(
              task: tasks[i],
              onToggleComplete: () => onToggleComplete(tasks[i]),
              onTap: () => onTaskTap(tasks[i]),
            ),
          ],
        ],
      ),
    );
  }
}


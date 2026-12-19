import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../tasks/domain/entities/task.dart';

/// Compact task row used inside [TodayTasksCard].
class TodayTaskRow extends StatelessWidget {
  const TodayTaskRow({
    super.key,
    required this.task,
    required this.onToggleComplete,
    required this.onTap,
  });

  final Task task;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;

  Color _priorityColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.urgent => AppColors.priorityUrgent,
      TaskPriority.high => AppColors.priorityHigh,
      TaskPriority.medium => AppColors.priorityMedium,
      TaskPriority.low => AppColors.priorityLow,
    };
  }

  String _timeLabel() {
    if (task.deadline == null || !task.deadlineHasTime) {
      return 'Anytime';
    }
    return formatCompactTime(task.deadline!);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: "Mark '${task.title}' as done",
              child: InkWell(
                onTap: onToggleComplete,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.textMuted,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                task.title,
                style: AppTextStyles.body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              _timeLabel(),
              style: AppTextStyles.caption,
            ),
            const SizedBox(width: AppSpacing.xs),
            Semantics(
              label: '${task.priority.label} priority',
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _priorityColor(task.priority),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}


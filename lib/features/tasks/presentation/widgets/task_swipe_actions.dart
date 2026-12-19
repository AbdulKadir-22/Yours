import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';

class TaskSwipeActions extends StatelessWidget {
  const TaskSwipeActions({
    super.key,
    required this.taskId,
    required this.isCompleted,
    required this.onComplete,
    required this.onReschedule,
    required this.onDelete,
    required this.child,
  });

  final String taskId;
  final bool isCompleted;
  final VoidCallback onComplete;
  final VoidCallback onReschedule;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Slidable(
      key: ValueKey('slidable_$taskId'),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.28,
        children: [
          SlidableAction(
            onPressed: (_) {
              HapticFeedback.mediumImpact();
              onComplete();
            },
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.primaryButtonText,
            icon: LucideIcons.check,
            label: isCompleted ? 'Undo' : 'Done',
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.5,
        children: [
          SlidableAction(
            onPressed: (_) {
              HapticFeedback.lightImpact();
              onReschedule();
            },
            backgroundColor: AppColors.surfaceRaised,
            foregroundColor: AppColors.textPrimary,
            icon: LucideIcons.calendar,
            label: 'Move',
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          ),
          SlidableAction(
            onPressed: (_) {
              HapticFeedback.heavyImpact();
              onDelete();
            },
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.textPrimary,
            icon: LucideIcons.trash2,
            label: 'Delete',
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          ),
        ],
      ),
      child: child,
    );
  }
}


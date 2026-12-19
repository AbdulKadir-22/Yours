import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/glow_container.dart';
import '../../domain/entities/task.dart';
import '../../domain/utils/task_date_utils.dart';

/// 7-day interactive week strip with month header, chevrons, task dots,
/// and an "Anytime" chip for undated tasks.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.weekStart,
    required this.selectedDate,
    required this.summaries,
    required this.onSelectDate,
    required this.onPreviousWeek,
    required this.onNextWeek,
  });

  final DateTime weekStart;
  final DateTime? selectedDate;
  final List<TaskDaySummary> summaries;
  final ValueChanged<DateTime?> onSelectDate;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = TaskDateUtils.dateOnly(DateTime.now());
    final monthLabel = DateFormat('MMMM yyyy').format(weekStart);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final summaryByDate = <DateTime, TaskDaySummary>{
      for (final s in summaries) TaskDateUtils.dateOnly(s.date): s,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              monthLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onPreviousWeek,
                  icon: const Icon(LucideIcons.chevronLeft, size: 18),
                  color: AppColors.textSecondary,
                  tooltip: 'Previous week',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
                IconButton(
                  onPressed: onNextWeek,
                  icon: const Icon(LucideIcons.chevronRight, size: 18),
                  color: AppColors.textSecondary,
                  tooltip: 'Next week',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            // Anytime chip
            Semantics(
              button: true,
              selected: selectedDate == null,
              label: 'Anytime tasks',
              child: InkWell(
                onTap: () => onSelectDate(null),
                borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedDate == null
                        ? AppColors.primaryButton
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    border: Border.all(
                      color: selectedDate == null
                          ? AppColors.primaryButton
                          : AppColors.border,
                    ),
                  ),
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: Text(
                      'Anytime',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: selectedDate == null
                            ? AppColors.primaryButtonText
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (index) {
                  final day = DateTime(
                    weekStart.year,
                    weekStart.month,
                    weekStart.day + index,
                  );
                  final isSelected = selectedDate != null &&
                      TaskDateUtils.isSameDay(day, selectedDate!);
                  final isToday = TaskDateUtils.isSameDay(day, today);
                  final hasTasks = summaryByDate[day]?.hasTasks ?? false;
                  final weekdayLetter = DateFormat('E').format(day).substring(0, 1);

                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: DateFormat('EEEE, MMMM d').format(day),
                      child: GestureDetector(
                        onTap: () => onSelectDate(day),
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: GlowContainer(
                            enabled: isSelected,
                            blurRadius: 18,
                            opacity: 0.32,
                            borderRadius: AppSpacing.pillRadius,
                            child: AnimatedContainer(
                              duration: disableAnimations
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              width: 40,
                              height: 68,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryButton
                                    : Colors.transparent,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.pillRadius),
                                border: !isSelected && isToday
                                    ? Border.all(
                                        color: AppColors.border,
                                        width: 1.5,
                                      )
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    weekdayLetter,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: isSelected
                                          ? AppColors.primaryButtonText
                                          : AppColors.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    '${day.day}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: isSelected
                                          ? AppColors.primaryButtonText
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: hasTasks
                                          ? (isSelected
                                              ? AppColors.primaryButtonText
                                              : AppColors.textPrimary)
                                          : Colors.transparent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ],
    );
  }
}


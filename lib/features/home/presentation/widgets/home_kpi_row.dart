import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/kpi_card.dart';
import '../../domain/home_stats.dart';

/// Three equal-width KPI cards: Entries, Tasks today, and People.
class HomeKpiRow extends StatelessWidget {
  const HomeKpiRow({
    super.key,
    required this.stats,
    required this.onTasksTap,
    required this.onPeopleTap,
  });

  final HomeStats stats;
  final VoidCallback onTasksTap;
  final VoidCallback onPeopleTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            label: '${stats.totalEntries} Entries',
            child: ExcludeSemantics(
              child: KpiCard(
                label: 'Entries',
                value: '${stats.totalEntries}',
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Semantics(
            button: true,
            label: stats.hasOverdue
                ? '${stats.tasksToday} Tasks today, ${stats.overdueCount} overdue'
                : '${stats.tasksToday} Tasks today',
            child: ExcludeSemantics(
              child: KpiCard(
                label: 'Tasks today',
                value: '${stats.tasksToday}',
                caption: stats.hasOverdue ? '${stats.overdueCount} overdue' : null,
                captionColor: AppColors.danger,
                onTap: onTasksTap,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Semantics(
            button: true,
            label: '${stats.characterCount} People',
            child: ExcludeSemantics(
              child: KpiCard(
                label: 'Characters',
                value: '${stats.characterCount}',
                onTap: onPeopleTap,
              ),
            ),
          ),
        ),
      ],
    );
  }
}


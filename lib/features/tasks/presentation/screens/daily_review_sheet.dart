import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/task.dart';
import '../../domain/utils/task_date_utils.dart';
import '../providers/task_providers.dart';

class DailyReviewSheet extends ConsumerStatefulWidget {
  const DailyReviewSheet({super.key, required this.candidates});

  final List<Task> candidates;

  static Future<void> show(
    BuildContext context,
    List<Task> candidates,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DailyReviewSheet(candidates: candidates),
    );
  }

  @override
  ConsumerState<DailyReviewSheet> createState() => _DailyReviewSheetState();
}

class _DailyReviewSheetState extends ConsumerState<DailyReviewSheet> {
  late final Set<String> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.candidates.map((t) => t.id).toSet();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tomorrow = TaskDateUtils.dateOnly(
      DateTime.now().add(const Duration(days: 1)),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Move unfinished tasks to tomorrow',
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (widget.candidates.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  'All tasks for today are complete.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.candidates.length,
                  itemBuilder: (context, index) {
                    final task = widget.candidates[index];
                    final checked = _selectedIds.contains(task.id);
                    return CheckboxListTile(
                      value: checked,
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _selectedIds.add(task.id);
                          } else {
                            _selectedIds.remove(task.id);
                          }
                        });
                      },
                      title: Text(
                        task.title,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    );
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            if (widget.candidates.isNotEmpty)
              PrimaryButton(
                label: 'Move ${_selectedIds.length} to tomorrow',
                onPressed: () async {
                  final reschedule = ref.read(rescheduleTaskUseCaseProvider);
                  for (final task in widget.candidates) {
                    if (_selectedIds.contains(task.id)) {
                      await reschedule.call(
                        task,
                        newDeadline: tomorrow,
                        hasTime: false,
                      );
                    }
                  }
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: OutlinedPillButton(
                label: "Write today's entry",
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/entries/new');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}


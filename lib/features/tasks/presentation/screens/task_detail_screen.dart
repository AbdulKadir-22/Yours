import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/character_chip.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../domain/utils/task_date_utils.dart';
import '../providers/task_providers.dart';
import '../widgets/subtask_list.dart';
import '../widgets/task_card.dart';
import 'deadline_picker_sheet.dart';
import 'task_editor_sheet.dart';

class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final taskAsync = ref.watch(taskDetailProvider(taskId));

    return AppScaffold(
      body: taskAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const EmptyState(
          icon: LucideIcons.alertCircle,
          message: 'Could not load task',
        ),
        data: (task) {
          if (task == null) {
            return const EmptyState(
              icon: LucideIcons.checkSquare,
              message: 'Task not found',
            );
          }

          final isOverdue = TaskDateUtils.isOverdue(task, DateTime.now());
          final doneSubtasks = task.subtasks.where((s) => s.isDone).length;

          return SafeArea(
            child: Column(
              children: [
                AppHeader(
                  title: 'Task',
                  onBack: () => context.pop(),
                  trailing: [
                    RoundIconButton(
                      icon: LucideIcons.pencil,
                      semanticLabel: 'Edit task',
                      onPressed: () => TaskEditorSheet.show(
                        context,
                        existingTask: task,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    RoundIconButton(
                      icon: LucideIcons.trash2,
                      semanticLabel: 'Delete task',
                      onPressed: () async {
                        final ok = await ConfirmDialog.show(
                          context,
                          title: 'Delete task?',
                          message: 'This action cannot be undone.',
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                        if (ok == true) {
                          await ref
                              .read(deleteTaskUseCaseProvider)
                              .call(task.id);
                          if (context.mounted) context.pop();
                        }
                      },
                    ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceRaised,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.pillRadius,
                                ),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: priorityColor(task.priority),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    task.priority.label,
                                    style: theme.textTheme.labelMedium,
                                  ),
                                ],
                              ),
                            ),
                            if (task.deadline != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceRaised,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.pillRadius,
                                  ),
                                  border: Border.all(
                                    color: isOverdue
                                        ? AppColors.danger
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  task.deadlineHasTime
                                      ? DateFormat('d MMM · h:mm a')
                                          .format(task.deadline!)
                                      : DateFormat('d MMM yyyy')
                                          .format(task.deadline!),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: isOverdue
                                        ? AppColors.danger
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          task.title,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (task.notes.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            task.notes,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        if (task.subtasks.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Subtasks',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$doneSubtasks/${task.subtasks.length}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        SubtaskProgressRing(
                                          done: doneSubtasks,
                                          total: task.subtasks.length,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                SubtaskList(
                                  subtasks: task.subtasks,
                                  onToggle: (sub) {
                                    ref
                                        .read(taskRepositoryProvider)
                                        .toggleSubtask(sub.id);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        InfoCard(
                          children: [
                            InfoRow(
                              label: 'Deadline',
                              value: task.deadline != null
                                  ? (task.deadlineHasTime
                                      ? DateFormat('d MMM yyyy · h:mm a')
                                          .format(task.deadline!)
                                      : DateFormat('d MMM yyyy')
                                          .format(task.deadline!))
                                  : 'None',
                            ),
                            InfoRow(
                              label: 'Reminder',
                              value: task.reminderOffsetMinutes == null
                                  ? 'None'
                                  : (task.reminderOffsetMinutes == 0
                                      ? 'At time'
                                      : '${task.reminderOffsetMinutes} min before'),
                            ),
                            InfoRow(
                              label: 'Repeat',
                              value: task.repeatRule.type.label,
                            ),
                            InfoRow(
                              label: 'Created',
                              value: DateFormat('MMM d, yyyy')
                                  .format(task.createdAt),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (task.characterIds.isNotEmpty ||
                            task.linkedEntryId != null) ...[
                          Text(
                            'Linked',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              ...task.characterIds.map((charId) {
                                final chars = ref
                                        .watch(charactersProvider)
                                        .valueOrNull ??
                                    const [];
                                final match = chars
                                    .where((c) => c.id == charId)
                                    .firstOrNull;
                                if (match == null) {
                                  return const SizedBox.shrink();
                                }
                                return CharacterChip(
                                  name: match.name,
                                  avatarPath: match.photoPath,
                                  onTap: () =>
                                      context.push('/characters/${match.id}'),
                                );
                              }),
                              if (task.linkedEntryId != null)
                                InkWell(
                                  onTap: () => context
                                      .push('/entries/${task.linkedEntryId}'),
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.pillRadius,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceRaised,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.pillRadius,
                                      ),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Journal entry',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          LucideIcons.chevronRight,
                                          size: 14,
                                          color: AppColors.textMuted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        PrimaryButton(
                          label: task.isCompleted
                              ? 'Mark as incomplete'
                              : 'Mark as done',
                          onPressed: () {
                            ref.read(completeTaskUseCaseProvider).call(
                                  task,
                                  idGenerator: () =>
                                      'task_${DateTime.now().microsecondsSinceEpoch}',
                                );
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Center(
                          child: OutlinedPillButton(
                            label: 'Reschedule',
                            onPressed: () async {
                              final result = await DeadlinePickerSheet.show(
                                context,
                                initialDate: task.deadline,
                                initialHasTime: task.deadlineHasTime,
                                initialRepeatRule: task.repeatRule,
                                initialReminderMinutes:
                                    task.reminderOffsetMinutes,
                                weekStartWeekday:
                                    ref.read(weekStartWeekdayProvider),
                              );
                              if (result != null) {
                                await ref
                                    .read(rescheduleTaskUseCaseProvider)
                                    .call(
                                      task,
                                      newDeadline: result.deadline,
                                      hasTime: result.hasTime,
                                    );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}


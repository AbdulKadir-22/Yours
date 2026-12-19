import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/glow_container.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/task.dart';
import '../../domain/utils/task_date_utils.dart';
import '../providers/task_providers.dart';
import '../widgets/task_card.dart';
import '../widgets/task_filter_chips.dart';
import '../widgets/task_group_header.dart';
import '../widgets/task_progress_bar.dart';
import '../widgets/task_swipe_actions.dart';
import '../widgets/week_strip.dart';
import 'deadline_picker_sheet.dart';
import 'task_editor_sheet.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  bool _doneCollapsed = false;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  List<Task> _applyFilter(List<Task> tasks, TaskFilter filter) {
    return switch (filter) {
      TaskFilter.all => tasks,
      TaskFilter.highPriority => tasks
          .where((t) =>
              t.priority == TaskPriority.high ||
              t.priority == TaskPriority.urgent)
          .toList(),
      TaskFilter.linked => tasks
          .where((t) => t.characterIds.isNotEmpty || t.linkedEntryId != null)
          .toList(),
      TaskFilter.repeating =>
        tasks.where((t) => t.repeatRule.isRepeating).toList(),
    };
  }

  Future<void> _toggleComplete(Task task) async {
    final wasCompleted = task.isCompleted;
    await ref.read(completeTaskUseCaseProvider).call(
          task,
          idGenerator: () => 'task_${DateTime.now().microsecondsSinceEpoch}',
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 96),
        content: Text(wasCompleted ? 'Task reopened' : 'Task completed'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            ref.read(taskRepositoryProvider).toggleComplete(
                  task.id,
                  completedAt: wasCompleted ? task.completedAt : null,
                );
          },
        ),
      ),
    );
  }

  Future<void> _deleteTask(Task task) async {
    await ref.read(deleteTaskUseCaseProvider).call(task.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 96),
        content: const Text('Task deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            ref.read(createTaskUseCaseProvider).call(task);
          },
        ),
      ),
    );
  }

  Future<void> _rescheduleTask(Task task) async {
    final result = await DeadlinePickerSheet.show(
      context,
      initialDate: task.deadline,
      initialHasTime: task.deadlineHasTime,
      initialRepeatRule: task.repeatRule,
      initialReminderMinutes: task.reminderOffsetMinutes,
      weekStartWeekday: ref.read(weekStartWeekdayProvider),
    );
    if (result != null) {
      await ref.read(rescheduleTaskUseCaseProvider).call(
            task,
            newDeadline: result.deadline,
            hasTime: result.hasTime,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedDate = ref.watch(selectedDateProvider);
    final weekStart = ref.watch(weekStartProvider);
    final summaries = ref.watch(weekSummariesProvider).valueOrNull ?? const [];
    final tasksAsync = ref.watch(tasksForSelectedDateProvider);
    final overdueAsync = ref.watch(overdueTasksProvider);
    final filter = ref.watch(taskFilterProvider);
    final isToday = selectedDate != null &&
        TaskDateUtils.isSameDay(selectedDate, DateTime.now());

    return AppScaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                'To-do',
                                style: theme.textTheme.displaySmall?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RoundIconButton(
                                icon: LucideIcons.calendar,
                                semanticLabel: 'Month view',
                                onPressed: () async {
                                  final result =
                                      await DeadlinePickerSheet.show(
                                    context,
                                    initialDate: selectedDate,
                                    weekStartWeekday:
                                        ref.read(weekStartWeekdayProvider),
                                  );
                                  if (result?.deadline != null) {
                                    ref
                                        .read(selectedDateProvider.notifier)
                                        .state = TaskDateUtils.dateOnly(
                                      result!.deadline!,
                                    );
                                  }
                                },
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              AvatarImage(
                                imagePath: ref
                                    .watch(profileProvider)
                                    .valueOrNull
                                    ?.avatarPath,
                                size: 48,
                                onTap: () => context.push('/settings'),
                                semanticLabel: 'Open settings',
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      WeekStrip(
                        weekStart: weekStart,
                        selectedDate: selectedDate,
                        summaries: summaries,
                        onSelectDate: (d) =>
                            ref.read(selectedDateProvider.notifier).state = d,
                        onPreviousWeek: () {
                          ref.read(weekStartProvider.notifier).state = DateTime(
                            weekStart.year,
                            weekStart.month,
                            weekStart.day - 7,
                          );
                        },
                        onNextWeek: () {
                          ref.read(weekStartProvider.notifier).state = DateTime(
                            weekStart.year,
                            weekStart.month,
                            weekStart.day + 7,
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TaskFilterChips(
                        selected: filter,
                        onSelected: (f) =>
                            ref.read(taskFilterProvider.notifier).state = f,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
              tasksAsync.when(
                loading: () => const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => const SliverFillRemaining(
                  child: EmptyState(
                    icon: LucideIcons.alertCircle,
                    message: 'Could not load tasks. Please try again.',
                  ),
                ),
                data: (dayTasks) {
                  final filtered = _applyFilter(dayTasks, filter);
                  final active = filtered.where((t) => !t.isCompleted).toList();
                  final done = filtered.where((t) => t.isCompleted).toList();
                  final overdue = isToday
                      ? _applyFilter(
                          overdueAsync.valueOrNull ?? const [],
                          filter,
                        )
                      : const <Task>[];

                  final totalForProgress = dayTasks.length;
                  final doneForProgress =
                      dayTasks.where((t) => t.isCompleted).length;

                  if (active.isEmpty && done.isEmpty && overdue.isEmpty) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: LucideIcons.checkSquare,
                        message:
                            'Nothing planned. Enjoy the day, or add a task with the + button.',
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.only(bottom: 140),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        if (totalForProgress > 0) ...[
                          TaskProgressBar(
                            done: doneForProgress,
                            total: totalForProgress,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        if (overdue.isNotEmpty) ...[
                          TaskGroupHeader(
                            title: 'Overdue',
                            count: overdue.length,
                            isDanger: true,
                          ),
                          ...overdue.map(
                            (t) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.xs),
                              child: TaskSwipeActions(
                                taskId: t.id,
                                isCompleted: t.isCompleted,
                                onComplete: () => _toggleComplete(t),
                                onReschedule: () => _rescheduleTask(t),
                                onDelete: () => _deleteTask(t),
                                child: TaskCard(
                                  task: t,
                                  isOverdue: true,
                                  onToggleComplete: () => _toggleComplete(t),
                                  onTap: () => context.push('/tasks/${t.id}'),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        if (active.isNotEmpty) ...[
                          TaskGroupHeader(
                            title: selectedDate == null
                                ? 'Anytime'
                                : (isToday ? 'Today' : 'Planned'),
                            count: active.length,
                          ),
                          ...active.map(
                            (t) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.xs),
                              child: TaskSwipeActions(
                                taskId: t.id,
                                isCompleted: t.isCompleted,
                                onComplete: () => _toggleComplete(t),
                                onReschedule: () => _rescheduleTask(t),
                                onDelete: () => _deleteTask(t),
                                child: TaskCard(
                                  task: t,
                                  onToggleComplete: () => _toggleComplete(t),
                                  onTap: () => context.push('/tasks/${t.id}'),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        if (done.isNotEmpty) ...[
                          TaskGroupHeader(
                            title: 'Done',
                            count: done.length,
                            collapsible: true,
                            isCollapsed: _doneCollapsed,
                            onToggleCollapse: () => setState(
                              () => _doneCollapsed = !_doneCollapsed,
                            ),
                            trailingAction: selectedDate != null
                                ? TextButton(
                                    onPressed: () async {
                                      final ok = await ConfirmDialog.show(
                                        context,
                                        title: 'Clear completed tasks?',
                                        message:
                                            'This will permanently remove completed tasks for this day.',
                                        confirmLabel: 'Clear',
                                        isDestructive: true,
                                      );
                                      if (ok == true) {
                                        await ref
                                            .read(taskRepositoryProvider)
                                            .clearCompletedForDate(
                                              selectedDate,
                                            );
                                      }
                                    },
                                    child: Text(
                                      'Clear completed',
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          if (!_doneCollapsed)
                            ...done.map(
                              (t) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs,
                                ),
                                child: TaskSwipeActions(
                                  taskId: t.id,
                                  isCompleted: t.isCompleted,
                                  onComplete: () => _toggleComplete(t),
                                  onReschedule: () => _rescheduleTask(t),
                                  onDelete: () => _deleteTask(t),
                                  child: TaskCard(
                                    task: t,
                                    onToggleComplete: () => _toggleComplete(t),
                                    onTap: () => context.push('/tasks/${t.id}'),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ]),
                    ),
                  );
                },
              ),
            ],
          ),
          // FAB above FloatingNavBar
          Positioned(
            right: 0,
            bottom: 96,
            child: Semantics(
              button: true,
              label: 'Add task',
              child: GlowContainer(
                blurRadius: 20,
                opacity: 0.35,
                borderRadius: AppSpacing.pillRadius,
                child: FloatingActionButton(
                  onPressed: () => TaskEditorSheet.show(context),
                  backgroundColor: AppColors.primaryButton,
                  foregroundColor: AppColors.primaryButtonText,
                  shape: const CircleBorder(),
                  child: const Icon(LucideIcons.plus, size: 24),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


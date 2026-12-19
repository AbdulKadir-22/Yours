import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/entry_card.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../../core/widgets/search_pill.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../entries/presentation/providers/entries_provider.dart';
import '../../../entries/presentation/widgets/mention_text_controller.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/presentation/providers/task_providers.dart';
import '../../../tasks/presentation/screens/task_editor_sheet.dart';
import '../providers/home_provider.dart';
import '../widgets/home_header.dart';
import '../widgets/home_kpi_row.dart';
import '../widgets/today_tasks_card.dart';

/// Home screen showing greeting, streak pill, search bar, 3 KPIs, today's tasks, and recent entries.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() => _now = DateTime.now());
    }
  }

  Future<void> _completeTask(Task task) async {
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

  void _showQuickCreateMenu() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.cardRadius),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(LucideIcons.bookOpen),
                title: const Text('New entry'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.push('/entries/new');
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.checkSquare),
                title: const Text('New task'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  TaskEditorSheet.show(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final vmAsync = ref.watch(homeViewModelProvider);
    final profile = profileAsync.valueOrNull;

    return AppScaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                HomeHeader(
                  userName: profile?.name ?? 'Journal',
                  streak: vmAsync.valueOrNull?.stats.streak ?? 0,
                  now: _now,
                  avatarPath: profile?.avatarPath,
                  onAvatarTap: () => context.go('/settings'),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: SearchPill(
                        hintText: 'Search entries, characters, tasks...',
                        onTap: () => context.push('/search'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    GestureDetector(
                      onLongPress: _showQuickCreateMenu,
                      child: RoundIconButton(
                        icon: LucideIcons.plus,
                        semanticLabel: 'New entry',
                        isFilled: true,
                        onPressed: () => context.push('/entries/new'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
          ...vmAsync.when(
            loading: () => [
              const SliverToBoxAdapter(child: _HomeSkeleton()),
            ],
            error: (err, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: LucideIcons.alertCircle,
                  message: 'Could not load home: $err',
                  actionLabel: 'Retry',
                  onAction: () {
                    ref.invalidate(homeStatsProvider);
                    ref.invalidate(entriesProvider);
                  },
                ),
              ),
            ],
            data: (vm) => [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeKpiRow(
                      stats: vm.stats,
                      onTasksTap: () => context.go('/tasks'),
                      onPeopleTap: () => context.go('/characters'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SectionHeader(
                      title: "Today's tasks",
                      actionLabel: 'See all',
                      onActionTap: () => context.go('/tasks'),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TodayTasksCard(
                      tasks: vm.todayTasks,
                      onToggleComplete: _completeTask,
                      onTaskTap: (task) => context.push('/tasks/${task.id}'),
                      onAddTaskTap: () => TaskEditorSheet.show(context),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const SectionHeader(title: 'Recent entries'),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ),
              ),
              if (vm.recentEntries.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyState(
                    icon: LucideIcons.bookOpen,
                    message: 'Blank pages await your thoughts. Start writing.',
                  ),
                )
              else
                SliverList.separated(
                  itemCount: vm.recentEntries.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final entry = vm.recentEntries[index];
                    return EntryCard(
                      dateLabel: DateFormatter.entryDateWithWeekday(entry.date),
                      title: entry.title.isEmpty ? 'Untitled' : entry.title,
                      bodyPreview: stripMentionMarkup(entry.body),
                      compact: true,
                      onTap: () => context.push('/entries/${entry.id}'),
                    );
                  },
                ),
            ],
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 104),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _SkeletonBox(height: 76)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _SkeletonBox(height: 76)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _SkeletonBox(height: 76)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const _SkeletonBox(height: 140),
        const SizedBox(height: AppSpacing.md),
        const _SkeletonBox(height: 112),
        const SizedBox(height: AppSpacing.sm),
        const _SkeletonBox(height: 112),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.border, width: 1),
      ),
    );
  }
}

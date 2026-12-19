import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../characters/domain/character.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../../entries/domain/journal_entry.dart';
import '../../../entries/presentation/widgets/mention_text_controller.dart';
import '../../domain/entities/task.dart';
import '../../domain/utils/task_date_utils.dart';
import '../providers/task_providers.dart';
import '../widgets/priority_selector.dart';
import 'deadline_picker_sheet.dart';

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.existingTask,
    this.initialTitle,
    this.initialLinkedEntryId,
    this.initialCharacterIds = const [],
  });

  final Task? existingTask;
  final String? initialTitle;
  final String? initialLinkedEntryId;
  final List<String> initialCharacterIds;

  static Future<bool?> show(
    BuildContext context, {
    Task? existingTask,
    String? initialTitle,
    String? initialLinkedEntryId,
    List<String> initialCharacterIds = const [],
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => TaskEditorSheet(
        existingTask: existingTask,
        initialTitle: initialTitle,
        initialLinkedEntryId: initialLinkedEntryId,
        initialCharacterIds: initialCharacterIds,
      ),
    );
  }

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final MentionTextController _notesController;
  ActiveMentionQuery? _activeMention;
  late TaskPriority _priority;
  DateTime? _deadline;
  bool _hasTime = false;
  RepeatRule _repeatRule = const RepeatRule();
  int? _reminderMinutes;
  late List<String> _characterIds;
  String? _linkedEntryId;
  late List<Subtask> _subtasks;
  bool _isSaving = false;
  String? _titleError;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTask;
    _titleController = TextEditingController(
      text: t?.title ?? widget.initialTitle ?? '',
    );
    _notesController = MentionTextController(text: t?.notes ?? '');
    _notesController.addListener(_onNotesChanged);
    _priority = t?.priority ?? TaskPriority.medium;
    _deadline = t?.deadline ?? TaskDateUtils.dateOnly(DateTime.now());
    _hasTime = t?.deadlineHasTime ?? false;
    _repeatRule = t?.repeatRule ?? const RepeatRule();
    _reminderMinutes = t?.reminderOffsetMinutes;
    _characterIds = List<String>.from(
      t?.characterIds ?? widget.initialCharacterIds,
    );
    _linkedEntryId = t?.linkedEntryId ?? widget.initialLinkedEntryId;
    _subtasks = List<Subtask>.from(t?.subtasks ?? const []);
  }

  @override
  void dispose() {
    _notesController.removeListener(_onNotesChanged);
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onNotesChanged() {
    final selection = _notesController.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_activeMention != null) {
        setState(() => _activeMention = null);
      }
      return;
    }
    final text = _notesController.text;
    final cursor = selection.baseOffset.clamp(0, text.length);
    final before = text.substring(0, cursor);
    final match = RegExp(r'(?:^|\s)@([^\s@]*)$').firstMatch(before);
    final ActiveMentionQuery? detected = match == null
        ? null
        : ActiveMentionQuery(
            start: match.start + (before[match.start] == '@' ? 0 : 1),
            end: cursor,
            query: match.group(1) ?? '',
          );
    if (detected?.query != _activeMention?.query ||
        detected?.start != _activeMention?.start) {
      setState(() => _activeMention = detected);
    }
  }

  void _insertMention(Character character) {
    final active = _activeMention;
    if (active == null) return;
    _notesController.value = replaceMentionQuery(
      text: _notesController.text,
      activeQuery: active,
      characterId: character.id,
      characterName: character.name,
    );
    if (!_characterIds.contains(character.id)) {
      _characterIds.add(character.id);
    }
    setState(() => _activeMention = null);
  }

  bool get _hasChanges {
    if (_isEditing) {
      final t = widget.existingTask!;
      return _titleController.text.trim() != t.title ||
          _notesController.text.trim() != t.notes ||
          _priority != t.priority ||
          _deadline != t.deadline;
    }
    return _titleController.text.trim().isNotEmpty ||
        _notesController.text.trim().isNotEmpty;
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Please enter a task title');
      return;
    }
    setState(() {
      _titleError = null;
      _isSaving = true;
    });

    if (_reminderMinutes != null) {
      final scheduler = ref.read(reminderSchedulerProvider);
      final status = await scheduler.getPermissionStatus();
      if (status.name != 'granted') {
        await scheduler.requestPermission();
      }
    }

    final now = DateTime.now();
    final id = widget.existingTask?.id ??
        'task_${now.microsecondsSinceEpoch}';

    final task = Task(
      id: id,
      title: title,
      notes: _notesController.text.trim(),
      priority: _priority,
      deadline: _deadline,
      deadlineHasTime: _hasTime,
      completedAt: widget.existingTask?.completedAt,
      createdAt: widget.existingTask?.createdAt ?? now,
      repeatRule: _repeatRule,
      reminderOffsetMinutes: _reminderMinutes,
      characterIds: _characterIds,
      linkedEntryId: _linkedEntryId,
      subtasks: _subtasks
          .asMap()
          .entries
          .map((e) => e.value.copyWith(taskId: id, sortOrder: e.key))
          .toList(),
      sortOrder: widget.existingTask?.sortOrder ?? 0,
    );

    if (_isEditing) {
      await ref.read(updateTaskUseCaseProvider).call(task);
    } else {
      await ref.read(createTaskUseCaseProvider).call(task);
    }

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final today = TaskDateUtils.dateOnly(DateTime.now());
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final nextWeek = DateTime(today.year, today.month, today.day + 7);

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await ConfirmDialog.show(
          context,
          title: 'Discard changes?',
          message: 'Your unsaved task details will be lost.',
          confirmLabel: 'Discard',
          isDestructive: true,
        );
        if (discard == true && context.mounted) {
          Navigator.of(context).pop(false);
        }
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.pillRadius),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isEditing ? 'Edit task' : 'New task',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(LucideIcons.x, size: 20),
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                TextField(
                  controller: _titleController,
                  autofocus: !_isEditing,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'What needs doing?',
                    hintStyle: theme.textTheme.headlineSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    errorText: _titleError,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) {
                    if (_titleError != null) {
                      setState(() => _titleError = null);
                    }
                  },
                ),
                TextField(
                  controller: _notesController,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: 'Add notes, mention @characters',
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                  ),
                ),
                if (_activeMention != null) ...[
                  Builder(
                    builder: (context) {
                      final chars =
                          ref.watch(charactersProvider).valueOrNull ?? const [];
                      final q = _activeMention!.query.toLowerCase();
                      final matches = chars
                          .where((c) => c.name.toLowerCase().contains(q))
                          .take(4)
                          .toList();
                      if (matches.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: matches
                                .map(
                                  (c) => ListTile(
                                    dense: true,
                                    leading: AvatarImage(
                                      imagePath: c.photoPath,
                                      size: 28,
                                    ),
                                    title: Text(
                                      c.name,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                    subtitle: Text(
                                      c.relation,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    onTap: () => _insertMention(c),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const Divider(color: AppColors.border),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Priority',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                PrioritySelector(
                  selected: _priority,
                  onChanged: (p) => setState(() => _priority = p),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Deadline',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _openDeadlinePicker,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.pillRadius),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceRaised,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.pillRadius),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.calendar,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                _deadline != null
                                    ? DateFormat('EEE, d MMM').format(_deadline!)
                                    : 'No deadline',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_hasTime && _deadline != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRaised,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.pillRadius),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.clock,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              DateFormat('h:mm a').format(_deadline!),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    _DatePresetChip(
                      label: 'Today',
                      selected: _deadline != null &&
                          TaskDateUtils.isSameDay(_deadline!, today),
                      onTap: () => setState(() => _deadline = today),
                    ),
                    _DatePresetChip(
                      label: 'Tomorrow',
                      selected: _deadline != null &&
                          TaskDateUtils.isSameDay(_deadline!, tomorrow),
                      onTap: () => setState(() => _deadline = tomorrow),
                    ),
                    _DatePresetChip(
                      label: 'Next week',
                      selected: _deadline != null &&
                          TaskDateUtils.isSameDay(_deadline!, nextWeek),
                      onTap: () => setState(() => _deadline = nextWeek),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _OptionRow(
                        icon: LucideIcons.bell,
                        label: 'Reminder',
                        value: _reminderMinutes == null
                            ? 'None'
                            : (_reminderMinutes == 0
                                ? 'At time'
                                : '$_reminderMinutes min before'),
                        onTap: _openDeadlinePicker,
                      ),
                      const Divider(color: AppColors.border, height: 1),
                      _OptionRow(
                        icon: LucideIcons.repeat,
                        label: 'Repeat',
                        value: _repeatRule.type.label,
                        onTap: _openDeadlinePicker,
                      ),
                      const Divider(color: AppColors.border, height: 1),
                      _OptionRow(
                        icon: LucideIcons.atSign,
                        label: 'Link character',
                        value: _characterIds.isEmpty
                            ? '@ Add'
                            : '${_characterIds.length} linked',
                        onTap: _openCharacterPicker,
                      ),
                      const Divider(color: AppColors.border, height: 1),
                      _OptionRow(
                        icon: LucideIcons.plus,
                        label: 'Subtasks',
                        value: _subtasks.isEmpty
                            ? '+ Add subtask'
                            : '${_subtasks.length} added',
                        onTap: _addSubtaskDialog,
                      ),
                    ],
                  ),
                ),
                if (_subtasks.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ..._subtasks.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final sub = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.circle,
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              sub.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.x, size: 16),
                            color: AppColors.textMuted,
                            onPressed: () =>
                                setState(() => _subtasks.removeAt(idx)),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: _isEditing ? 'Save changes' : 'Create task',
                  isLoading: _isSaving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCharacterPicker() async {
    final chars = ref.read(charactersProvider).valueOrNull ?? const [];
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Link characters',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (chars.isEmpty)
                  Text(
                    'No characters yet.',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: chars.length,
                      itemBuilder: (_, i) {
                        final c = chars[i];
                        final selected = _characterIds.contains(c.id);
                        return CheckboxListTile(
                          value: selected,
                          onChanged: (v) {
                            setState(() {
                              if (v == true) {
                                _characterIds.add(c.id);
                              } else {
                                _characterIds.remove(c.id);
                              }
                            });
                            setSheetState(() {});
                          },
                          title: Text(c.name),
                          subtitle: Text(c.relation),
                          secondary: AvatarImage(
                            imagePath: c.photoPath,
                            size: 32,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addSubtaskDialog() async {
    final title = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (_) => const _AddSubtaskDialog(),
    );
    if (title != null && title.isNotEmpty) {
      setState(() {
        _subtasks.add(
          Subtask(
            id: 'sub_${DateTime.now().microsecondsSinceEpoch}',
            taskId: widget.existingTask?.id ?? '',
            title: title,
            sortOrder: _subtasks.length,
          ),
        );
      });
    }
  }

  Future<void> _openDeadlinePicker() async {
    final result = await DeadlinePickerSheet.show(
      context,
      initialDate: _deadline,
      initialHasTime: _hasTime,
      initialRepeatRule: _repeatRule,
      initialReminderMinutes: _reminderMinutes,
      weekStartWeekday: ref.read(weekStartWeekdayProvider),
    );
    if (result != null) {
      setState(() {
        _deadline = result.deadline;
        _hasTime = result.hasTime;
        _repeatRule = result.repeatRule;
        _reminderMinutes = result.reminderOffsetMinutes;
      });
    }
  }
}

class _AddSubtaskDialog extends StatefulWidget {
  const _AddSubtaskDialog();

  @override
  State<_AddSubtaskDialog> createState() => _AddSubtaskDialogState();
}

class _AddSubtaskDialogState extends State<_AddSubtaskDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Add subtask'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Subtask title'),
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _DatePresetChip extends StatelessWidget {
  const _DatePresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryButton : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
          border: Border.all(
            color: selected ? AppColors.primaryButton : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected
                ? AppColors.primaryButtonText
                : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: AppSpacing.sm),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}


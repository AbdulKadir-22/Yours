import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/date_picker_field.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../characters/domain/character.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../domain/journal_entry.dart';
import '../providers/entries_provider.dart';
import '../widgets/mention_text_controller.dart';

/// Editor screen for creating or editing a journal entry.
class NewEntryScreen extends ConsumerStatefulWidget {
  const NewEntryScreen({super.key, this.editingEntryId});

  final String? editingEntryId;

  @override
  ConsumerState<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends ConsumerState<NewEntryScreen> {
  final _titleController = TextEditingController();
  final _bodyController = MentionTextController();
  final _bodyFocusNode = FocusNode();
  final _picker = ImagePicker();

  DateTime _selectedDate = DateTime.now();
  final List<String> _imagePaths = [];
  final Set<String> _characterIds = {};
  ActiveMentionQuery? _activeMention;
  bool _isSaving = false;

  bool get _hasUnsavedChanges =>
      _titleController.text.trim().isNotEmpty ||
      _bodyController.text.trim().isNotEmpty ||
      _imagePaths.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _bodyController.addListener(_onBodyChanged);
    if (widget.editingEntryId != null) {
      Future.microtask(_loadEditingEntry);
    }
  }

  Future<void> _loadEditingEntry() async {
    final entries = await ref.read(entriesProvider.future);
    final match = entries.where((e) => e.id == widget.editingEntryId).firstOrNull;
    if (match != null && mounted) {
      setState(() {
        _titleController.text = match.title;
        _bodyController.text = match.body;
        _selectedDate = match.date;
        _characterIds.addAll(match.characterIds);
        _imagePaths.addAll(match.imagePaths);
      });
    }
  }

  @override
  void dispose() {
    _bodyController.removeListener(_onBodyChanged);
    _titleController.dispose();
    _bodyController.dispose();
    _bodyFocusNode.dispose();
    super.dispose();
  }

  void _onBodyChanged() {
    final selection = _bodyController.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_activeMention != null) setState(() => _activeMention = null);
      return;
    }

    final detected = detectMentionQuery(
      _bodyController.text,
      selection.baseOffset,
    );
    if (detected?.query != _activeMention?.query ||
        detected?.start != _activeMention?.start) {
      setState(() => _activeMention = detected);
    }
  }

  void _insertMention(Character character) {
    final active = _activeMention;
    if (active == null) return;

    _bodyController.value = replaceMentionQuery(
      text: _bodyController.text,
      activeQuery: active,
      characterId: character.id,
      characterName: character.name,
    );
    _characterIds.add(character.id);
    setState(() => _activeMention = null);
    _bodyFocusNode.requestFocus();
  }

  void _triggerAtMention() {
    final text = _bodyController.text;
    final offset = _bodyController.selection.isValid
        ? _bodyController.selection.baseOffset
        : text.length;
    final prefix =
        (offset > 0 && !RegExp(r'\s').hasMatch(text[offset - 1])) ? ' @' : '@';
    final newText = text.replaceRange(offset, offset, prefix);
    _bodyController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: offset + prefix.length),
    );
    _bodyFocusNode.requestFocus();
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file != null && mounted) {
      setState(() => _imagePaths.add(file.path));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showJournalDatePicker(
      context: context,
      initialDate: _selectedDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if ((title.isEmpty && body.isEmpty) || _isSaving) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a title or body before saving.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final mentionsInBody = parseMentions(body).map((m) => m.characterId);
    final allCharacterIds = {..._characterIds, ...mentionsInBody}.toList();

    final entry = JournalEntry(
      id: widget.editingEntryId ?? 'e_${DateTime.now().millisecondsSinceEpoch}',
      date: _selectedDate,
      title: title.isEmpty ? 'Untitled' : title,
      body: body,
      characterIds: allCharacterIds,
      imagePaths: List<String>.from(_imagePaths),
    );

    await ref.read(entriesProvider.notifier).saveEntry(entry);
    if (mounted) {
      context.pop();
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_hasUnsavedChanges) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceRaised,
        title: const Text('Discard changes?'),
        content: const Text(
          'Your unsaved journal entry will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Discard',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fontSize = ref.watch(editorFontSizeProvider);
    final characters = ref.watch(charactersProvider).valueOrNull ?? const [];

    final matchingCharacters = _activeMention == null
        ? const <Character>[]
        : characters
            .where((c) => c.name
                .toLowerCase()
                .contains(_activeMention!.query.toLowerCase()))
            .toList();

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscard();
        if (discard && context.mounted) {
          context.pop();
        }
      },
      child: AppScaffold(
        header: AppHeader(
          title: DateFormatter.entryDate(_selectedDate),
          subtitle: DateFormatter.weekdayAndTime(_selectedDate),
          onTitleTap: _pickDate,
          onBack: () async {
            if (await _confirmDiscard() && context.mounted) {
              context.pop();
            }
          },
          trailing: [
            RoundIconButton(
              icon: LucideIcons.check,
              semanticLabel: 'Save entry',
              onPressed: _isSaving ? null : _save,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _titleController,
                            style: AppTextStyles.editorTitle,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: 'Entry title...',
                              hintStyle: AppTextStyles.editorTitle.copyWith(
                                color: AppColors.textMuted,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            controller: _bodyController,
                            focusNode: _bodyFocusNode,
                            maxLines: null,
                            minLines: 8,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: fontSize,
                              height: 1.6,
                            ),
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText:
                                  'Write your thoughts... Type @ to mention a character',
                              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textMuted,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (matchingCharacters.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppCard(
                        backgroundColor: AppColors.surfaceRaised,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 180),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: matchingCharacters.length,
                            itemBuilder: (context, index) {
                              final c = matchingCharacters[index];
                              return ListTile(
                                dense: true,
                                leading: AvatarImage(
                                  imagePath: c.photoPath,
                                  size: 32,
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
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 80,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ..._imagePaths.asMap().entries.map((entry) {
                            return Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.sm),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.file(
                                      File(entry.value),
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _imagePaths.removeAt(entry.key),
                                      ),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(
                                          color: AppColors.background,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          LucideIcons.x,
                                          size: 14,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.border,
                                  width: 1,
                                ),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    LucideIcons.imagePlus,
                                    size: 20,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Add',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.pillRadius),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: const Icon(LucideIcons.image, size: 18),
                            tooltip: 'Attach image',
                            onPressed: _pickImage,
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.atSign, size: 18),
                            tooltip: 'Mention character',
                            onPressed: _triggerAtMention,
                          ),
                          IconButton(
                            icon: const Text(
                              'A-',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            tooltip: 'Decrease font size',
                            onPressed: () => ref
                                .read(editorFontSizeProvider.notifier)
                                .decrease(),
                          ),
                          IconButton(
                            icon: const Text(
                              'A+',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            tooltip: 'Increase font size',
                            onPressed: () => ref
                                .read(editorFontSizeProvider.notifier)
                                .increase(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryButton,
                        foregroundColor: AppColors.primaryButtonText,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.pillRadius),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryButtonText,
                              ),
                            )
                          : const Text(
                              'Save',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


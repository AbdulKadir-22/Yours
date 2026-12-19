import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/date_picker_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/character.dart';
import '../providers/characters_provider.dart';

/// Bottom sheet form for creating or editing a [Character].
class CharacterFormSheet extends ConsumerStatefulWidget {
  const CharacterFormSheet({super.key, this.existing});

  final Character? existing;

  @override
  ConsumerState<CharacterFormSheet> createState() => _CharacterFormSheetState();
}

class _CharacterFormSheetState extends ConsumerState<CharacterFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _relationController;
  late final TextEditingController _notesController;
  final _picker = ImagePicker();

  String? _photoPath;
  DateTime? _birthday;
  DateTime? _metOn;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _relationController =
        TextEditingController(text: widget.existing?.relation ?? '');
    _notesController =
        TextEditingController(text: widget.existing?.notes ?? '');
    _photoPath = widget.existing?.photoPath;
    _birthday = widget.existing?.birthday;
    _metOn = widget.existing?.metOn;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final webpPath =
        await ref.read(imageStorageServiceProvider).saveAvatar(file.path);
    if (mounted) {
      setState(() => _photoPath = webpPath);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    final character = Character(
      id: widget.existing?.id ?? 'c_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      relation: _relationController.text.trim().isEmpty
          ? 'Friend'
          : _relationController.text.trim(),
      photoPath: _photoPath,
      birthday: _birthday,
      metOn: _metOn,
      notes: _notesController.text.trim(),
      entryIds: widget.existing?.entryIds ?? const [],
    );

    await ref.read(charactersProvider.notifier).saveCharacter(character);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canSave = _nameController.text.trim().isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.cardRadius),
        ),
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      padding: EdgeInsets.only(
        left: AppSpacing.screenPadding,
        right: AppSpacing.screenPadding,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              widget.existing == null ? 'New character' : 'Edit character',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: AvatarImage(
                imagePath: _photoPath,
                size: 88,
                badgeIcon: LucideIcons.camera,
                onTap: _pickPhoto,
                semanticLabel: 'Choose character photo',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _nameController,
              label: 'Name',
              hintText: 'e.g. Aiko',
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _relationController,
              label: 'Relation',
              hintText: 'e.g. Friend, Brother, Mentor',
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: AppSpacing.md),
            DatePickerField(
              label: 'Birthday',
              value: _birthday,
              hintText: 'Select birthday',
              initialDatePickerMode: DatePickerMode.year,
              onChanged: (d) => setState(() => _birthday = d),
            ),
            const SizedBox(height: AppSpacing.md),
            DatePickerField(
              label: 'Met on',
              value: _metOn,
              hintText: 'Select date you met',
              onChanged: (d) => setState(() => _metOn = d),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _notesController,
              label: 'Notes',
              hintText: 'Shared memories, favorite things...',
              maxLines: 3,
              minLines: 2,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Save character',
              isLoading: _isSaving,
              onPressed: canSave ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}


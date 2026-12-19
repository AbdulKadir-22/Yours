import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../profile/domain/user_profile.dart';
import '../../../profile/presentation/providers/profile_provider.dart';

/// First-launch onboarding screen to set the user's name and optional avatar.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _picker = ImagePicker();
  String? _avatarPath;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final webpPath =
        await ref.read(imageStorageServiceProvider).saveAvatar(file.path);
    if (mounted) {
      setState(() => _avatarPath = webpPath);
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(profileProvider.notifier).saveProfile(
            UserProfile(name: name, avatarPath: _avatarPath),
          );
      final profileState = ref.read(profileProvider);
      if (profileState.hasError) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save profile: ${profileState.error}')),
          );
        }
        return;
      }
      if (mounted) {
        context.go('/home');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canContinue = _nameController.text.trim().isNotEmpty;

    return AppScaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    Text('Welcome', style: theme.textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      "Let's set up\nyour journal",
                      style: theme.textTheme.displayLarge,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Center(
                      child: AvatarImage(
                        imagePath: _avatarPath,
                        size: 120,
                        badgeIcon: LucideIcons.plus,
                        onTap: _pickAvatar,
                        semanticLabel: 'Choose profile photo',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      controller: _nameController,
                      label: 'Your name',
                      hintText: 'Enter your name',
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                    ),
                    const Spacer(),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: 'Continue',
                      isLoading: _isSaving,
                      onPressed: canContinue ? _submit : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.lock,
                          size: 14,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Everything stays on this device.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/character_chip.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_row.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../entries/domain/journal_entry.dart';
import '../../../entries/presentation/providers/entries_provider.dart';
import '../../domain/character.dart';
import '../providers/characters_provider.dart';
import '../widgets/character_form_sheet.dart';

/// Character detail screen showing photo, relation, info card, and linked entries.
class CharacterDetailScreen extends ConsumerWidget {
  const CharacterDetailScreen({
    super.key,
    required this.characterId,
  });

  final String characterId;

  Future<void> _changePhoto(
    BuildContext context,
    WidgetRef ref,
    Character character,
  ) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      final webpPath =
          await ref.read(imageStorageServiceProvider).saveAvatar(file.path);
      await ref
          .read(charactersProvider.notifier)
          .saveCharacter(character.copyWith(photoPath: webpPath));
    }
  }

  void _openEditSheet(BuildContext context, Character character) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CharacterFormSheet(existing: character),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final characterAsync = ref.watch(characterByIdProvider(characterId));
    final entriesAsync = ref.watch(entriesProvider);

    return characterAsync.when(
      loading: () => const AppScaffold(
        header: AppHeader(),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => AppScaffold(
        header: const AppHeader(),
        body: EmptyState(
          icon: LucideIcons.alertCircle,
          message: 'Error loading character: $err',
        ),
      ),
      data: (character) {
        if (character == null) {
          return const AppScaffold(
            header: AppHeader(),
            body: EmptyState(
              icon: LucideIcons.userX,
              message: 'Character not found.',
            ),
          );
        }

        final allEntries = entriesAsync.valueOrNull ?? const <JournalEntry>[];
        final linkedEntries = allEntries
            .where((e) =>
                character.entryIds.contains(e.id) ||
                e.characterIds.contains(character.id))
            .toList();

        return AppScaffold(
          header: AppHeader(
            trailing: [
              RoundIconButton(
                icon: LucideIcons.pencil,
                semanticLabel: 'Edit character',
                onPressed: () => _openEditSheet(context, character),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: AvatarImage(
                    imagePath: character.photoPath,
                    size: 96,
                    badgeIcon: LucideIcons.camera,
                    onTap: () => _changePhoto(context, ref, character),
                    semanticLabel: 'Change ${character.name} photo',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  character.name,
                  style: theme.textTheme.displayLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Center(
                  child: CharacterChip(
                    name: character.relation,
                    prefixAt: false,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                        title: 'Details',
                        actionLabel: 'Edit info',
                        onActionTap: () => _openEditSheet(context, character),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      InfoRow(
                        label: 'Birthday',
                        value: character.birthday != null
                            ? DateFormatter.shortDate(character.birthday!)
                            : 'Not set',
                      ),
                      InfoRow(
                        label: 'Met on',
                        value: character.metOn != null
                            ? DateFormatter.shortDate(character.metOn!)
                            : 'Not set',
                      ),
                      InfoRow(
                        label: 'Notes',
                        value: character.notes.isNotEmpty
                            ? character.notes
                            : 'No notes yet',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  title: 'Linked journal entries (${linkedEntries.length})',
                ),
                const SizedBox(height: AppSpacing.sm),
                if (linkedEntries.isEmpty)
                  const EmptyState(
                    icon: LucideIcons.bookOpen,
                    message: 'No linked entries yet.',
                  )
                else
                  ...linkedEntries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        onTap: () => context.push('/entries/${entry.id}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormatter.entryDate(entry.date),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.title,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              LucideIcons.chevronRight,
                              size: 18,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}


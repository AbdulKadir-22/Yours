import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/character_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../providers/characters_provider.dart';
import '../widgets/character_form_sheet.dart';

/// Characters list screen with "+ New character" button and 2-column grid.
class CharactersScreen extends ConsumerWidget {
  const CharactersScreen({super.key});

  void _openNewCharacterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CharacterFormSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final charactersAsync = ref.watch(charactersProvider);

    return AppScaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                Text('Characters', style: theme.textTheme.displayLarge),
                const SizedBox(height: AppSpacing.xxs),
                charactersAsync.when(
                  data: (list) => Text(
                    '${list.length} ${list.length == 1 ? 'person' : 'people'} in your story',
                    style: theme.textTheme.bodySmall,
                  ),
                  loading: () => Text(
                    'Loading...',
                    style: theme.textTheme.bodySmall,
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'New character',
                  icon: LucideIcons.plus,
                  onPressed: () => _openNewCharacterSheet(context),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
          charactersAsync.when(
            data: (characters) {
              if (characters.isEmpty) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: LucideIcons.users,
                    message:
                        'No characters yet. Add the people who shape your story.',
                  ),
                );
              }
              return SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSpacing.sm,
                  mainAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.85,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final character = characters[index];
                    return CharacterCard(
                      name: character.name,
                      relation: character.relation,
                      entryCount: character.entryIds.length,
                      photoPath: character.photoPath,
                      onTap: () => context.push('/characters/${character.id}'),
                    );
                  },
                  childCount: characters.length,
                ),
              );
            },
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: LucideIcons.alertCircle,
                message: 'Could not load characters: $err',
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 104),
          ),
        ],
      ),
    );
  }
}


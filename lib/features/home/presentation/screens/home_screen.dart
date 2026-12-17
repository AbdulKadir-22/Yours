import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/entry_card.dart';
import '../../../../core/widgets/kpi_card.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../../core/widgets/search_pill.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../characters/domain/character.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../../entries/presentation/providers/entries_provider.dart';
import '../../../entries/presentation/widgets/mention_text_controller.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../providers/home_provider.dart';

/// Home screen showing greeting, search bar, "+" button, KPIs, and recent entries.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileAsync = ref.watch(profileProvider);
    final statsAsync = ref.watch(homeStatsProvider);
    final entriesAsync = ref.watch(entriesProvider);
    final charactersAsync = ref.watch(charactersProvider);

    final characterMap = <String, Character>{
      for (final c in charactersAsync.valueOrNull ?? const <Character>[])
        c.id: c,
    };

    return AppScaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(DateTime.now()),
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profileAsync.valueOrNull?.name ?? 'Journal',
                            style: theme.textTheme.displayLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    AvatarImage(
                      imagePath: profileAsync.valueOrNull?.avatarPath,
                      size: 48,
                      onTap: () => context.go('/settings'),
                      semanticLabel: 'Open settings',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: SearchPill(
                        onTap: () => context.push('/search'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    RoundIconButton(
                      icon: LucideIcons.plus,
                      semanticLabel: 'New journal entry',
                      isFilled: true,
                      onPressed: () => context.push('/entries/new'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                statsAsync.when(
                  data: (stats) => Row(
                    children: [
                      Expanded(
                        child: KpiCard(
                          label: 'Total entries',
                          value: '${stats.totalEntries}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: KpiCard(
                          label: 'Streak',
                          value: '${stats.streak}d',
                          icon: LucideIcons.flame,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: KpiCard(
                          label: 'Characters',
                          value: '${stats.characterCount}',
                          showChevron: true,
                          onTap: () => context.go('/characters'),
                        ),
                      ),
                    ],
                  ),
                  loading: () => const SizedBox(
                    height: 80,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(title: 'Recent entries'),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
          entriesAsync.when(
            data: (entries) {
              if (entries.isEmpty) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: LucideIcons.bookOpen,
                    message: 'Blank pages await your thoughts. Start writing.',
                  ),
                );
              }
              return SliverList.separated(
                itemCount: entries.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final names = entry.characterIds
                      .map((id) => characterMap[id]?.name)
                      .whereType<String>()
                      .toList();

                  return EntryCard(
                    dateLabel: DateFormatter.entryDateWithWeekday(entry.date),
                    title: entry.title.isEmpty ? 'Untitled' : entry.title,
                    bodyPreview: stripMentionMarkup(entry.body),
                    characterNames: names,
                    imageCount: entry.imagePaths.length,
                    onTap: () => context.push('/entries/${entry.id}'),
                  );
                },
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
                message: 'Could not load entries: $err',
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


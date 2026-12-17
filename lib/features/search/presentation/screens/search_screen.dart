import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/avatar_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/highlighted_text.dart';
import '../../../../core/widgets/image_grid_tile.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../../core/widgets/search_pill.dart';
import '../../../../core/widgets/search_result_section.dart';
import '../../../entries/presentation/widgets/mention_text_controller.dart';
import '../providers/search_provider.dart';

enum _SearchFilter { all, entries, characters, images }

/// Full-text search screen with 300ms debounce, filter chips, and recent searches.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';
  _SearchFilter _filter = _SearchFilter.all;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _debouncedQuery = value.trim());
      if (value.trim().length >= 2) {
        ref.read(recentSearchesProvider.notifier).add(value.trim());
      }
    });
  }

  void _applyQuery(String query) {
    _controller.text = query;
    _controller.selection = TextSelection.collapsed(offset: query.length);
    setState(() => _debouncedQuery = query);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resultsAsync = ref.watch(searchResultsProvider(_debouncedQuery));
    final recentAsync = ref.watch(recentSearchesProvider);

    return AppScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              RoundIconButton(
                icon: LucideIcons.arrowLeft,
                semanticLabel: 'Back',
                onPressed: () => context.pop(),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    SearchPill(
                      controller: _controller,
                      hintText: 'Search entries, characters...',
                      onChanged: _onQueryChanged,
                    ),
                    if (_controller.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(LucideIcons.x, size: 16),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _controller.clear();
                          setState(() => _debouncedQuery = '');
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _SearchFilter.values.map((f) {
                final selected = _filter == f;
                final label = switch (f) {
                  _SearchFilter.all => 'All',
                  _SearchFilter.entries => 'Entries',
                  _SearchFilter.characters => 'Characters',
                  _SearchFilter.images => 'Images',
                };
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = f),
                    selectedColor: AppColors.primaryButton,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      color: selected
                          ? AppColors.primaryButtonText
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSpacing.pillRadius),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    showCheckmark: false,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: _debouncedQuery.isEmpty
                ? _buildRecentSearches(theme, recentAsync)
                : resultsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, _) => EmptyState(
                      icon: LucideIcons.alertCircle,
                      message: 'Search failed: $err',
                    ),
                    data: (results) {
                      if (results.isEmpty) {
                        return const EmptyState(
                          icon: LucideIcons.searchX,
                          message: 'No matching entries, characters, or images.',
                        );
                      }

                      final showEntries = (_filter == _SearchFilter.all ||
                              _filter == _SearchFilter.entries) &&
                          results.entries.isNotEmpty;
                      final showChars = (_filter == _SearchFilter.all ||
                              _filter == _SearchFilter.characters) &&
                          results.characters.isNotEmpty;
                      final showImages = (_filter == _SearchFilter.all ||
                              _filter == _SearchFilter.images) &&
                          results.images.isNotEmpty;

                      if (!showEntries && !showChars && !showImages) {
                        return const EmptyState(
                          icon: LucideIcons.searchX,
                          message: 'No results in this category.',
                        );
                      }

                      return ListView(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                        children: [
                          if (showEntries) ...[
                            SearchResultSection(
                              title: 'Entries',
                              count: results.entries.length,
                              child: Column(
                                children: results.entries.map((entry) {
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: AppCard(
                                      onTap: () =>
                                          context.push('/entries/${entry.id}'),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            DateFormatter.entryDateWithWeekday(
                                              entry.date,
                                            ),
                                            style: theme.textTheme.bodySmall,
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          HighlightedText(
                                            text: entry.title,
                                            query: _debouncedQuery,
                                            style: theme.textTheme.titleLarge,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          HighlightedText(
                                            text:
                                                stripMentionMarkup(entry.body),
                                            query: _debouncedQuery,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(fontSize: 14),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (showChars) ...[
                            SearchResultSection(
                              title: 'Characters',
                              count: results.characters.length,
                              child: Column(
                                children: results.characters.map((c) {
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: AppCard(
                                      onTap: () =>
                                          context.push('/characters/${c.id}'),
                                      child: Row(
                                        children: [
                                          AvatarImage(
                                            imagePath: c.photoPath,
                                            size: 44,
                                          ),
                                          const SizedBox(width: AppSpacing.md),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                HighlightedText(
                                                  text: c.name,
                                                  query: _debouncedQuery,
                                                  style: theme
                                                      .textTheme.labelLarge
                                                      ?.copyWith(fontSize: 15),
                                                ),
                                                Text(
                                                  'Mentioned in ${c.entryIds.length} entries',
                                                  style:
                                                      theme.textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            LucideIcons.chevronRight,
                                            size: 18,
                                            color:
                                                theme.textTheme.bodySmall?.color,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (showImages)
                            SearchResultSection(
                              title: 'Images',
                              count: results.images.length,
                              child: SizedBox(
                                height: 100,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: results.images.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: AppSpacing.sm),
                                  itemBuilder: (context, index) {
                                    final img = results.images[index];
                                    return FutureBuilder<File>(
                                      future: ref
                                          .read(imageStorageServiceProvider)
                                          .resolveThumbnail(img.path),
                                      builder: (context, snap) {
                                        if (!snap.hasData) {
                                          return const SizedBox(
                                            width: 100,
                                            height: 100,
                                          );
                                        }
                                        return SizedBox(
                                          width: 100,
                                          height: 100,
                                          child: ImageGridTile(
                                            imageFile: snap.data!,
                                            dateBadge: img.entryDate != null
                                                ? DateFormatter.entryDate(
                                                    img.entryDate!,
                                                  )
                                                : null,
                                            onTap: img.entryId != null
                                                ? () => context.push(
                                                      '/entries/${img.entryId}',
                                                    )
                                                : null,
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSearches(
    ThemeData theme,
    AsyncValue<List<String>> recentAsync,
  ) {
    final recent = recentAsync.valueOrNull ?? const <String>[];
    if (recent.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.search,
        message: 'Search your entries, characters, and memories.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent searches', style: theme.textTheme.labelLarge),
            TextButton(
              onPressed: () =>
                  ref.read(recentSearchesProvider.notifier).clear(),
              child: const Text('Clear'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ...recent.map((q) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.history, size: 18),
            title: Text(q, style: theme.textTheme.bodyLarge),
            onTap: () => _applyQuery(q),
          );
        }),
      ],
    );
  }
}


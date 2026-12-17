import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/character_chip.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/full_screen_image_viewer.dart';
import '../../../../core/widgets/round_icon_button.dart';
import '../../../characters/domain/character.dart';
import '../../../characters/presentation/providers/characters_provider.dart';
import '../../domain/journal_entry.dart';
import '../providers/entries_provider.dart';
import '../widgets/mention_text_controller.dart';

final entryByIdProvider =
    FutureProvider.family<JournalEntry?, String>((ref, id) async {
  final entries = await ref.watch(entriesProvider.future);
  for (final e in entries) {
    if (e.id == id) return e;
  }
  return null;
});

/// Read-mode detail screen for a [JournalEntry] with tappable mentions,
/// image strip, full-screen viewer, edit, and delete actions.
class EntryDetailScreen extends ConsumerWidget {
  const EntryDetailScreen({super.key, required this.entryId});

  final String entryId;

  Future<void> _deleteEntry(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete entry?',
      message: 'This entry and its attached images will be permanently removed.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;

    await ref.read(entriesProvider.notifier).deleteEntry(entry.id);
    if (context.mounted) {
      context.pop();
    }
  }

  Future<void> _openViewer(
    BuildContext context,
    WidgetRef ref,
    List<String> paths,
    int initialIndex,
  ) async {
    final storage = ref.read(imageStorageServiceProvider);
    final files = await Future.wait(paths.map(storage.resolve));
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenImageViewer(
          files: files,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final entryAsync = ref.watch(entryByIdProvider(entryId));
    final charactersAsync = ref.watch(charactersProvider);
    final charMap = <String, Character>{
      for (final c in charactersAsync.valueOrNull ?? const <Character>[])
        c.id: c,
    };

    return entryAsync.when(
      loading: () => const AppScaffold(
        header: AppHeader(),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => AppScaffold(
        header: const AppHeader(),
        body: EmptyState(
          icon: LucideIcons.alertCircle,
          message: 'Error loading entry: $err',
        ),
      ),
      data: (entry) {
        if (entry == null) {
          return const AppScaffold(
            header: AppHeader(),
            body: EmptyState(
              icon: LucideIcons.fileX,
              message: 'Entry not found.',
            ),
          );
        }

        final linkedChars = entry.characterIds
            .map((id) => charMap[id])
            .whereType<Character>()
            .toList();

        return AppScaffold(
          header: AppHeader(
            title: DateFormatter.entryDate(entry.date),
            subtitle: DateFormatter.weekdayAndTime(entry.date),
            trailing: [
              RoundIconButton(
                icon: LucideIcons.pencil,
                semanticLabel: 'Edit entry',
                onPressed: () => context.push('/entries/new?editId=${entry.id}'),
              ),
              const SizedBox(width: AppSpacing.xs),
              RoundIconButton(
                icon: LucideIcons.trash2,
                semanticLabel: 'Delete entry',
                onPressed: () => _deleteEntry(context, ref, entry),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(height: 1),
                      const SizedBox(height: AppSpacing.md),
                      _MentionRichBody(
                        body: entry.body,
                        characterMap: charMap,
                        onCharacterTap: (id) => context.push('/characters/$id'),
                      ),
                    ],
                  ),
                ),
                if (linkedChars.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Characters in this entry',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: linkedChars.map((c) {
                      return CharacterChip(
                        name: c.name,
                        avatarPath: c.photoPath,
                        prefixAt: false,
                        onTap: () => context.push('/characters/${c.id}'),
                      );
                    }).toList(),
                  ),
                ],
                if (entry.imagePaths.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text('Images', style: theme.textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: entry.imagePaths.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final relPath = entry.imagePaths[index];
                        return FutureBuilder<File>(
                          future: ref
                              .read(imageStorageServiceProvider)
                              .resolveThumbnail(relPath),
                          builder: (context, snap) {
                            return GestureDetector(
                              onTap: () => _openViewer(
                                context,
                                ref,
                                entry.imagePaths,
                                index,
                              ),
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: snap.hasData
                                    ? Image.file(snap.data!, fit: BoxFit.cover)
                                    : const Center(
                                        child: Icon(LucideIcons.image),
                                      ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MentionRichBody extends StatelessWidget {
  const _MentionRichBody({
    required this.body,
    required this.characterMap,
    required this.onCharacterTap,
  });

  final String body;
  final Map<String, Character> characterMap;
  final ValueChanged<String> onCharacterTap;

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodyLarge;
    final matches = parseMentions(body);
    if (matches.isEmpty) {
      return Text(body, style: baseStyle);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: body.substring(cursor, m.start), style: baseStyle));
      }
      final exists = characterMap.containsKey(m.characterId);
      if (exists) {
        spans.add(
          TextSpan(
            text: m.characterName,
            style: baseStyle?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.textPrimary,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => onCharacterTap(m.characterId),
          ),
        );
      } else {
        // Deleted character renders as plain text without crashing.
        spans.add(TextSpan(text: m.characterName, style: baseStyle));
      }
      cursor = m.end;
    }

    if (cursor < body.length) {
      spans.add(TextSpan(text: body.substring(cursor), style: baseStyle));
    }

    return RichText(text: TextSpan(children: spans));
  }
}


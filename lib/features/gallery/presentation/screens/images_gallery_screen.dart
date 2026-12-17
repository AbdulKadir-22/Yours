import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/full_screen_image_viewer.dart';
import '../../../../core/widgets/image_grid_tile.dart';
import '../../../../core/widgets/segmented_pill.dart';
import '../../domain/gallery_image.dart';

final galleryImagesProvider = FutureProvider<List<GalleryImage>>((ref) async {
  return ref.watch(imageRepositoryProvider).getAllImages();
});

/// Images gallery screen with All / By entry / By character tabs and multi-select delete.
class ImagesGalleryScreen extends ConsumerStatefulWidget {
  const ImagesGalleryScreen({super.key});

  @override
  ConsumerState<ImagesGalleryScreen> createState() =>
      _ImagesGalleryScreenState();
}

class _ImagesGalleryScreenState extends ConsumerState<ImagesGalleryScreen> {
  int _tabIndex = 0;
  final Set<String> _selectedIds = {};

  bool get _isSelecting => _selectedIds.isNotEmpty;

  Future<void> _deleteSelected() async {
    final count = _selectedIds.length;
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete $count ${count == 1 ? 'image' : 'images'}?',
      message: 'Selected images will be removed from their entries and disk.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;

    await ref
        .read(imageRepositoryProvider)
        .deleteImages(_selectedIds.toList());
    setState(() => _selectedIds.clear());
    ref.invalidate(galleryImagesProvider);
  }

  Future<void> _openViewer(
    List<GalleryImage> images,
    int index,
  ) async {
    final storage = ref.read(imageStorageServiceProvider);
    final files = await Future.wait(images.map((i) => storage.resolve(i.path)));
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenImageViewer(
          files: files,
          initialIndex: index,
          onGoToEntry: (i) {
            final entryId = images[i].entryId;
            if (entryId != null) {
              context.push('/entries/$entryId');
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imagesAsync = ref.watch(galleryImagesProvider);

    return AppScaffold(
      header: const AppHeader(),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Images', style: theme.textTheme.displayLarge),
              const SizedBox(height: AppSpacing.xxs),
              imagesAsync.when(
                data: (list) {
                  final totalMb = list.fold<int>(0, (s, i) => s + i.sizeBytes) /
                      (1024 * 1024);
                  return Text(
                    '${list.length} ${list.length == 1 ? 'image' : 'images'} · ${totalMb.toStringAsFixed(1)} MB saved as WebP',
                    style: theme.textTheme.bodySmall,
                  );
                },
                loading: () => Text('Loading...', style: theme.textTheme.bodySmall),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.md),
              SegmentedPill(
                segments: const ['All', 'By entry', 'By character'],
                selectedIndex: _tabIndex,
                onChanged: (i) => setState(() => _tabIndex = i),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: imagesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => EmptyState(
                    icon: LucideIcons.alertCircle,
                    message: 'Could not load images: $err',
                  ),
                  data: (images) {
                    if (images.isEmpty) {
                      return const EmptyState(
                        icon: LucideIcons.image,
                        message: 'No images yet. Attach photos to your entries.',
                      );
                    }
                    return GridView.builder(
                      padding: const EdgeInsets.only(bottom: 96),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: AppSpacing.xs,
                        mainAxisSpacing: AppSpacing.xs,
                      ),
                      itemCount: images.length,
                      itemBuilder: (context, index) {
                        final img = images[index];
                        final isSelected = _selectedIds.contains(img.id);
                        return FutureBuilder<File>(
                          future: ref
                              .read(imageStorageServiceProvider)
                              .resolveThumbnail(img.path),
                          builder: (context, snap) {
                            if (!snap.hasData) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              );
                            }
                            return ImageGridTile(
                              imageFile: snap.data!,
                              dateBadge: DateFormat('dd MMM').format(img.createdAt),
                              isSelected: isSelected,
                              onTap: () {
                                if (_isSelecting) {
                                  setState(() {
                                    if (isSelected) {
                                      _selectedIds.remove(img.id);
                                    } else {
                                      _selectedIds.add(img.id);
                                    }
                                  });
                                } else {
                                  _openViewer(images, index);
                                }
                              },
                              onLongPress: () {
                                setState(() => _selectedIds.add(img.id));
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          if (_isSelecting)
            Positioned(
              left: 0,
              right: 0,
              bottom: AppSpacing.lg,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_selectedIds.length} selected · ',
                        style: theme.textTheme.labelLarge,
                      ),
                      GestureDetector(
                        onTap: _deleteSelected,
                        child: Text(
                          'Delete',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


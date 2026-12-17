/// Domain entity representing an image stored in the journal.
class GalleryImage {
  const GalleryImage({
    required this.id,
    required this.path,
    required this.createdAt,
    required this.sizeBytes,
    this.entryId,
    this.entryTitle,
    this.entryDate,
  });

  final String id;
  final String path;
  final DateTime createdAt;
  final int sizeBytes;
  final String? entryId;
  final String? entryTitle;
  final DateTime? entryDate;
}


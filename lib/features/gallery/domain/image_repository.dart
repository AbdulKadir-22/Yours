import 'gallery_image.dart';

abstract interface class ImageRepository {
  Future<List<GalleryImage>> getAllImages();
  Future<void> deleteImages(List<String> ids);
}


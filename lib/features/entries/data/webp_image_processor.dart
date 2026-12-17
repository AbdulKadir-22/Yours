import '../../../core/storage/image_storage_service.dart';
import '../domain/image_processor.dart';

/// Compresses picked images to WebP (max 1600px, quality 80) and generates
/// 300px thumbnails via [ImageStorageService].
class WebPImageProcessor implements ImageProcessor {
  const WebPImageProcessor(this._storageService);

  final ImageStorageService _storageService;

  @override
  Future<String> process(String sourcePath) async {
    final stored = await _storageService.save(sourcePath);
    return stored.relativePath;
  }
}


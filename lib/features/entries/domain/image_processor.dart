/// Interface for processing picked images (e.g. WebP conversion, resizing, encryption).
/// TODO(storage): Implement WebP conversion and local encrypted storage.
abstract interface class ImageProcessor {
  Future<String> process(String sourcePath);
}


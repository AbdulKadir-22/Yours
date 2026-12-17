import '../domain/image_processor.dart';

/// No-op image processor for the UI-only phase.
/// TODO(storage): Replace with WebP conversion & local encrypted file storage.
class NoOpImageProcessor implements ImageProcessor {
  @override
  Future<String> process(String sourcePath) async => sourcePath;
}


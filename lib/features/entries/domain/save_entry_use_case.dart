import 'entries_repository.dart';
import 'image_processor.dart';
import 'journal_entry.dart';

/// Saves a journal entry after processing any attached images.
class SaveEntryUseCase {
  const SaveEntryUseCase({
    required EntriesRepository entriesRepository,
    required ImageProcessor imageProcessor,
  })  : _entriesRepository = entriesRepository,
        _imageProcessor = imageProcessor;

  final EntriesRepository _entriesRepository;
  final ImageProcessor _imageProcessor;

  Future<void> call(JournalEntry entry) async {
    final processedPaths = <String>[];
    for (final path in entry.imagePaths) {
      processedPaths.add(await _imageProcessor.process(path));
    }
    await _entriesRepository.saveEntry(
      entry.copyWith(imagePaths: processedPaths),
    );
  }
}


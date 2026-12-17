import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/journal_entry.dart';
import '../../domain/save_entry_use_case.dart';

final saveEntryUseCaseProvider = Provider<SaveEntryUseCase>((ref) {
  return SaveEntryUseCase(
    entriesRepository: ref.watch(entriesRepositoryProvider),
    imageProcessor: ref.watch(imageProcessorProvider),
  );
});

class EntriesNotifier extends AsyncNotifier<List<JournalEntry>> {
  @override
  Future<List<JournalEntry>> build() async {
    return ref.watch(entriesRepositoryProvider).getAllEntries();
  }

  Future<void> saveEntry(JournalEntry entry) async {
    await ref.read(saveEntryUseCaseProvider).call(entry);
    ref.invalidateSelf();
    await future;
  }

  Future<void> deleteEntry(String id) async {
    await ref.read(entriesRepositoryProvider).deleteEntry(id);
    ref.invalidateSelf();
    await future;
  }
}

final entriesProvider =
    AsyncNotifierProvider<EntriesNotifier, List<JournalEntry>>(
  EntriesNotifier.new,
);

/// Controls the font size in the NewEntryScreen editor.
class EditorFontSizeNotifier extends Notifier<double> {
  @override
  double build() => AppConstants.defaultEditorFontSize;

  void increase() {
    if (state < AppConstants.maxEditorFontSize) {
      state = state + 1;
    }
  }

  void decrease() {
    if (state > AppConstants.minEditorFontSize) {
      state = state - 1;
    }
  }
}

final editorFontSizeProvider =
    NotifierProvider<EditorFontSizeNotifier, double>(
  EditorFontSizeNotifier.new,
);


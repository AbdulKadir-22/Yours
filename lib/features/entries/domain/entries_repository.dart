import 'journal_entry.dart';

/// Repository interface for journal entries.
abstract interface class EntriesRepository {
  Future<List<JournalEntry>> getAllEntries();
  Future<JournalEntry?> getEntryById(String id);
  Future<void> saveEntry(JournalEntry entry);
  Future<void> deleteEntry(String id);
}


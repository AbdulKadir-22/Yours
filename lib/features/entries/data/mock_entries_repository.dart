import '../domain/entries_repository.dart';
import '../domain/journal_entry.dart';

/// In-memory mock implementation of [EntriesRepository] seeded with 12 realistic entries
/// across the last 3 weeks (including a 5-day streak ending today).
class MockEntriesRepository implements EntriesRepository {
  MockEntriesRepository() {
    final now = DateTime.now();
    DateTime daysAgo(int days, {int hour = 20, int minute = 15}) {
      final d = now.subtract(Duration(days: days));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    _entries.addAll([
      JournalEntry(
        id: 'e1',
        date: daysAgo(0, hour: 9, minute: 30),
        title: 'Trip to Kyoto',
        body:
            'Walked through Arashiyama at dawn before the crowds arrived. The bamboo grove felt like another world with [[char:c1|Aiko]] and [[char:c2|Dad]].',
        characterIds: const ['c1', 'c2'],
      ),
      JournalEntry(
        id: 'e2',
        date: daysAgo(1, hour: 21, minute: 10),
        title: 'Late Rain & Oolong Tea',
        body:
            'Spent the evening clearing out old notebooks and listening to thunder roll over the bay. [[char:c3|Aiden]] called to check in.',
        characterIds: const ['c3'],
      ),
      JournalEntry(
        id: 'e3',
        date: daysAgo(2, hour: 10, minute: 45),
        title: 'Morning Pottery Class',
        body:
            'Finally centered a stoneware bowl without the walls collapsing on the wheel. Small wins feel huge lately.',
      ),
      JournalEntry(
        id: 'e4',
        date: daysAgo(3, hour: 19, minute: 20),
        title: 'Coffee with Kenji',
        body:
            'Met [[char:c5|Kenji]] near the station. He gave me honest feedback on the architecture proposal and reminded me to keep things simple.',
        characterIds: const ['c5'],
      ),
      JournalEntry(
        id: 'e5',
        date: daysAgo(4, hour: 22, minute: 0),
        title: 'Midnight Sketches',
        body:
            'Triedinked thumbnails for the new cover layout. Listening to ambient piano while the city quieted down.',
      ),
      JournalEntry(
        id: 'e6',
        date: daysAgo(6, hour: 18, minute: 30),
        title: 'Sunday Dinner at Mom’s',
        body:
            '[[char:c6|Mom]] made her slow-simmered broth. [[char:c2|Dad]] and [[char:c3|Aiden]] argued over old chess games.',
        characterIds: const ['c6', 'c2', 'c3'],
      ),
      JournalEntry(
        id: 'e7',
        date: daysAgo(8, hour: 13, minute: 15),
        title: 'Sprint Retro & Relief',
        body:
            'Wrapped up the release with [[char:c4|Maya]]. Having a calm teammate makes all the difference when deadlines tighten.',
        characterIds: const ['c4'],
      ),
      JournalEntry(
        id: 'e8',
        date: daysAgo(10, hour: 8, minute: 50),
        title: 'Foggy Pier Walk',
        body:
            'Left the phone in my pocket and just watched the ferries come in. Need more mornings like this.',
      ),
      JournalEntry(
        id: 'e9',
        date: daysAgo(13, hour: 20, minute: 40),
        title: 'Bookstore Find',
        body:
            'Picked up a worn paperback on Japanese joinery. [[char:c1|Aiko]] recommended it months ago.',
        characterIds: const ['c1'],
      ),
      JournalEntry(
        id: 'e10',
        date: daysAgo(15, hour: 17, minute: 5),
        title: 'Fixing the Old Bike',
        body:
            'Replaced the brake cables and trued the rear wheel. Hands covered in grease, head completely clear.',
      ),
      JournalEntry(
        id: 'e11',
        date: daysAgo(18, hour: 21, minute: 30),
        title: 'Catching Up with Liam',
        body:
            'Long voice note from [[char:c7|Liam]] about his move to Lisbon. Glad he’s settling in.',
        characterIds: const ['c7'],
      ),
      JournalEntry(
        id: 'e12',
        date: daysAgo(20, hour: 19, minute: 0),
        title: 'Quiet Reset',
        body:
            'Cleaned the desk, watered the monstera, and wrote down three intentions for the month.',
      ),
    ]);
  }

  final List<JournalEntry> _entries = [];

  @override
  Future<List<JournalEntry>> getAllEntries() async {
    final copy = List<JournalEntry>.from(_entries)
      ..sort((a, b) => b.date.compareTo(a.date));
    return copy;
  }

  @override
  Future<JournalEntry?> getEntryById(String id) async {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  @override
  Future<void> saveEntry(JournalEntry entry) async {
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      _entries[index] = entry;
    } else {
      _entries.insert(0, entry);
    }
  }

  @override
  Future<void> deleteEntry(String id) async {
    _entries.removeWhere((e) => e.id == id);
  }
}


import 'package:diary/features/entries/presentation/widgets/mention_text_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Mention parsing helpers', () {
    test('parseMentions extracts all character tokens', () {
      const text = 'Met [[char:c1|Aiko]] and [[char:c2|Dad]] at the park.';
      final matches = parseMentions(text);

      expect(matches.length, 2);
      expect(matches[0].characterId, 'c1');
      expect(matches[0].characterName, 'Aiko');
      expect(matches[1].characterId, 'c2');
      expect(matches[1].characterName, 'Dad');
    });

    test('stripMentionMarkup replaces tokens with @Name', () {
      const text = 'Coffee with [[char:c5|Kenji]] today.';
      expect(stripMentionMarkup(text), 'Coffee with @Kenji today.');
    });

    test('detectMentionQuery detects active @query at cursor', () {
      const text = 'Walking with @ai';
      final query = detectMentionQuery(text, text.length);

      expect(query, isNotNull);
      expect(query!.start, 13);
      expect(query.end, 16);
      expect(query.query, 'ai');
    });

    test('detectMentionQuery returns null when preceded by non-whitespace', () {
      const text = 'email@domain';
      final query = detectMentionQuery(text, text.length);
      expect(query, isNull);
    });

    test('replaceMentionQuery inserts token and moves cursor', () {
      const text = 'Walking with @ai';
      final active = detectMentionQuery(text, text.length)!;
      final updated = replaceMentionQuery(
        text: text,
        activeQuery: active,
        characterId: 'c1',
        characterName: 'Aiko',
      );

      expect(updated.text, 'Walking with [[char:c1|Aiko]] ');
      expect(updated.selection.baseOffset, updated.text.length);
    });
  });
}


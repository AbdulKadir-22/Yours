import 'package:flutter/material.dart';

/// Represents a parsed `@` mention token in the editor text.
class MentionMatch {
  const MentionMatch({
    required this.start,
    required this.end,
    required this.characterId,
    required this.characterName,
  });

  final int start;
  final int end;
  final String characterId;
  final String characterName;
}

/// Active `@query` being typed at the cursor.
class ActiveMentionQuery {
  const ActiveMentionQuery({
    required this.start,
    required this.end,
    required this.query,
  });

  final int start;
  final int end;
  final String query;
}

final RegExp _mentionPattern = RegExp(r'\[\[char:([^|\]]+)\|([^\]]+)\]\]');

/// Parses all `[[char:<id>|<name>]]` tokens in [text].
List<MentionMatch> parseMentions(String text) {
  return _mentionPattern.allMatches(text).map((m) {
    return MentionMatch(
      start: m.start,
      end: m.end,
      characterId: m.group(1)!,
      characterName: m.group(2)!,
    );
  }).toList();
}

/// Replaces `[[char:<id>|<name>]]` markup with `@<name>` for plain-text previews.
String stripMentionMarkup(String text) {
  return text.replaceAllMapped(_mentionPattern, (m) => '@${m.group(2)}');
}

/// Detects if the cursor is currently inside an `@query` token.
ActiveMentionQuery? detectMentionQuery(String text, int cursorOffset) {
  if (cursorOffset < 0 || cursorOffset > text.length) return null;

  final beforeCursor = text.substring(0, cursorOffset);
  final atIndex = beforeCursor.lastIndexOf('@');
  if (atIndex == -1) return null;

  // Ensure '@' is at start of text or preceded by whitespace.
  if (atIndex > 0 && !RegExp(r'\s').hasMatch(beforeCursor[atIndex - 1])) {
    return null;
  }

  final query = beforeCursor.substring(atIndex + 1);
  if (query.contains(RegExp(r'\s'))) return null;

  return ActiveMentionQuery(
    start: atIndex,
    end: cursorOffset,
    query: query,
  );
}

/// Replaces an active `@query` range with `@<name> ` so TextSpan length
/// always matches controller.text.length.
TextEditingValue replaceMentionQuery({
  required String text,
  required ActiveMentionQuery activeQuery,
  required String characterId,
  required String characterName,
}) {
  final token = '@$characterName ';
  final newText = text.replaceRange(
    activeQuery.start,
    activeQuery.end,
    token,
  );
  final newOffset = activeQuery.start + token.length;
  return TextEditingValue(
    text: newText,
    selection: TextSelection.collapsed(offset: newOffset),
  );
}

/// Custom [TextEditingController] that renders `@Name` mentions
/// with a distinct white underlined style while preserving exact text length.
class MentionTextController extends TextEditingController {
  MentionTextController({super.text});

  static final RegExp _atMentionRegex = RegExp(r'@[A-Za-z0-9_]+');

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final matches = _atMentionRegex.allMatches(text).toList();
    if (matches.isEmpty) {
      return TextSpan(text: text, style: style);
    }

    final mentionStyle = (style ?? const TextStyle()).copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      decoration: TextDecoration.underline,
      decorationColor: Theme.of(context).colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );

    final children = <InlineSpan>[];
    var currentIndex = 0;

    for (final match in matches) {
      if (match.start > currentIndex) {
        children.add(TextSpan(
          text: text.substring(currentIndex, match.start),
          style: style,
        ));
      }
      children.add(TextSpan(
        text: text.substring(match.start, match.end),
        style: mentionStyle,
      ));
      currentIndex = match.end;
    }

    if (currentIndex < text.length) {
      children.add(TextSpan(
        text: text.substring(currentIndex),
        style: style,
      ));
    }

    return TextSpan(style: style, children: children);
  }
}


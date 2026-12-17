import 'package:flutter/foundation.dart';

/// Immutable journal entry entity.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.date,
    required this.title,
    required this.body,
    this.characterIds = const [],
    this.imagePaths = const [],
  });

  final String id;
  final DateTime date;
  final String title;
  final String body;
  final List<String> characterIds;
  final List<String> imagePaths;

  JournalEntry copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? body,
    List<String>? characterIds,
    List<String>? imagePaths,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      body: body ?? this.body,
      characterIds: characterIds ?? this.characterIds,
      imagePaths: imagePaths ?? this.imagePaths,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JournalEntry &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date == other.date &&
          title == other.title &&
          body == other.body &&
          listEquals(characterIds, other.characterIds) &&
          listEquals(imagePaths, other.imagePaths);

  @override
  int get hashCode => Object.hash(
        id,
        date,
        title,
        body,
        Object.hashAll(characterIds),
        Object.hashAll(imagePaths),
      );
}


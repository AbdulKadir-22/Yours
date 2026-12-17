import 'package:flutter/foundation.dart';

/// Immutable character entity representing a person in the user's story.
class Character {
  const Character({
    required this.id,
    required this.name,
    required this.relation,
    this.photoPath,
    this.birthday,
    this.metOn,
    this.notes = '',
    this.entryIds = const [],
  });

  final String id;
  final String name;
  final String relation;
  final String? photoPath;
  final DateTime? birthday;
  final DateTime? metOn;
  final String notes;
  final List<String> entryIds;

  Character copyWith({
    String? id,
    String? name,
    String? relation,
    String? photoPath,
    bool clearPhoto = false,
    DateTime? birthday,
    bool clearBirthday = false,
    DateTime? metOn,
    bool clearMetOn = false,
    String? notes,
    List<String>? entryIds,
  }) {
    return Character(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      birthday: clearBirthday ? null : (birthday ?? this.birthday),
      metOn: clearMetOn ? null : (metOn ?? this.metOn),
      notes: notes ?? this.notes,
      entryIds: entryIds ?? this.entryIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Character &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          relation == other.relation &&
          photoPath == other.photoPath &&
          birthday == other.birthday &&
          metOn == other.metOn &&
          notes == other.notes &&
          listEquals(entryIds, other.entryIds);

  @override
  int get hashCode => Object.hash(
        id,
        name,
        relation,
        photoPath,
        birthday,
        metOn,
        notes,
        Object.hashAll(entryIds),
      );
}


import 'package:flutter/material.dart';

class GameCard {
  final int id;
  final int value;
  final String emoji;
  bool isFlipped;
  bool isMatched;

  GameCard({
    required this.id,
    required this.value,
    required this.emoji,
    this.isFlipped = false,
    this.isMatched = false,
  });

  GameCard copyWith({
    int? id,
    int? value,
    String? emoji,
    bool? isFlipped,
    bool? isMatched,
  }) {
    return GameCard(
      id: id ?? this.id,
      value: value ?? this.value,
      emoji: emoji ?? this.emoji,
      isFlipped: isFlipped ?? this.isFlipped,
      isMatched: isMatched ?? this.isMatched,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameCard && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'GameCard(id: $id, value: $value, emoji: $emoji, isFlipped: $isFlipped, isMatched: $isMatched)';
  }
}

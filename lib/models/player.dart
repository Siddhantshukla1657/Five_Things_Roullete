/// A participant in a Five Things Roulette session.
class Player {
  const Player({
    required this.id,
    required this.name,
    this.colorIndex = 0,
    this.emoji = '✨',
  });

  final String id;
  final String name;
  final int colorIndex;
  final String emoji;

  Player copyWith({
    String? id,
    String? name,
    int? colorIndex,
    String? emoji,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      colorIndex: colorIndex ?? this.colorIndex,
      emoji: emoji ?? this.emoji,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorIndex': colorIndex,
        'emoji': emoji,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
      emoji: (json['emoji'] as String?) ?? '✨',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Player &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          colorIndex == other.colorIndex &&
          emoji == other.emoji;

  @override
  int get hashCode => Object.hash(id, name, colorIndex, emoji);

  @override
  String toString() => 'Player(id: $id, name: $name)';
}

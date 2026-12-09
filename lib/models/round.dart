import 'round_prompts.dart';

/// A single drawn round: [speakerId] says [count] things [promptPhrase] [targetId].
class Round {
  const Round({
    required this.number,
    required this.speakerId,
    required this.targetId,
    required this.count,
    this.promptPhrase = RoundPrompts.defaultPhrase,
  });

  final int number;
  final String speakerId;
  final String targetId;
  final int count;
  final String promptPhrase;

  /// Canonical combination key: unique by (speaker, target, promptPhrase),
  /// independent of [count].
  String get key => combinationKey(speakerId, targetId, promptPhrase);

  static String combinationKey(
    String speakerId,
    String targetId,
    String promptPhrase,
  ) =>
      '$speakerId|$targetId|$promptPhrase';

  Map<String, dynamic> toJson() => {
        'number': number,
        'speakerId': speakerId,
        'targetId': targetId,
        'count': count,
        'promptPhrase': promptPhrase,
      };

  factory Round.fromJson(Map<String, dynamic> json) {
    return Round(
      number: (json['number'] as num).toInt(),
      speakerId: json['speakerId'] as String,
      targetId: json['targetId'] as String,
      count: (json['count'] as num).toInt(),
      promptPhrase:
          (json['promptPhrase'] as String?) ?? RoundPrompts.defaultPhrase,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Round &&
          runtimeType == other.runtimeType &&
          number == other.number &&
          speakerId == other.speakerId &&
          targetId == other.targetId &&
          count == other.count &&
          promptPhrase == other.promptPhrase;

  @override
  int get hashCode =>
      Object.hash(number, speakerId, targetId, count, promptPhrase);

  @override
  String toString() =>
      'Round(#$number: $speakerId -> $targetId [$promptPhrase] x$count)';
}

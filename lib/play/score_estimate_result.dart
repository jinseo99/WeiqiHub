import 'package:flutter/widgets.dart';
import 'package:wqhub/wq/wq.dart' as wq;

@immutable
class ScoreEstimateResult {
  final wq.Color winner;
  final double scoreLead;
  final double komi;
  final int black_territory;
  final int white_territory;
  final int black_capture_count;
  final int white_capture_count;
  final List<List<wq.Ownership?>> ownership;

  const ScoreEstimateResult(
      {required this.winner,
      required this.scoreLead,
      required this.komi,
      required this.ownership,
      required this.black_territory,
      required this.white_territory,
      required this.black_capture_count,
      required this.white_capture_count});

  @override
  int get hashCode => Object.hash(winner, scoreLead, ownership, black_territory,
      white_territory, black_capture_count, white_capture_count);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is ScoreEstimateResult &&
        other.winner == winner &&
        other.scoreLead == scoreLead &&
        other.ownership == ownership &&
        other.black_territory == black_territory &&
        other.black_capture_count == black_capture_count &&
        other.white_capture_count == white_capture_count &&
        other.white_territory == white_territory;
  }
}

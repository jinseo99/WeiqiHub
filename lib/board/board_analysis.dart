import 'dart:math';

import 'package:extension_type_unions/extension_type_unions.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/widgets.dart';
import 'package:wqhub/board/board.dart';
import 'package:wqhub/board/board_annotation.dart';
import 'package:wqhub/katago/katago_analysis.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class BoardAnalysis extends StatefulWidget {
  final Stream<KataGoAnalysis> analysisStream;
  final bool isStats;
  final int boardSize;
  final Board child;

  const BoardAnalysis(
      {super.key,
      required this.analysisStream,
      required this.isStats,
      required this.boardSize,
      required this.child});

  @override
  State<BoardAnalysis> createState() => _BoardAnalysisState();
}

class _BoardAnalysisState extends State<BoardAnalysis> {
  IMapOfSets<wq.Point, Annotation>? _annotations;
  final int maxAlpha = 240;
  final double alphaFactor = 5.0;
  final double redHue = _rgbToHue(255, 0, 0);
  final double greenHue = _rgbToHue(0, 255, 0);
  final double cyanHue = _rgbToHue(0, 255, 255);
  final double minPlayoutRatioForStats = 0.1;
  final double saturation = 1.0;
  final double brightness = 0.85;

  static double _rgbToHue(int r, int g, int b) {
    final hsb = HSVColor.fromColor(Color.fromARGB(255, r, g, b));
    return hsb.hue / 360.0; // normalized to [0,1]
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<KataGoAnalysis>(
      stream: widget.analysisStream,
      builder: (context, snap) {
        if (snap.data != null && snap.data!.infoList.isNotEmpty) {
          if (widget.isStats) {
            statistics(snap.data!.infoList, snap.data!.rootInfo);
          } else {
            policy(snap.data!.infoList);
          }
        } else {
          _annotations = null;
        }
        return Board(
          size: widget.child.size,
          settings: widget.child.settings,
          onPointClicked: widget.child.onPointClicked,
          turn: widget.child.turn,
          stones: widget.child.stones,
          annotations: widget.child.annotations,
          policyAnnotations: _annotations,
          confirmTap: widget.child.confirmTap,
        );
      },
    );
  }

  void statistics(List<Info> infoList, RootInfo rootInfo) {
    _annotations = IMapOfSets.empty();

    int minAlpha = 20;

    int maxPlayouts = 0;
    double maxWinrate = 0;
    double minWinrate = 1.0;

    for (final info in infoList) {
      if (info.winrate == null || info.scoreLead == null) continue;
      if (info.visits > maxPlayouts) maxPlayouts = info.visits;
      if (info.winrate! > maxWinrate) maxWinrate = info.winrate!;
      if (info.winrate! < minWinrate) minWinrate = info.winrate!;
    }

    for (var info in infoList) {
      if (info.move == null) continue;
      final pt = wq.parseGtpPoint(info.move!, widget.boardSize);
      if (pt == null || pt.$1 == -1) continue;
      final (i, j) = pt;
      if (widget.child.annotations.containsKey((i, j))) continue;
      if (info.winrate == null || info.scoreLead == null || info.visits == 0)
        continue;
      int visits = info.visits;
      double winrate = info.winrate!;
      double scoreLead = info.scoreLead!;
      bool isBestMove = info == infoList.first;
      double percentPlayouts = visits / maxPlayouts;
      double hue;
      if (isBestMove) {
        hue = cyanHue;
      } else {
        double fraction = percentPlayouts * 2;
        if (fraction < 1) {
          fraction = pow(fraction * fraction, 1 / 3) / 2;
        } else {
          fraction = 1 - sqrt(2 - fraction) / 2;
        }
        hue = redHue + (greenHue - redHue) * fraction;
      }
      double alpha = minAlpha +
          (maxAlpha - minAlpha) *
              max(
                0,
                (log(percentPlayouts) / alphaFactor) + 1,
              );

      Color color = _hsbToColor(hue, saturation, brightness, alpha.toInt());

      _annotations = _annotations?.add(
          (i, j),
          Annotation(
              type: AnnotationShape.stats.u21,
              color: color,
              stats: percentPlayouts > minPlayoutRatioForStats
                  ? (visits: visits, winrate: winrate, scoreLead: scoreLead)
                  : null));
    }
  }

  void policy(List<Info> infoList) {
    _annotations = IMapOfSets.empty();

    double maxPolicy = infoList.map((m) => m.prior ?? 0.0).reduce(max);
    int minAlpha = 32;
    for (var info in infoList) {
      if (info.move == null) continue;
      final pt = wq.parseGtpPoint(info.move!, widget.boardSize);
      if (pt == null || pt.$1 == -1) continue;
      final (i, j) = pt;
      if (widget.child.annotations.containsKey((i, j))) continue;
      if (info.prior == null || info.prior! <= 0) continue;
      double policy = info.prior!;
      double percent = policy / maxPolicy;
      double hue;
      if (policy == maxPolicy) {
        hue = cyanHue;
      } else {
        double fraction = percent * 2;
        if (fraction < 1) {
          fraction = pow(fraction * fraction, 1 / 3) / 2;
        } else {
          fraction = 1 - sqrt(2 - fraction) / 2;
        }
        hue = redHue + (greenHue - redHue) * fraction;
      }
      double alpha = minAlpha +
          (maxAlpha - minAlpha) * max(0, (log(percent) / alphaFactor + 1));

      Color color = _hsbToColor(hue, saturation, brightness, alpha.toInt());
      _annotations = _annotations?.add(
          (i, j),
          Annotation(
              type: AnnotationShape.policy.u21, color: color, policy: policy));
    }
  }

  Color _hsbToColor(
      double hue, double saturation, double brightness, int alpha) {
    final hsv =
        HSVColor.fromAHSV(alpha / 255.0, hue * 360, saturation, brightness);
    return hsv.toColor();
  }
}

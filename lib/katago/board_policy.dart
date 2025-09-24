import 'dart:math';

import 'package:extension_type_unions/extension_type_unions.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/widgets.dart';
import 'package:wqhub/board/board.dart';
import 'package:wqhub/board/board_annotation.dart';
import 'package:wqhub/katago/katago_analysis.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class BoardPolicy extends StatefulWidget {
  final Stream<KataGoAnalysis> analysisStream;
  final int boardSize;
  final Board child;

  const BoardPolicy(
      {super.key,
      required this.analysisStream,
      required this.boardSize,
      required this.child});

  @override
  State<BoardPolicy> createState() => _BoardPolicyState();
}

class _BoardPolicyState extends State<BoardPolicy> {
  IMapOfSets<wq.Point, Annotation>? _policyAnnotations;
  final int minAlpha = 32;
  final int maxAlpha = 240;
  final double alphaFactor = 5.0;
  final double redHue = _rgbToHue(255, 0, 0);
  final double greenHue = _rgbToHue(0, 255, 0);
  final double cyanHue = _rgbToHue(0, 255, 255);

  static double _rgbToHue(int r, int g, int b) {
    final hsb = HSVColor.fromColor(Color.fromARGB(255, r, g, b));
    return hsb.hue / 360.0; // normalized to [0,1]
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<KataGoAnalysis>(
      stream: widget.analysisStream,
      builder: (context, snap) {
        if (snap.data != null) {
          policy(snap.data!.infoList);
        }
        return Board(
          size: widget.child.size,
          settings: widget.child.settings,
          onPointClicked: widget.child.onPointClicked,
          turn: widget.child.turn,
          stones: widget.child.stones,
          annotations: widget.child.annotations,
          policyAnnotations: _policyAnnotations,
          confirmTap: widget.child.confirmTap,
        );
      },
    );
  }

  void policy(List<Info> infoList) {
    if (infoList.isEmpty) return;
    _policyAnnotations = IMapOfSets.empty();

    double maxPolicy = infoList.map((m) => m.prior ?? 0.0).reduce(max);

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
      const double saturation = 1.0;
      const double brightness = 0.85;
      double alpha = minAlpha +
          (maxAlpha - minAlpha) * max(0, (log(percent) / alphaFactor + 1));

      Color color = _hsbToColor(hue, saturation, brightness, alpha.toInt());
      _policyAnnotations = _policyAnnotations?.add(
          (i, j),
          Annotation(type: AnnotationShape.policy.u21, color: color, stats: (
            visits: info.visits,
            winrate: info.winrate ?? 0.0,
            scoreLead: info.scoreLead ?? 0.0
          )));
    }
  }

  Color _hsbToColor(
      double hue, double saturation, double brightness, int alpha) {
    final hsv =
        HSVColor.fromAHSV(alpha / 255.0, hue * 360, saturation, brightness);
    return hsv.toColor();
  }

  Color colorFromPriorHSV(double prior) {
    final p = prior.clamp(0.0, 1.0);
    // Hue from yellow (60) to red (0)
    final hue = 60 - 60 * p;
    final saturation = 1.0;
    final value = 1.0;
    final alpha = 0.5;

    final hsv = HSVColor.fromAHSV(alpha, hue, saturation, value);
    return hsv.toColor();
  }
}

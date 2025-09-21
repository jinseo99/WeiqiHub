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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<KataGoAnalysis>(
      stream: widget.analysisStream,
      builder: (context, snap) {
        if (snap.data != null) {
          _policyAnnotations = _policyFromInfoList(snap.data!.infoList);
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

  IMapOfSets<wq.Point, Annotation> _policyFromInfoList(List<Info> infoList) {
    IMapOfSets<wq.Point, Annotation> annotations = IMapOfSets.empty();
    for (var info in infoList) {
      if (info.move == null) continue;
      final pt = wq.parseGtpPoint(info.move!, widget.boardSize);
      if (pt == null || pt.$1 == -1) continue;
      final (i, j) = pt;
      if (widget.child.annotations.containsKey((i, j))) continue;
      var color = colorFromPriorHSV(info.prior ?? 0.0);

      annotations = annotations.add((i, j),
          (type: AnnotationShape.policy.u21, color: color, thickness: null));
    }
    return annotations;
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

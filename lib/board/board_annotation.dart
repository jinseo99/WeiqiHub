import 'package:flutter/material.dart';
import 'package:extension_type_unions/extension_type_unions.dart';

enum AnnotationShape {
  dot,
  circle,
  square,
  cross,
  triangle,
  territory,
  variation,
  policy,
  stats,
}

typedef Stats = ({int visits, double winrate, double scoreLead});

String formatNumber(int value) {
  if (value >= 1e6) {
    return "${(value / 1e6).toStringAsFixed(2)}M";
  } else if (value >= 1e3) {
    return "${(value / 1e3).toStringAsFixed(1)}k";
  } else {
    return value.toStringAsFixed(0);
  }
}

class Annotation {
  final Union2<AnnotationShape, String> type;
  final Color color;
  final double? thickness;
  final double? policy;
  final Stats? stats;

  const Annotation({
    required this.type,
    required this.color,
    this.thickness,
    this.policy,
    this.stats,
  });
}

extension AnnotationChecks on Annotation {
  bool get isShape => this.type.split((shape) => true, (text) => false);
  bool get isText => this.type.split((shape) => false, (text) => true);
}

class BoardAnnotation extends StatelessWidget {
  const BoardAnnotation({super.key, required this.annotation});

  final Annotation annotation;

  @override
  Widget build(BuildContext context) => annotation.type.split(
      (shape) => CustomPaint(
            painter: _AnnotationShapePainter(
                shape: shape,
                color: annotation.color,
                thickness: annotation.thickness ?? 1.0,
                policy: annotation.policy,
                stats: annotation.stats),
          ),
      (text) => FittedBox(
            fit: BoxFit.fitHeight,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: annotation.color),
            ),
          ));
}

class _AnnotationShapePainter extends CustomPainter {
  _AnnotationShapePainter(
      {required this.shape,
      required this.color,
      this.thickness,
      this.policy,
      this.stats});

  final AnnotationShape shape;
  final Color color;
  double? thickness;
  double? policy;
  Stats? stats;

  @override
  void paint(Canvas canvas, Size size) {
    switch (shape) {
      case AnnotationShape.dot:
        final center = Offset(size.width / 2, size.height / 2);
        final paint = Paint()
          ..style = PaintingStyle.fill
          ..color = color;
        canvas.drawCircle(center, size.width / 6, paint);
      case AnnotationShape.circle:
        final center = Offset(size.width / 2, size.height / 2);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width / 16
          ..color = color;
        canvas.drawCircle(center, size.width / 3.5, paint);
      case AnnotationShape.square:
        final center = Offset(size.width / 2, size.height / 2);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width / 16
          ..color = color;
        canvas.drawRect(
            Rect.fromCenter(
              center: center,
              width: size.width / 2,
              height: size.height / 2,
            ),
            paint);
      case AnnotationShape.cross:
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width / 16
          ..color = color;
        final offset = size.width / 4;
        canvas.drawLine(Offset(offset, offset),
            Offset(size.width - offset, size.height - offset), paint);
        canvas.drawLine(Offset(size.width - offset, offset),
            Offset((offset), size.height - offset), paint);
      case AnnotationShape.triangle:
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width / 16
          ..color = color;
        final offset = size.width / 4;
        final path = Path();
        path.moveTo(size.width / 2, offset);
        path.lineTo(size.width - offset, size.height - offset);
        path.lineTo(offset, size.height - offset);
        path.close();
        canvas.drawPath(path, paint);
      case AnnotationShape.territory:
        final center = Offset(size.width / 2, size.height / 2);
        final paint = Paint()
          ..style = PaintingStyle.fill
          ..color = color;
        canvas.drawRect(
            Rect.fromCenter(
              center: center,
              width: thickness! * size.width / 2.5,
              height: thickness! * size.height / 2.5,
            ),
            paint);
      case AnnotationShape.variation:
        final paint = Paint()
          ..style = PaintingStyle.fill
          ..color = color;
        final side = size.height / 4;
        final path = Path();
        path.lineTo(0, side);
        path.lineTo(side, 0);
        path.close();
        canvas.drawPath(path, paint);

      case AnnotationShape.policy:
        final center = Offset(size.width / 2, size.height / 2);
        final paint = Paint()
          ..style = PaintingStyle.fill
          ..color = color;
        canvas.drawCircle(center, size.width / 3, paint);
        if (policy != null) {
          final textPainter = TextPainter(
            text: TextSpan(
              text: (policy! * 100).toStringAsFixed(1),
              style: TextStyle(
                color: Colors.black,
                fontSize: size.width / 4,
                fontWeight: FontWeight.bold,
              ),
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
          );
          textPainter.layout(
            minWidth: 0,
            maxWidth: size.width,
          );
          final offset = Offset(
            center.dx - textPainter.width / 2,
            center.dy - textPainter.height / 2,
          );
          textPainter.paint(canvas, offset);
        }
      case AnnotationShape.stats:
        final center = Offset(size.width / 2, size.height / 2);
        final paint = Paint()
          ..style = PaintingStyle.fill
          ..color = color;
        canvas.drawCircle(center, size.width / 2, paint);
        if (stats != null) {
          final textPainter = TextPainter(
            text: TextSpan(
              text:
                  '${formatNumber(stats!.visits)}\n${(stats!.winrate * 100).toStringAsFixed(1)}%\n${stats!.scoreLead.toStringAsFixed(2)}',
              style: TextStyle(
                color: Colors.black,
                fontSize: size.width / 4,
                fontWeight: FontWeight.bold,
              ),
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
          );
          textPainter.layout(
            minWidth: 0,
            maxWidth: size.width,
          );
          final offset = Offset(
            center.dx - textPainter.width / 2,
            center.dy - textPainter.height / 2,
          );
          textPainter.paint(canvas, offset);
        }
    }
  }

  @override
  bool shouldRepaint(_AnnotationShapePainter oldDelegate) => false;
}

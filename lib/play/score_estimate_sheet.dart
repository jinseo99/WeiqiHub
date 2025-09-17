import 'package:flutter/material.dart';
import 'package:wqhub/play/score_estimate_result.dart';
import 'package:wqhub/turn_icon.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class ScoreEstimateSheet extends StatelessWidget {
  final ScoreEstimateResult result;
  final String? black_username;
  final String? white_username;
  final bool compact;
  final Function() onClose;

  const ScoreEstimateSheet({
    super.key,
    required this.result,
    required this.black_username,
    required this.white_username,
    required this.onClose,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final double paddingV = compact ? 2.0 : 8.0;
    final double spacing = compact ? 4.0 : 12.0;
    final double fontSize = compact ? 14.0 : 18.0;
    final double subFontSize = compact ? 11.0 : 14.0;

    return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 500),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.all(compact ? 0 : 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: spacing),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: result.scoreLead == 0
                              ? 'Draw'
                              : '${result.winner.toString()} +${result.scoreLead}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: fontSize),
                        ),
                        TextSpan(
                          text: '(komi ${result.komi})',
                          style: TextStyle(
                              fontSize: subFontSize,
                              color: const Color.fromARGB(255, 96, 96, 96)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: spacing),
                  // Table
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade300),
                    columnWidths: const {
                      0: FlexColumnWidth(1),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1),
                    },
                    children: [
                      TableRow(
                        decoration:
                            const BoxDecoration(color: Color(0xFFEFEFEF)),
                        children: [
                          _buildPlayerCell(
                              username: black_username ?? "Black",
                              color: wq.Color.black,
                              paddingV: paddingV,
                              compact: compact),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                                vertical: 8.0, horizontal: 6.0),
                            child: SizedBox(),
                          ),
                          _buildPlayerCell(
                              username: white_username ?? "White",
                              color: wq.Color.white,
                              paddingV: paddingV,
                              compact: compact),
                        ],
                      ),
                      TableRow(
                        children: [
                          _buildCenterCell(
                              '${result.black_territory}', paddingV,
                              compact: compact),
                          _buildCenterCell('Territory', paddingV,
                              bold: true, compact: compact),
                          _buildCenterCell(
                              '${result.white_territory}', paddingV,
                              compact: compact),
                        ],
                      ),
                      TableRow(
                        children: [
                          _buildCenterCell(
                              '${result.white_capture_count}', paddingV,
                              compact: compact),
                          _buildCenterCell('Captures', paddingV,
                              bold: true, compact: compact),
                          _buildCenterCell(
                              '${result.black_capture_count}', paddingV,
                              compact: compact),
                        ],
                      ),
                      TableRow(
                        decoration:
                            const BoxDecoration(color: Color(0xFFEFEFEF)),
                        children: [
                          _buildCenterCell(
                              '${result.black_territory + result.white_capture_count}',
                              paddingV,
                              compact: compact),
                          _buildCenterCell('Total', paddingV,
                              bold: true, compact: compact),
                          _buildCenterCell(
                              '${result.white_territory + result.black_capture_count + result.komi}',
                              paddingV,
                              compact: compact),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // X button top-right
            Positioned(
              right: 8,
              top: compact ? 0 : 4,
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onClose,
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 4 : 8),
                    child: Icon(
                      Icons.close,
                      size: compact ? 24 : 32,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ));
  }

  Widget _buildPlayerCell(
      {required String username,
      required wq.Color color,
      required double paddingV,
      bool compact = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: paddingV, horizontal: 6),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (color == wq.Color.black) TurnIcon(color: color),
            SizedBox(width: compact ? 2 : 4),
            Flexible(
              child: Text(
                username,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (color == wq.Color.white) ...[
              SizedBox(width: compact ? 2 : 4),
              TurnIcon(color: color),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCenterCell(String text, double paddingV,
      {bool compact = false, bool bold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: paddingV, horizontal: 6.0),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: compact ? 12 : 16),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:wqhub/katago/katago.dart';
import 'package:wqhub/katago/katago_analysis.dart';

class WinrateBar extends StatefulWidget {
  final KataGo katago;
  final bool horizontal;

  const WinrateBar({
    super.key,
    required this.katago,
    this.horizontal = false,
  });

  @override
  State<WinrateBar> createState() => _WinrateBarState();
}

class _WinrateBarState extends State<WinrateBar> {
  double _currentWinrate = 0.5;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<KataGoAnalysis>(
      stream: widget.katago.analysisStream,
      builder: (context, snap) {
        if (snap.data != null && snap.data!.rootInfo.blackWinrate != null) {
          _currentWinrate = snap.data!.rootInfo.blackWinrate!;
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            return Container(
              width: widget.horizontal ? double.infinity : 16,
              height: widget.horizontal ? 16 : double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.grey.shade600, width: 1.5),
                color: Colors.grey.shade300,
              ),
              child: widget.horizontal
                  ? Row(
                      children: [
                        // Black portion
                        Expanded(
                          flex: (_currentWinrate * 1000).round(),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.black87, Colors.black54],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        // White portion
                        Expanded(
                          flex: ((1 - _currentWinrate) * 1000).round(),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.grey.shade200,
                                  Colors.grey.shade300
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        // Black portion
                        Expanded(
                          flex: (_currentWinrate * 1000).round(),
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.black87, Colors.black54],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        // White portion
                        Expanded(
                          flex: ((1 - _currentWinrate) * 1000).round(),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.grey.shade200,
                                  Colors.grey.shade300
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

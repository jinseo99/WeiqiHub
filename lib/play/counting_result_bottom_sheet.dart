import 'package:flutter/material.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class CountingResultBottomSheet extends StatelessWidget {
  final wq.Color? winner;
  final double? scoreLead;
  final Function() onAccept;
  final Function()? onReject;

  const CountingResultBottomSheet({
    super.key,
    required this.winner,
    required this.scoreLead,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final record = (winner == null)
        ? Text('Draw')
        : (scoreLead == null)
            ? Text('${winner.toString()}+ R')
            : Text('${winner.toString()}+ $scoreLead');

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        spacing: 8,
        children: [
          SizedBox(
            width: 8,
          ),
          Expanded(
            child: record,
          ),
          FilledButton(onPressed: onAccept, child: const Text('Accept')),
          FilledButton(onPressed: onReject, child: const Text('Reject')),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

class GameReviewBar extends StatelessWidget {
  final Function() onScoreEstimate;
  final Function() onDownload;
  final Function() onAISensei;

  const GameReviewBar(
      {super.key,
      required this.onScoreEstimate,
      required this.onDownload,
      required this.onAISensei});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            spacing: 4,
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDownload,
                  label: const Text('Download SGF'),
                  icon: Icon(Icons.download),
                ),
              ),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onAISensei,
                  label: const Text('Analyze with AI Sensei'),
                  icon: Icon(Icons.smart_toy),
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            spacing: 4,
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onScoreEstimate,
                  label: const Text('Estimate Score'),
                  icon: Icon(Icons.calculate),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

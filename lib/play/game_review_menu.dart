import 'package:flutter/material.dart';
import 'package:wqhub/game_client/game_result.dart';
import 'package:wqhub/game_client/rules.dart';

class GameReviewMenu extends StatelessWidget {
  final Function() onScoreEstimate;
  final Function() onDownload;
  final Function() onAISensei;
  final Function() onLeave;
  final Rules rules;
  final int handicap;
  final double komi;
  final GameResult? gameResult;

  const GameReviewMenu({
    super.key,
    required this.rules,
    required this.handicap,
    required this.komi,
    this.gameResult,
    required this.onScoreEstimate,
    required this.onDownload,
    required this.onAISensei,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        if (gameResult != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'Result: ${gameResult?.result}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text('Rules: ${rules.toString()}'),
        ),
        if (handicap > 1)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text('Handicap: $handicap'),
          ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text('Komi: $komi'),
        ),
        Divider(thickness: 1, height: 1),
        MenuItemButton(
          leadingIcon: Icon(Icons.calculate),
          onPressed: onScoreEstimate,
          child: const Text('Estimate Score'),
        ),
        MenuItemButton(
          leadingIcon: Icon(Icons.download),
          onPressed: onDownload,
          child: const Text('Download SGF'),
        ),
        MenuItemButton(
          leadingIcon: Icon(Icons.smart_toy),
          onPressed: onAISensei,
          child: const Text('AI Sensei'),
        ),
        MenuItemButton(
          leadingIcon: Icon(Icons.logout),
          onPressed: onLeave,
          child: const Text('Leave'),
        ),
      ],
      builder: (context, controller, child) {
        return IconButton(
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          icon: Icon(Icons.menu),
        );
      },
    );
  }
}

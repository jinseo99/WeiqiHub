import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:wqhub/board/board_page.dart';
import 'package:wqhub/play/game_review_bar.dart';
import 'package:wqhub/play/game_review_menu.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class LocalBoardPage extends BoardPage {
  static const routeName = '/local_board';

  const LocalBoardPage({super.key});

  @override
  State<LocalBoardPage> createState() => _LocalBoardPageState();
}

class _LocalBoardPageState extends BoardPageState<LocalBoardPage> {
  @override
  wq.Color? get myColor => turn;

  @override
  Widget buildActionBar() {
    return GameReviewBar(
      onScoreEstimate: onScoreEstimateClicked,
      onDownload: onDownload,
      onAISensei: onAISensei,
    );
  }
}

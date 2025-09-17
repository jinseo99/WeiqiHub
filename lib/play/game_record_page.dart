import 'package:flutter/material.dart';
import 'package:wqhub/board/board_page.dart';
import 'package:wqhub/game_client/game_client.dart';
import 'package:wqhub/game_client/game_record.dart';
import 'package:wqhub/play/game_review_bar.dart';
import 'package:wqhub/play/game_review_menu.dart';
import 'package:wqhub/wq/annotated_game_tree.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class GameRecordRouteArguments {
  final GameSummary summary;
  final GameRecord record;
  const GameRecordRouteArguments({
    required this.summary,
    required this.record,
  });
}

class GameRecordPage extends BoardPage {
  static const routeName = '/play/game_record';

  const GameRecordPage({
    super.key,
    required this.summary,
    required this.record,
  });

  final GameSummary summary;
  final GameRecord record;

  @override
  State<GameRecordPage> createState() => _GameRecordPageState();
}

class _GameRecordPageState extends BoardPageState<GameRecordPage> {
  @override
  wq.Color? get myColor => turn;
  @override
  void afterBoardSetup() {
    _initBoard();
  }

  @override
  void initState() {
    // myColor = widget.myColor;
    myColor = wq.Color.white;
    boardSize = widget.summary.boardSize;
    komi = widget.summary.komi;
    black = widget.summary.black;
    white = widget.summary.white;
    gameResult = createGameResult(
        widget.summary.result.winner, widget.summary.result.scoreLead);
    variation = true;
    annotationButton = false;
    gameSettings = false;

    super.initState();
  }

  void _initBoard() async {
    for (final mv in widget.record.moves) {
      if (mv.p == null) continue;
      final (r, c) = mv.p!;
      if (r >= 0) {
        await katago.playMove(mv).then((_) {
          gameTree.moveAnnotated(mv, mode: AnnotationMode.mainline);
          turn = mv.col.opposite;
        });
      }
    }
    setState(() {});
  }

  @override
  Widget buildActionBar() {
    return GameReviewBar(
      onScoreEstimate: onScoreEstimateClicked,
      onDownload: onDownload,
      onAISensei: onAISensei,
    );
  }
}
  // late AnnotatedGameTree _gameTree;
  // wq.Color? _turn;
  // ScoreEstimator? _scoreEstimator;
  // IMapOfSets<wq.Point, Annotation>? _territoryAnnotations;

//   @override
//   void initState() {
//     super.initState();
//     _scoreEstimator = ScoreEstimator(boardSize: widget.summary.boardSize);
//     _gameTree = AnnotatedGameTree(widget.summary.boardSize);

//     for (final mv in widget.record.moves) {
//       final (r, c) = mv.p;
//       if (r >= 0) _gameTree.moveAnnotated(mv, mode: AnnotationMode.mainline);
//       _turn = mv.col.opposite;
//     }
//     if (context.mounted) setState(() {/* update board */});
//   }

//   @override
//   Widget build(BuildContext context) {
//     final wideLayout = MediaQuery.sizeOf(context).aspectRatio > 1.5;

//     // Board
//     final borderSize =
//         1.5 * (Theme.of(context).textTheme.labelMedium?.fontSize ?? 0);
//     final border = context.settings.showCoordinates
//         ? BoardBorderSettings(
//             size: borderSize,
//             color: Theme.of(context).colorScheme.surfaceContainerHigh,
//             rowCoordinates: CoordinateStyle(
//               labels: CoordinateLabels.numbers,
//               reverse: true,
//             ),
//             columnCoordinates: CoordinateStyle(
//               labels: CoordinateLabels.alphaNoI,
//             ),
//           )
//         : null;
//     final boardSettings = BoardSettings(
//       size: widget.summary.boardSize,
//       theme: context.settings.boardTheme,
//       edgeLine: context.settings.edgeLine,
//       border: border,
//       stoneShadows: context.settings.stoneShadows,
//     );
//     final board = LayoutBuilder(
//       builder: (context, constraints) {
//         final boardSize = constraints.biggest.shortestSide -
//             2 * (boardSettings.border?.size ?? 0);
//         return Board(
//           size: boardSize,
//           settings: boardSettings,
//           onPointClicked: onPointClicked,
//           // Show the hovering stone only when we can actually place a stone.
//           turn: _turn,
//           stones: _gameTree.stones,
//           annotations: _territoryAnnotations ?? _gameTree.annotations,
//           confirmTap: context.settings.confirmMoves,
//         );
//       },
//     );

//     final blackPlayerCard = PlayerCard(
//       key: ValueKey('player-card-black'),
//       userInfo: widget.summary.black,
//       color: wq.Color.black,
//       captureCount: _gameTree.curNode.captureCountWhite,
//       timeDisplay: SizedBox(),
//     );
//     final whitePlayerCard = PlayerCard(
//       key: ValueKey('player-card-white'),
//       userInfo: widget.summary.white,
//       color: wq.Color.white,
//       captureCount: _gameTree.curNode.captureCountBlack,
//       timeDisplay: SizedBox(),
//     );

//     return Scaffold(
//       appBar: wideLayout
//           ? null
//           : AppBar(
//               title: Text(widget.summary.result.result),
//             ),
//       body: wideLayout
//           ? Row(
//               children: <Widget>[
//                 Expanded(
//                   flex: 3,
//                   child: Padding(
//                     padding: const EdgeInsets.all(8.0),
//                     child: Center(child: board),
//                   ),
//                 ),
//                 Expanded(
//                   flex: 2,
//                   child: Column(
//                     children: <Widget>[
//                       _GameInfoCard(summary: widget.summary),
//                       whitePlayerCard,
//                       blackPlayerCard,
//                       SizedBox(height: 8),
//                       GameNavigationBar(
//                         gameTree: _gameTree,
//                         engine: null,
//                         onMovesSkipped: (n) {
//                           setState(() {
//                             _turn =
//                                 (_gameTree.curNode.move?.col ?? wq.Color.white)
//                                     .opposite;
//                           });
//                         },
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                       ),
//                       GameReviewBar(
//                           onScoreEstimate: onScoreEstimateClicked,
//                           onDownload: widget.onDownload,
//                           onAISensei: widget.onAISensei)
//                     ],
//                   ),
//                 ),
//               ],
//             )
//           : Center(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: <Widget>[
//                   whitePlayerCard,
//                   Expanded(child: Center(child: board)),
//                   blackPlayerCard,
//                   Stack(
//                     children: [
//                       GameNavigationBar(
//                         gameTree: _gameTree,
//                         engine: null,
//                         onMovesSkipped: (n) {
//                           setState(() {
//                             _turn =
//                                 (_gameTree.curNode.move?.col ?? wq.Color.white)
//                                     .opposite;
//                           });
//                         },
//                         mainAxisAlignment: MainAxisAlignment.center,
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//       floatingActionButton: wideLayout
//           ? FloatingActionButton.large(
//               onPressed: onLeaveClicked,
//               tooltip: 'Leave game',
//               child: Icon(Icons.logout),
//             )
//           : null,
//     );
//   }

//   void onPointClicked(wq.Point p) {
//     if (_turn == null) return;

//     // First try to apply the move to the tree to check validity
//     final node = _gameTree
//         .moveAnnotated((col: _turn!, p: p), mode: AnnotationMode.variation);
//     if (node == null) return;

//     AudioController().playForNode(_gameTree.curNode);

//     // Toggle current turn
//     setState(() {
//       _turn = _turn?.opposite;
//     });
//   }

//   void onLeaveClicked() {
//     Navigator.pop(context);
//   }

//   CountingResult count() {
//     final stones = _gameTree.stones;
//     final result = _scoreEstimator!
//         .estimate((i, j) => stones[(i, j)], komi: widget.summary.komi);
//     _territoryAnnotations = IMapOfSets.empty();
//     for (int i = 0; i < widget.summary.boardSize; ++i) {
//       for (int j = 0; j < widget.summary.boardSize; ++j) {
//         if (result.ownership[i][j] != null) {
//           final p = (i, j);
//           final col = result.ownership[i][j];
//           _territoryAnnotations = _territoryAnnotations?.add(p, (
//             type: AnnotationShape.territory.u21,
//             color: col == wq.Color.black ? Colors.black : Colors.white,
//             thickness: null
//           ));
//         }
//       }
//     }
//     return result;
//   }

//   void onScoreEstimateClicked() {
//     CountingResult res = count();
//     setState(() {});

//     showModalBottomSheet(
//         context: context,
//         isDismissible: false,
//         builder: (context) {
//           return CountingResultBottomSheet(
//             scoreLead: res.scoreLead,
//             winner: res.winner,
//             onAccept: () {
//               Navigator.pop(context);
//               setState(() {
//                 _territoryAnnotations = null;
//               });
//             },
//             onReject: () {
//               Navigator.pop(context);
//             },
//           );
//         });
//   }
// }

// class _GameInfoCard extends StatelessWidget {
//   final GameSummary summary;

//   const _GameInfoCard({required this.summary});

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//         child: Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.stretch,
//       children: [
//         Text(
//           'Game Record',
//           textAlign: TextAlign.center,
//           style: TextTheme.of(context).titleLarge,
//         ),
//         Text(
//           'Result: ${summary.result.result}',
//           textAlign: TextAlign.center,
//         ),
//         // if (game.handicap > 1)
//         //   Text(
//         //     'Handicap: ${game.handicap}',
//         //     textAlign: TextAlign.center,
//         //   ),
//         // if (game.handicap <= 1)
//         //   Text(
//         //     'Komi: ${game.komi}',
//         //     textAlign: TextAlign.center,
//         //   ),
//       ],
//     ));
//   }
// }

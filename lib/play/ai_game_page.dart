import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:wqhub/audio/audio_controller.dart';
import 'package:wqhub/board/board_page.dart';
import 'package:wqhub/confirm_dialog.dart';
import 'package:wqhub/game_client/counting_result.dart';
import 'package:wqhub/game_client/rules.dart';
import 'package:wqhub/game_client/server_features.dart';
import 'package:wqhub/game_client/user_info.dart';
import 'package:wqhub/play/game_review_bar.dart';
import 'package:wqhub/play/game_review_menu.dart';
import 'package:wqhub/play/counting_result_bottom_sheet.dart';
import 'package:wqhub/play/gameplay_bar.dart';
import 'package:wqhub/play/gameplay_menu.dart';
import 'package:wqhub/wq/annotated_game_tree.dart';
import 'package:wqhub/wq/rank.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class AIGameRouteArguments {
  final Rules rules;
  final int boardSize;
  final int handicap;
  final double komi;
  final wq.Color myColor;

  AIGameRouteArguments({
    required this.rules,
    required this.boardSize,
    required this.handicap,
    required this.komi,
    required this.myColor,
  });
}

class AIGamePage extends BoardPage {
  static const routeName = '/play/ai_game';

  final Rules rules;
  final int boardSize;
  final int handicap;
  final double komi;
  final wq.Color myColor;

  const AIGamePage({
    super.key,
    required this.rules,
    required this.boardSize,
    required this.handicap,
    required this.komi,
    required this.myColor,
  });

  @override
  State<AIGamePage> createState() => _AIGamePageState();
}
/* TODO implement selection menu:
- strength https://github.com/lightvector/KataGo/blob/master/docs/Analysis_Engine.md#human-sl-analysis-guide
- handicap
- komi
- color black/white/rand 
*/

class _AIGamePageState extends BoardPageState<AIGamePage> {
  @override
  void afterBoardSetup() {
    if (myColor == wq.Color.white) genMove();
  }

  var _consecutivePasses = 0;

  @override
  void initState() {
    serverFeatures = ServerFeatures(
      manualCounting: false,
      automaticCounting: true,
      aiReferee: false,
      aiRefereeMinMoveCount: const IMapConst({}),
      forcedCounting: true,
      forcedCountingMinMoveCount: const IMapConst({9: 55}),
      localTimeControl: false,
    );
    // myColor = widget.myColor;
    myColor = wq.Color.white;
    boardSize = widget.boardSize;
    handicap = widget.handicap;
    komi = widget.komi;
    rules = widget.rules;
    UserInfo bot = UserInfo(
      username: "Katago",
      rank: Rank.p10,
      online: false,
      winCount: 0,
      lossCount: 0,
    );
    if (myColor == wq.Color.black)
      white = bot;
    else
      black = bot;
    annotationButton = false;
    analysisEnabled = false;
    isGameOver = false;
    gameSettings = false;
    super.initState();
    AudioController().startToPlay();
  }

  @override
  void onMovePlayed() {
    if (!analysisEnabled) {
      _consecutivePasses = 0;
      genMove();
    }
  }

  @override
  void onPassClicked() async {
    // A pass can only processed in one of the following cases:
    //  - game is ongoing and it's our turn
    if (state != GameState.playing) return;
    if (turn != myColor) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Please wait for your turn'),
        showCloseIcon: true,
      ));
      return;
    }
    _consecutivePasses++;
    if (_consecutivePasses >= 2) {
      gameOver(await katago.score());
      return;
    }
    await katago.playMove((col: turn, p: (-1, -1)));
    final mv = await pickMove(turn.opposite);
    if (mv == null) return;
    if (mv.p == null) {
      gameOver(CountingResult(winner: myColor));
      return;
    }
    final (r, c) = mv.p!;
    if (r < 0) {
      AudioController().pass();
      gameOver(await katago.score());
    }
  }

  @override
  void onAutomaticCountingClicked() async {
    if (state != GameState.playing) return;
    if (turn != myColor) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Please wait for your turn'),
        showCloseIcon: true,
      ));
      return;
    }
    setState(() {
      state = GameState.counting;
    });
    await katago.playMove((col: turn, p: (-1, -1)));
    final mv = await pickMove(turn.opposite);
    if (mv == null) return;
    if (mv.p == null) {
      gameOver(CountingResult(winner: myColor));
      return;
    }
    final (r, c) = mv.p!;
    if (r < 0) {
      AudioController().pass();
      gameOver(await katago.score());
    } else {
      await katago.undoMove();
      await katago.undoMove();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Keep Playing'),
        showCloseIcon: true,
      ));
      setState(() {
        state = GameState.playing;
      });
    }
  }

  @override
  void onForceCountingClicked() {
    if (state != GameState.playing) return;
    if (turn != myColor) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Please wait for your turn'),
        showCloseIcon: true,
      ));
      return;
    }
    if (gameTree.curNode.moveNumber <
        (serverFeatures?.forcedCountingMinMoveCount[widget.boardSize] ??
            (1 << 30))) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Forced counting cannot be used yet'),
        showCloseIcon: true,
      ));
      return;
    }

    katago.score().then((res) {
      setState(() {});
      gameOver(res);
    });
  }

  void gameOver(CountingResult? res) {
    if (res == null) return;
    showModalBottomSheet(
        context: context,
        isDismissible: false,
        builder: (context) {
          return CountingResultBottomSheet(
            scoreLead: res.scoreLead,
            winner: res.winner,
            onAccept: () {
              setState(() {
                gameResult = createGameResult(res.winner, res.scoreLead);
                state = GameState.over;
                territoryAnnotations = null;
                analysisEnabled = true;
                annotationButton = false;
                variation = true;
                isGameOver = true;
              });
              Navigator.pop(context);
            },
            onReject: () {
              _consecutivePasses = 0;
              if (turn != myColor) genMove();
              setState(() {
                territoryAnnotations = null;
              });
              Navigator.pop(context);
            },
          );
        });
  }

  @override
  void genMove() async {
    if (state != GameState.playing) return;
    final mv = await pickMove(turn);
    if (mv == null) return;
    if (mv.p == null) gameOver(CountingResult(winner: myColor));
    final (r, c) = mv.p!;
    turn = turn.opposite;

    if (r < 0) {
      AudioController().pass();
      _consecutivePasses++;
      if (_consecutivePasses >= 2) gameOver(await katago.score());
    } else {
      final node = gameTree.moveAnnotated(mv, mode: AnnotationMode.mainline);
      if (node != null) {
        _consecutivePasses = 0;
      }
    }
    setState(() {});
  }

  Future<wq.Move?> pickMove(wq.Color turn) {
    return katago.genMove(turn).then((mv) {
      if (mv == null) return null;
      if (mv.p == null) return mv;
      final (r, c) = mv.p!;
      if (r < 0 || gameTree.canMove(mv)) {
        return mv;
      }
    });
  }

  @override
  void onResignClicked() {
    showDialog(
      context: context,
      builder: (context) => ConfirmDialog(
        title: 'Confirm',
        content: 'Are you sure that you want to resign?',
        onYes: () {
          setState(() {
            gameResult = createGameResult(myColor?.opposite, null);
            state = GameState.over;
            territoryAnnotations = null;
            analysisEnabled = true;
            annotationButton = false;
            variation = true;
            isGameOver = true;
          });
          Navigator.of(context).pop();
        },
        onNo: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

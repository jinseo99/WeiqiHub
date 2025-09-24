import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:wqhub/audio/audio_controller.dart';
import 'package:wqhub/board/board_page.dart';
import 'package:wqhub/confirm_dialog.dart';
import 'package:wqhub/game_client/counting_result.dart';
import 'package:wqhub/game_client/rules.dart';
import 'package:wqhub/game_client/server_features.dart';
import 'package:wqhub/game_client/user_info.dart';
import 'package:wqhub/play/counting_result_bottom_sheet.dart';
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
  wq.Color? get myColor {
    if (variation) return turn;
    return super.myColor;
  }

  @override
  Future<void> afterBoardSetup() async {
    if (myColor == wq.Color.white) genMove();
  }

  var _consecutivePasses = 0;

  @override
  void initState() {
    log = Logger('AIGamePage');
    serverFeatures = ServerFeatures(
      manualCounting: false,
      automaticCounting: true,
      aiReferee: false,
      aiRefereeMinMoveCount: const IMapConst({}),
      forcedCounting: true,
      forcedCountingMinMoveCount: const IMapConst({9: 55}),
      localTimeControl: false,
    );
    myColor = widget.myColor;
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
    annotationButton = true;
    analysisEnabled = false;
    isGameOver = false;
    gameSettings = false;
    super.initState();
    AudioController().startToPlay();
  }

  @override
  void onMovePlayed() {
    if (!analysisEnabled) {
      if (variation) {
      } else {
        _consecutivePasses = 0;
        genMove();
      }
    }
  }

  @override
  void onPassClicked() {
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

    katago.playMove((col: turn, p: (-1, -1))).then((_) {
      _consecutivePasses++;
      turn = turn.opposite;
      genMove();
    });
  }

  @override
  void onAutomaticCountingClicked() {
    if (state != GameState.playing) return;
    if (turn != myColor) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Please wait for your turn'),
        showCloseIcon: true,
      ));
      return;
    }
    katago.passThenGenMove().then((mv) {
      if (state == GameState.acking) {
        setState(() {
          state = GameState.playing;
        });
      }
      if (mv == null || mv.p == null || mv.p!.$1 > 0) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Keep Playing'),
          showCloseIcon: true,
        ));
        return;
      }
      katago.score().then((res) {
        maybeGameOver(res);
      });
    });
    state = GameState.acking;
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
      maybeGameOver(res);
    });
  }

  void maybeGameOver(CountingResult? res) {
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
                territoryAnnotations = null;
                analysisEnabled = true;
                annotationButton = false;
                variation = true;
                isGameOver = true;
              });
              Navigator.pop(context);
              showGameResultAlert();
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

  void genMove() {
    final isLastMove = gameTree.lastMoveNumber == gameTree.curNode.moveNumber;
    if (!((isGameOver || isLastMove) && state == GameState.playing)) {
      return;
    }
    if (state == GameState.playing) {
      pickMove(turn).then((mv) {
        if (state == GameState.acking) {
          setState(() {
            turn = turn.opposite;
            state = GameState.playing;
          });
        }
        if (mv == null) throw Exception('No valid move');
        if (mv.p == null) maybeGameOver(CountingResult(winner: myColor));
        final (r, c) = mv.p!;
        if (r < 0) {
          AudioController().pass();
          _consecutivePasses++;
          if (_consecutivePasses >= 2) {
            katago.score().then((res) {
              maybeGameOver(res);
            });
          }
        } else {
          final node =
              gameTree.moveAnnotated(mv, mode: AnnotationMode.mainline);
          if (node != null) {
            _consecutivePasses = 0;
          }
        }
      }, onError: (err) {
        log.fine('genmove error: $err');
        // If the move could not be processed, undo it
        if (state != GameState.acking) return;
        gameTree.undo();
        setState(() {
          state = GameState.playing;
        });
      });
      state = GameState.acking;
    }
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
            territoryAnnotations = null;
            analysisEnabled = true;
            annotationButton = false;
            variation = true;
            isGameOver = true;
          });
          Navigator.of(context).pop();
          showGameResultAlert();
        },
        onNo: () {
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

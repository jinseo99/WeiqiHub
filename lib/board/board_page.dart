import 'dart:convert';
import 'package:extension_type_unions/extension_type_unions.dart';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wqhub/audio/audio_controller.dart';
import 'package:wqhub/board/board.dart';
import 'package:wqhub/board/board_menu.dart';
import 'package:wqhub/board/board_settings.dart';
import 'package:wqhub/board/board_annotation.dart';
import 'package:wqhub/board/coordinate_style.dart';
import 'package:wqhub/game_client/game_result.dart';
import 'package:wqhub/game_client/rules.dart';
import 'package:wqhub/game_client/server_features.dart';
import 'package:wqhub/game_client/user_info.dart';
import 'package:wqhub/play/game_navigation_bar.dart';
import 'package:wqhub/katago/katago.dart';
import 'package:wqhub/katago/katago_status_bar.dart';
import 'package:wqhub/play/game_review_bar.dart';
import 'package:wqhub/play/game_review_menu.dart';
import 'package:wqhub/play/gameplay_bar.dart';
import 'package:wqhub/play/gameplay_menu.dart';
import 'package:wqhub/play/player_card.dart';
import 'package:wqhub/play/score_estimate_result.dart';
import 'package:wqhub/play/score_estimate_sheet.dart';
import 'package:wqhub/play/winrate_bar.dart';
import 'package:wqhub/save_sgf_form.dart';
import 'package:wqhub/save_sgf_util.dart';
import 'package:wqhub/settings/shared_preferences_inherited_widget.dart';
import 'package:wqhub/wq/annotated_game_tree.dart';
import 'package:wqhub/wq/handicap.dart';
import 'package:wqhub/wq/wq.dart' as wq;

enum GameState {
  preparing,
  playing,
  acking,
  agreeToCounting,
  counting,
  over,
}

abstract class BoardPage extends StatefulWidget {
  const BoardPage({super.key});
}

abstract class BoardPageState<T extends BoardPage> extends State<T> {
  late Logger log;
  int boardSize = 19;
  int handicap = 0;
  double komi = 7.5;
  Rules rules = Rules.chinese;

  bool gameSettings = true;
  bool analysisEnabled = true;
  bool annotationButton = true;
  bool isGameOver = true;

  GameResult? gameResult;

  wq.Color? myColor;
  IMapOfSets<wq.Point, Annotation>? territoryAnnotations;
  IMapOfSets<wq.Point, Annotation>? policyAnnotations;

  UserInfo black = UserInfo.empty();
  UserInfo white = UserInfo.empty();

  late AnnotatedGameTree gameTree;
  late wq.Color turn;
  KataGo katago = KataGo();
  ScoreEstimateResult? _scoreResult;
  ServerFeatures? serverFeatures;
  GameState state = GameState.preparing;
  bool variation = false;

  @override
  void initState() {
    super.initState();

    gameTree = AnnotatedGameTree(boardSize,
        initialStones: IMapOfSets({
          wq.Color.black: handicap > 1
              ? handicapPosition.getOrNull((boardSize, handicap)) ??
                  const ISetConst({})
              : const ISetConst({})
        }));
    turn = (handicap > 1) ? wq.Color.white : wq.Color.black;

    gameTree = AnnotatedGameTree(boardSize);
    _initKataGo();
  }

  void _initKataGo() async {
    await katago.connect();
    await katago.startGame(
      boardSize: boardSize,
      rules: rules,
      komi: komi,
      handicap: handicap,
    );
    if (mounted) {
      setState(() {
        state = GameState.playing;
      });
      afterBoardSetup();
    }
  }

  @override
  void dispose() {
    katago.dispose();
    super.dispose();
  }

  Future<void> afterBoardSetup() async {}

  GameResult createGameResult(wq.Color? winner, double? scoreLead) {
    if (winner == null) {
      return GameResult(
          winner: null,
          scoreLead: scoreLead,
          result: "Draw",
          description: "Draw");
    }
    final blackNick = black.username ?? "Black";
    final whiteNick = white.username ?? "White";
    final winnerNick = winner == wq.Color.black ? blackNick : whiteNick;
    final description = "$winnerNick wins by ${scoreLead ?? 'Resignation'}";
    final winType = scoreLead != null ? scoreLead.toString() : 'R';
    final result = "${winner == wq.Color.black ? 'B' : 'W'}+$winType";

    return GameResult(
        winner: winner,
        scoreLead: scoreLead,
        result: result,
        description: description);
  }

  static const WidgetStateProperty<Icon> variationThumbIcon =
      WidgetStateProperty<Icon>.fromMap(
    <WidgetStatesConstraint, Icon>{
      WidgetState.selected: Icon(Icons.hdr_auto),
      WidgetState.any: Icon(Icons.lens),
    },
  );

  Widget buildBlackPlayerCard() {
    return PlayerCard(
      key: ValueKey('player-card-black'),
      userInfo: black,
      color: wq.Color.black,
      captureCount: gameTree.curNode.captureCountWhite,
      timeDisplay: const SizedBox(),
    );
  }

  Widget buildWhitePlayerCard() {
    return PlayerCard(
      key: ValueKey('player-card-white'),
      userInfo: white,
      color: wq.Color.white,
      captureCount: gameTree.curNode.captureCountBlack,
      timeDisplay: const SizedBox(),
    );
  }

  Widget buildGameInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
            mainAxisSize: MainAxisSize.min, // Row only takes needed width
            mainAxisAlignment:
                MainAxisAlignment.center, // center content in card
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (gameResult != null)
                Expanded(
                  child: Text(
                    textAlign: TextAlign.center,
                    gameResult?.description ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center, // center text
                  children: [
                    Text(
                      'Rules: ${rules.toString()}',
                      textAlign: TextAlign.center,
                    ),
                    if (handicap > 1)
                      Text(
                        'Handicap: $handicap',
                        textAlign: TextAlign.center,
                      ),
                    if (handicap <= 1)
                      Text(
                        'Komi: $komi',
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              )
            ]),
      ),
    );
  }

  void _closeScoreCard() {
    setState(() {
      territoryAnnotations = null;
      _scoreResult = null;
    });
  }

  Widget buildScoreEstimateCard({bool compact = false}) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(12),
      child: ScoreEstimateSheet(
        result: _scoreResult!,
        black_username: black.username,
        white_username: white.username,
        onClose: _closeScoreCard,
        compact: compact,
      ),
    );
  }

  Widget buildVariationSwitch() {
    return Switch(
      thumbIcon: variationThumbIcon,
      value: variation,
      onChanged: (v) {
        variation = v;
        if (!variation) {
          while (gameTree.isVariation) {
            gameTree.undo();
            katago.undoMove(doAnalyze: false);
            turn = turn.opposite;
          }
        }
        setState(() {});
      },
    );
  }

  Widget buildActionBar() {
    return !isGameOver && serverFeatures != null
        ? GameplayBar(
            features: serverFeatures!,
            onPass: onPassClicked,
            onManualCounting: () {},
            onAutomaticCounting: onAutomaticCountingClicked,
            onAIReferee: () {},
            onForceCounting: onForceCountingClicked,
            onResign: onResignClicked,
            onScoreEstimate: onScoreEstimateClicked,
          )
        : GameReviewBar(
            onScoreEstimate: onScoreEstimateClicked,
            onDownload: onDownload,
            onAISensei: onAISensei,
          );
  }

  Widget buildActionMenu() {
    return !isGameOver && serverFeatures != null
        ? GameplayMenu(
            features: serverFeatures!,
            rules: rules,
            handicap: handicap,
            komi: komi,
            isGameOver: isGameOver,
            onPass: onPassClicked,
            onManualCounting: () {},
            onAutomaticCounting: onAutomaticCountingClicked,
            onAIReferee: () {},
            onForceCounting: onForceCountingClicked,
            onResign: onResignClicked,
            onScoreEstimate: onScoreEstimateClicked,
            onLeave: onLeaveClicked)
        : GameReviewMenu(
            rules: rules,
            handicap: handicap,
            komi: komi,
            gameResult: gameResult,
            onScoreEstimate: onScoreEstimateClicked,
            onDownload: onDownload,
            onAISensei: onAISensei,
            onLeave: onLeaveClicked);
  }

  @override
  Widget build(BuildContext context) {
    final wideLayout = MediaQuery.sizeOf(context).aspectRatio > 1.5;

    // Board
    final borderSize =
        1.5 * (Theme.of(context).textTheme.labelMedium?.fontSize ?? 0);
    final border = context.settings.showCoordinates
        ? BoardBorderSettings(
            size: borderSize,
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            rowCoordinates: CoordinateStyle(
              labels: CoordinateLabels.numbers,
              reverse: true,
            ),
            columnCoordinates: CoordinateStyle(
              labels: CoordinateLabels.alphaNoI,
            ),
          )
        : null;
    final boardSettings = BoardSettings(
      size: boardSize,
      theme: context.settings.boardTheme,
      edgeLine: context.settings.edgeLine,
      border: border,
      stoneShadows: context.settings.stoneShadows,
    );
    final board = LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = constraints.biggest.shortestSide -
            2 * (boardSettings.border?.size ?? 0);
        return Board(
          size: boardSize,
          settings: boardSettings,
          onPointClicked: onPointClicked,
          turn: ((turn == myColor || isGameOver) && state == GameState.playing)
              ? turn
              : null,
          stones: gameTree.stones,
          annotations:
              territoryAnnotations ?? policyAnnotations ?? gameTree.annotations,
          confirmTap: context.settings.confirmMoves,
        );
      },
    );

    return Scaffold(
      body: wideLayout
          ? Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(right: 20),
                            child: board,
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            bottom: 0,
                            width: 20,
                            child: WinrateBar(katago: katago),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.0, vertical: 18.0),
                    child: Column(
                      children: <Widget>[
                        KataGoStatusBar(
                          katago: katago,
                          analysisEnabled: analysisEnabled,
                        ),
                        buildBlackPlayerCard(),
                        buildWhitePlayerCard(),
                        buildGameInfoCard(),
                        SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                            child: GameNavigationBar(
                              gameTree: gameTree,
                              katago: katago,
                              onMovesSkipped: _handleMovesSkipped,
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            ),
                          ),
                          if (annotationButton) buildVariationSwitch(),
                          BoardMenu(
                              reloadPage: (() {
                                setState(() {});
                              }),
                              boardSize: boardSize,
                              handicap: handicap,
                              komi: komi,
                              gameSettings: gameSettings,
                              onOptionClicked: _handleOptionChanged,
                              compact: false),
                        ]),
                        buildActionBar(),
                        if (_scoreResult != null)
                          Flexible(
                              fit: FlexFit
                                  .loose, // allows it to take only its intrinsic width
                              child: buildScoreEstimateCard())
                      ],
                    ),
                  ),
                )
              ],
            )
          : SafeArea(
              child: Center(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: [
                        Expanded(
                            child: KataGoStatusBar(
                          katago: katago,
                          analysisEnabled: analysisEnabled,
                        )),
                        BoardMenu(
                          reloadPage: (() {
                            setState(() {});
                          }),
                          boardSize: boardSize,
                          handicap: handicap,
                          komi: komi,
                          gameSettings: gameSettings,
                          onOptionClicked: _handleOptionChanged,
                          compact: true,
                          variationSwitch:
                              annotationButton ? buildVariationSwitch() : null,
                        ),
                      ],
                    ),
                    Expanded(
                        child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        buildWhitePlayerCard(),

                        // Expanded(child: Center(child: board)),
                        Expanded(
                            child: Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(top: 20),
                                child: board,
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 0,
                                height: 20,
                                child: WinrateBar(
                                    katago: katago, horizontal: true),
                              ),
                            ],
                          ),
                        )),
                        buildBlackPlayerCard(),
                        if (_scoreResult != null)
                          buildScoreEstimateCard(compact: true)
                      ],
                    )),
                    Stack(
                      children: [
                        GameNavigationBar(
                          gameTree: gameTree,
                          katago: katago,
                          onMovesSkipped: _handleMovesSkipped,
                          mainAxisAlignment: MainAxisAlignment.center,
                        ),
                        buildActionMenu()
                      ],
                    ),
                  ],
                ),
              ),
            ),
      floatingActionButton: wideLayout
          ? FloatingActionButton.large(
              onPressed: onLeaveClicked,
              tooltip: 'Leave game',
              child: Icon(Icons.logout),
            )
          : null,
    );
  }

  void _handleMovesSkipped(int n) {
    setState(() {
      _closeScoreCard();
      turn = (gameTree.curNode.move?.col ?? wq.Color.white).opposite;
    });
    if (katago.analyzeState.value == AnalyzeState.analyzing) {
      katago.analyze();
    }
  }

  void _handleOptionChanged(
      {int? newBoardSize, int? newHandicap, double? newKomi}) {
    if (newBoardSize != null) {
      boardSize = newBoardSize;
      handicap = 0;
      katago.clearBoard();
      katago.updateBoardsize(boardSize);
      katago.updateHandicap(handicap, doAnalyze: true);
    } else if (newHandicap != null) {
      handicap = newHandicap;
      if (handicap >= 1) komi = 0.5;
      katago.clearBoard();
      katago.updateHandicap(handicap);
      katago.updateKomi(komi, doAnalyze: true);
    } else if (newKomi != null) {
      komi = newKomi;
      katago.updateKomi(komi, doAnalyze: true);
    }
    gameTree = AnnotatedGameTree(boardSize,
        initialStones: IMapOfSets({
          wq.Color.black: handicapPosition.getOrNull((boardSize, handicap)) ??
              const ISetConst({}),
        }));
    turn = (handicap > 1) ? wq.Color.white : wq.Color.black;
    katago.turn = turn;
    setState(() {/* Update board */});
  }

  void showGameResultAlert() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Game Result"),
          content: Text(gameResult?.description ?? ''),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  void onPointClicked(wq.Point p) {
    final isLastMove = gameTree.lastMoveNumber == gameTree.curNode.moveNumber;
    if (!((isGameOver || (isLastMove && turn == myColor)) &&
        state == GameState.playing)) {
      return;
    }
    _closeScoreCard();

    // First try to apply the move to the tree to check validity
    wq.Move mv = (col: turn, p: p);
    final node = gameTree.moveAnnotated(mv,
        mode: variation ? AnnotationMode.variation : AnnotationMode.mainline);
    if (node == null) return;

    AudioController().playForNode(gameTree.curNode);

    if (state == GameState.playing) {
      katago.playMove(mv).then((_) {
        if (state == GameState.acking) {
          setState(() {
            turn = turn.opposite;
            state = GameState.playing;
          });
        }
        onMovePlayed();
      }, onError: (err) {
        log.fine('move error: $err');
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

  void onLeaveClicked() {
    Navigator.pop(context);
  }

  void onMovePlayed() {}
  void onPassClicked() {}
  void onAutomaticCountingClicked() {}
  void onForceCountingClicked() {}
  void onResignClicked() {}

  Future<ScoreEstimateResult?> scoreEstimate() async {
    final stones = gameTree.stones;
    final result = await katago.estimate(
        stateAt: (i, j) => stones[(i, j)],
        color: turn,
        blackCaptureCount: gameTree.curNode.captureCountBlack,
        whiteCaptureCount: gameTree.curNode.captureCountWhite,
        komi: komi);
    if (result == null) return null;
    territoryAnnotations = IMapOfSets.empty();
    for (int i = 0; i < boardSize; ++i) {
      for (int j = 0; j < boardSize; ++j) {
        if (result.ownership[i][j] != null) {
          final p = (i, j);
          final (col, probability) = result.ownership[i][j]!;
          final thickness = probability;
          territoryAnnotations = territoryAnnotations?.add(p, (
            type: AnnotationShape.territory.u21,
            color: col == wq.Color.black ? Colors.black : Colors.white,
            thickness: thickness
          ));
        }
      }
    }
    return result;
  }

  void onScoreEstimateClicked() {
    if (!(state == GameState.playing && (turn == myColor || isGameOver)))
      return;
    scoreEstimate().then((res) {
      setState(() {
        _scoreResult = res;
        state = GameState.playing;
      });
    });
    state = GameState.acking;
  }

  Future<void> onAISensei() async {
    try {
      final res = await showModalBottomSheet<SaveSgfFormResult>(
          context: context,
          builder: (context) {
            return SaveSgfForm(
                blackNick: black.username,
                blackRank: black.rank,
                whiteNick: white.username,
                whiteRank: white.rank,
                rules: rules.toString(),
                komi: komi,
                result: gameResult?.result);
          });

      if (res != null) {
        final sgfData = gameTree.sgf(
          rules: res.rules,
          komi: res.komi,
          blackNick: res.blackNick,
          blackRank: res.blackRank,
          whiteNick: res.whiteNick,
          whiteRank: res.whiteRank,
          result: res.result,
        );
        final uri = Uri.https(
          'ai-sensei.com',
          'upload',
          {
            'sgf': utf8.decode(utf8.encode(sgfData), allowMalformed: true),
          },
        );

        await launchUrl(uri);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload game to AI Sensei'),
            showCloseIcon: true,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> onDownload() async {
    final res = await showModalBottomSheet<SaveSgfFormResult>(
        context: context,
        builder: (context) {
          return SaveSgfForm(
              blackNick: black.username,
              blackRank: black.rank,
              whiteNick: white.username,
              whiteRank: white.rank,
              rules: rules.toString(),
              komi: komi,
              result: gameResult?.result);
        });

    if (res != null) {
      final sgfData = gameTree.sgf(
        rules: res.rules,
        komi: res.komi,
        blackNick: res.blackNick,
        blackRank: res.blackRank,
        whiteNick: res.whiteNick,
        whiteRank: res.whiteRank,
        result: res.result,
      );
      final fileName = res.suggestedFilename();

      await saveFile(
        context: context,
        fileName: fileName,
        bytes: utf8.encode(sgfData),
        mimeType: 'application/x-go-sgf',
      );
    }
  }

  void onTogglePolicy() {
    /* 
    TODO Update this code after implementing KataGo policy generation
    Code from ai_game_page
    Currently commented out until the new policy logic is integrated
    */

    /*
    if (_policyAnnotations == null) {
      _policyAnnotations = IMapOfSets.empty();
      final policy = _engine!.policy(_turn);
      for (int i = 0; i < widget.boardSize; ++i) {
        for (int j = 0; j < widget.boardSize; ++j) {
          final p = policy[i * widget.boardSize + j];
          if (_gameTree.stones.containsKey((i, j))) continue;

          var color = Color.fromARGB(255, 155, 155, 155);
          final alpha = (p * 255).floor();
          if (p < 0.20) {
            color = Color.fromARGB(alpha, 255, 243, 59);
          } else if (p < 0.40) {
            color = Color.fromARGB(alpha, 253, 199, 12);
          } else if (p < 0.60) {
            color = Color.fromARGB(alpha, 243, 144, 63);
          } else if (p < 0.80) {
            color = Color.fromARGB(alpha, 237, 104, 60);
          } else {
            color = Color.fromARGB(alpha, 255, 62, 58);
          }

          _policyAnnotations = _policyAnnotations?.add((
            i,
            j
          ), (
            type: AnnotationShape.dot.u21,
            color: color,
          ));
        }
      }
    } else {
      _policyAnnotations = null;
    }
    setState(() {});
  */
  }
}

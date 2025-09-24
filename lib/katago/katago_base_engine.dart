import 'dart:async';
import 'dart:developer';

import 'package:wqhub/game_client/counting_result.dart';
import 'package:wqhub/game_client/rules.dart';
import 'package:wqhub/katago/katago.dart';
import 'package:wqhub/katago/katago_analysis.dart';
import 'package:wqhub/play/score_estimate_result.dart';
import 'package:wqhub/wq/wq.dart' as wq;

abstract class KataGoBaseEngine {
  int boardSize = 19;
  final StreamController<String> stdoutController;
  Future<void> _commandQueue = Future.value();
  Completer<void>? _analyzeCancelCompleter;

  KataGoBaseEngine({required this.stdoutController});

  Future<T> enqueueCommand<T>(Future<T> Function() command) {
    final completer = Completer<T>();
    _commandQueue = _commandQueue.then((_) =>
        command().then(completer.complete).catchError(completer.completeError));
    return completer.future;
  }

  void _enqueueAnalyze(String command, wq.Color turn,
      void Function(StreamController<KataGoAnalysis>) onStream) {
    // Cancel any ongoing or queued analysis
    if (_analyzeCancelCompleter != null &&
        !_analyzeCancelCompleter!.isCompleted) {
      _analyzeCancelCompleter!.complete();
    }
    final thisCompleter = _analyzeCancelCompleter = Completer<void>();

    // Chain analysis after command queue and previous analysis
    _commandQueue.then((_) async {
      if (thisCompleter.isCompleted) return;
      final controller = StreamController<KataGoAnalysis>();
      bool started = false;
      String? prevLine;
      final sub = stdoutController.stream.listen((line) {
        if (thisCompleter.isCompleted) return;
        if (line.startsWith('=')) {
          started = true;
        } else if (started && line.startsWith('info') && line != prevLine) {
          controller.add(KataGoAnalysis.fromInfoLines(line, turn));
          prevLine = line;
        }
      });
      sendRawCommand(command);

      // Expose the stream to the caller
      onStream(controller);

      // Wait for cancellation or stream close
      await thisCompleter.future;
      await sub.cancel();
      await controller.close();
    });
  }

  void cancelAnalyze() {
    if (_analyzeCancelCompleter != null &&
        !_analyzeCancelCompleter!.isCompleted) {
      _analyzeCancelCompleter!.complete();
    }
  }

  void sendRawCommand(String command);

  Future<String> sendCommand(String command) {
    return enqueueCommand(() async {
      final buffer = StringBuffer();
      bool started = false;
      final completer = Completer<String>();
      late final StreamSubscription<String> sub;
      sub = stdoutController.stream.listen((line) {
        if (line.startsWith('=') || line.startsWith('?')) {
          started = true;
          buffer.writeln(line.substring(1).trim());
        } else if (started) {
          if (line.trim().isEmpty) {
            if (!completer.isCompleted) {
              completer.complete(buffer.toString().trim());
            }
            sub.cancel();
          } else {
            buffer.writeln(line);
          }
        }
      });
      sendRawCommand(command);
      return completer.future;
    });
  }

  Future<String> sendAnalyzeCommand(String command) async {
    return enqueueCommand(() async {
      final completer = Completer<String>();
      final buffer = StringBuffer();
      late final StreamSubscription sub;
      bool started = false;
      sub = stdoutController.stream.listen((line) {
        if (line.startsWith('=') || line.startsWith('?')) {
          started = true;
        } else if (started && line.startsWith('info')) {
          buffer.writeln(line);
          if (!completer.isCompleted) {
            completer.complete(buffer.toString().trim());
          }
          sub.cancel();
        }
      });

      sendRawCommand(command);
      return completer.future;
    });
  }

  Stream<KataGoAnalysis> analyzeStream(wq.Color turn,
      {String command = "kata-analyze 10 rootInfo true"}) {
    final controller = StreamController<KataGoAnalysis>();
    _enqueueAnalyze(command, turn, (c) {
      c.stream.listen(
        controller.add,
        onDone: controller.close,
        onError: controller.addError,
        cancelOnError: true,
      );
    });
    return controller.stream;
  }

  Future<ScoreEstimateResult> estimate(wq.Color? Function(int, int) stateAt,
      wq.Color color, int blackCaptureCount, int whiteCaptureCount, double komi,
      {bool isAnalyze = false}) {
    return sendAnalyzeCommand('kata-analyze 10 ownership true')
        .then((analyzeResp) async {
      if (!isAnalyze) await name();
      // For debugging:
      log(await showBoard());

      final ownershipMatch =
          RegExp(r'ownership ([-0-9.\sEe+]+)').firstMatch(analyzeResp);
      if (ownershipMatch == null) {
        throw Exception("No ownership data in analyze response");
      }
      final ownershipList = ownershipMatch
          .group(1)!
          .trim()
          .split(RegExp(r'\s+'))
          .map((s) => double.tryParse(s) ?? 0.0)
          .toList();

      // ---- Convert to 2D board ownership ----
      final ret = List.generate(
        boardSize,
        (_) => List.generate(boardSize, (_) => null as (wq.Color, double)?),
      );

      double whiteTerritory = 0, blackTerritory = 0;

      int idx = 0;
      for (int i = 0; i < boardSize; ++i) {
        for (int j = 0; j < boardSize; ++j) {
          var v = ownershipList[idx++];
          final state = stateAt(i, j);
          if (color == wq.Color.white) v = -v;
          if (v < 0) {
            v = -v;
            ret[i][j] = (wq.Color.white, v);
            if (state == wq.Color.black) {
              whiteTerritory += v * 2;
            } else if (state == null) {
              whiteTerritory += v;
            }
          } else {
            ret[i][j] = (wq.Color.black, v);
            if (state == wq.Color.white) {
              blackTerritory += v * 2;
            } else if (state == null) {
              blackTerritory += v;
            }
          }
        }
      }
      final roundedBlackTerritory = blackTerritory.round();
      final roundedWhiteTerritory = whiteTerritory.round();
      double scoreLead = (roundedWhiteTerritory + blackCaptureCount + komi) -
          (roundedBlackTerritory + whiteCaptureCount);

      wq.Color winner = scoreLead > 0 ? wq.Color.white : wq.Color.black;

      return ScoreEstimateResult(
          winner: winner,
          scoreLead: scoreLead.abs(),
          komi: komi,
          ownership: ret,
          black_territory: roundedBlackTerritory,
          white_territory: roundedWhiteTerritory,
          black_capture_count: blackCaptureCount,
          white_capture_count: whiteCaptureCount);
    });
  }

  Future<KataGoVersion?> fetchVersion() async {
    final versionString = await version();

    final parts = versionString.split('+');
    if (parts.length < 2) return null;

    final engineVersion = parts[0];

    final networkPart = parts[1].split('-')[0];
    return (engine: engineVersion, network: networkPart);
  }

  Future<CountingResult> finalScore() {
    /* TODO add ownership maps for final_score (final_status_list) */

    return sendCommand("final_score").then((res) {
      late final wq.Color winner;
      late final double scoreLead;

      if (res.startsWith("B")) {
        winner = wq.Color.black;
      } else if (res.startsWith("W")) {
        winner = wq.Color.white;
      } else {
        throw Exception("Unexpected final_score response: $res");
      }

      final parts = res.split('+');
      if (parts.length == 2) {
        scoreLead = double.tryParse(parts[1]) ?? 0.0;
      } else {
        scoreLead = 0.0;
      }

      return CountingResult(
        winner: winner,
        scoreLead: scoreLead,
      );
    });
  }

  Future<void> name() async => await sendCommand("name");
  Future<void> clearBoard() async => await sendCommand("clear_board");
  Future<String> version() async => await sendCommand("version");
  Future<String> showBoard() async => await sendCommand("showboard");
  Future<void> stop() async => await sendCommand("stop");
  Future<void> quit() async => await sendCommand("quit");

  Future<void> updateBoardsize(int boardSize) async =>
      await sendCommand("boardsize ${this.boardSize = boardSize}");
  Future<void> updateKomi(double komi) async => await sendCommand("komi $komi");
  Future<void> updateHandicap(int handicap) async {
    if (handicap > 1) await sendCommand('fixed_handicap $handicap');
  }

  Future<void> undoMove() async => await sendCommand("undo");
  Future<void> playMove(wq.Move move) async {
    final colorStr = move.col.toString();
    final pointStr = move.p?.toGtp(boardSize);
    await sendCommand("play $colorStr $pointStr");
  }

  Future<wq.Move> genMove(wq.Color color) async {
    final cmd = 'genmove ${color.toString()}';
    final response = await sendCommand(cmd);
    final point = wq.parseGtpPoint(response, boardSize);
    return (col: color, p: point);
  }

  Future<void> startGame(
      int boardSize, Rules rules, double komi, int handicap) async {
    await clearBoard();
    await updateBoardsize(boardSize);
    await updateHandicap(handicap);
    await updateKomi(komi);
    await sendCommand('kata-set-rules ${rules.toString()}');
    await sendCommand("time_settings 0 3 1");
  }

  void close() {
    quit();
    stdoutController.close();
  }
}

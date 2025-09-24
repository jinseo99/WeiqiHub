import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:wqhub/game_client/counting_result.dart';
import 'package:wqhub/katago/katago_analysis.dart';
import 'package:wqhub/katago/katago_engine.dart';
import 'package:wqhub/katago/katago_ios_engine.dart';
import 'package:wqhub/play/score_estimate_result.dart';
import 'package:wqhub/wq/wq.dart' as wq;
import 'package:wqhub/game_client/rules.dart';

enum EngineState { disconnected, connecting, ready, thinking, error }

enum AnalyzeState { preparing, idle, analyzing, error }

enum AnalyzeMode { off, stats, policy }

typedef KataGoVersion = ({String engine, String network});

class KataGo {
  dynamic _engine;
  wq.Color _turn = wq.Color.black;
  KataGoVersion? version;
  bool _isDisposed = false;
  set turn(wq.Color value) {
    _turn = value;
  }

  final ValueNotifier<EngineState> engineState =
      ValueNotifier(EngineState.disconnected);
  final ValueNotifier<AnalyzeState> analyzeState =
      ValueNotifier(AnalyzeState.preparing);
  final ValueNotifier<AnalyzeMode> analyzeMode = ValueNotifier(AnalyzeMode.off);

  final StreamController<KataGoAnalysis> _analysisController =
      StreamController<KataGoAnalysis>.broadcast();
  Stream<KataGoAnalysis> get analysisStream => _analysisController.stream;
  StreamSubscription<KataGoAnalysis>? _analyzeSub;

  void setAnalyzeMode(AnalyzeMode mode) {
    analyzeMode.value = mode;
  }

  /// Connect to the engine
  Future<void> connect() async {
    try {
      engineState.value = EngineState.connecting;
      if (Platform.isIOS) {
        _engine = await KataGoIOSEngine.initEngine();
      } else {
        _engine = await KataGoEngine.initEngine();
      }
      version = await _engine?.fetchVersion();
      engineState.value = EngineState.ready;
      analyzeState.value = AnalyzeState.idle;
    } catch (_) {
      if (_isDisposed) return;
      engineState.value = EngineState.error;
    }
  }

  Future<void> startGame({
    int boardSize = 19,
    Rules rules = Rules.chinese,
    double komi = 7.5,
    int handicap = 0,
  }) async {
    await _engine!.startGame(boardSize, rules, komi, handicap);
    engineState.value = EngineState.ready;
  }

  Future<T?> actionWrapperWithReturn<T>(Future<T> Function() action,
      {bool doAnalyze = true}) async {
    engineState.value = EngineState.thinking;
    try {
      final result = await action();
      engineState.value = EngineState.ready;
      if (doAnalyze && analyzeState.value == AnalyzeState.analyzing) analyze();
      return result;
    } catch (e, trace) {
      engineState.value = EngineState.error;
      log('Katago Command Error: $e', stackTrace: trace);
      return null;
    }
  }

  Future<T?> actionWrapper<T>(Future<T> Function() action,
      {bool doAnalyze = true}) async {
    engineState.value = EngineState.thinking;
    try {
      action();
      engineState.value = EngineState.ready;
      if (doAnalyze && analyzeState.value == AnalyzeState.analyzing) analyze();
      return null;
    } catch (e, trace) {
      engineState.value = EngineState.error;
      log('Katago Command Error: $e', stackTrace: trace);
      return null;
    }
  }

  Future<void> name() {
    analyzeState.value = AnalyzeState.idle;
    return actionWrapper(() => _engine!.name());
  }

  Future<void> stop() {
    analyzeState.value = AnalyzeState.idle;
    return actionWrapper(() => _engine!.stop());
  }

  Future<wq.Move?> genMove(wq.Color color) {
    _turn = color;
    return actionWrapperWithReturn(() => _engine!.genMove(color));
  }

  Future<void> playMove(wq.Move move, {bool doAnalyze = true}) {
    _turn = move.col.opposite;
    return actionWrapper(() => _engine!.playMove(move), doAnalyze: doAnalyze);
  }

  Future<void> undoMove({bool doAnalyze = true}) {
    _turn = _turn.opposite;
    return actionWrapper(() => _engine!.undoMove(), doAnalyze: doAnalyze);
  }

  Future<void> clearBoard({bool doAnalyze = false}) {
    return actionWrapper(() => _engine!.clearBoard(), doAnalyze: doAnalyze);
  }

  Future<void> updateBoardsize(int boardSize, {bool doAnalyze = false}) {
    return actionWrapper(() => _engine!.updateBoardsize(boardSize),
        doAnalyze: doAnalyze);
  }

  Future<void> updateHandicap(int handicap, {bool doAnalyze = false}) {
    return actionWrapper(() => _engine!.updateHandicap(handicap),
        doAnalyze: doAnalyze);
  }

  Future<void> updateKomi(double komi, {bool doAnalyze = false}) {
    return actionWrapper(() => _engine!.updateKomi(komi), doAnalyze: doAnalyze);
  }

  Future<CountingResult?> score() {
    return actionWrapperWithReturn(() => _engine!.finalScore());
  }

  Future<ScoreEstimateResult?> estimate({
    required wq.Color? Function(int, int) stateAt,
    required wq.Color color,
    required int blackCaptureCount,
    required int whiteCaptureCount,
    required double komi,
  }) {
    return actionWrapperWithReturn(() => _engine!.estimate(
        stateAt, color, blackCaptureCount, whiteCaptureCount, komi,
        isAnalyze: analyzeState.value == AnalyzeState.analyzing));
  }

  Future<void> analyze() async {
    await _analyzeSub?.cancel();

    engineState.value = EngineState.thinking;
    analyzeState.value = AnalyzeState.analyzing;

    _analyzeSub = _engine!.analyzeStream(_turn).listen((status) {
      if (engineState.value == EngineState.thinking)
        engineState.value = EngineState.ready;
      _analysisController.add(status);
    }, onDone: () => _analyzeSub = null, onError: (_) => _analyzeSub = null);
  }

  Future<wq.Move?> passThenGenMove() async {
    await playMove((col: _turn, p: (-1, -1)));
    final mv = await genMove(_turn.opposite);
    await undoMove();
    await undoMove();
    return mv;
  }

  void dispose() {
    _isDisposed = true;
    _engine?.close();
    _analysisController.close();
    engineState.dispose();
    analyzeState.dispose();
  }
}

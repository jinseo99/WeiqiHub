import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:wqhub/game_client/counting_result.dart';
import 'package:wqhub/game_client/rules.dart';
import 'package:wqhub/katago/katago_analysis.dart';
import 'package:wqhub/katago/katago_base_engine.dart';
import 'package:wqhub/play/score_estimate_result.dart';
import 'package:wqhub/wq/wq.dart' as wq;

class KataGoEngine extends KataGoBaseEngine {
  final Process _process;

  KataGoEngine._internal(
      {required Process process, required super.stdoutController})
      : _process = process;

  /// Start KataGo process and wait until "GTP ready"
  static Future<KataGoEngine> initEngine() async {
    final process = await Process.start(
      'assets/katago/katago',
      [
        'gtp',
        '-model',
        'assets/katago/kata1-b18c384nbt-s9996604416-d4316597426.bin.gz',
        '-config',
        'assets/katago/gtp.cfg',
      ],
      runInShell: true,
    );

    // Broadcast stream to allow multiple listeners
    final stdoutController = StreamController<String>.broadcast();

    // Listen once on stdout
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      stdoutController.add(line);
    });

    // Listen once on stderr
    process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      stdoutController.add(line); // also feed to controller if needed
    });

    // Wait for GTP ready
    await stdoutController.stream
        .firstWhere((line) => line.contains('GTP ready'));

    return KataGoEngine._internal(
      process: process,
      stdoutController: stdoutController,
    );
  }

  @override
  void sendRawCommand(String command) => _process.stdin.writeln(command);

  @override
  void close() {
    _process.kill();
    super.close();
  }
}

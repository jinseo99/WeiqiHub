import 'dart:async';
import 'package:flutter/services.dart';
import 'package:wqhub/katago/katago_base_engine.dart';
import 'package:wqhub/katago/native_bridge.dart';

class KataGoIOSEngine extends KataGoBaseEngine {
  late final StreamSubscription _eventSub;

  KataGoIOSEngine._internal(
      {required super.stdoutController, required StreamSubscription eventSub}) {
    _eventSub = eventSub;
  }

  static Future<KataGoIOSEngine> initEngine({
    String modelPath =
        'assets/katago/kata1-b18c384nbt-s9996604416-d4316597426.bin.gz',
    String configPath = 'assets/katago/gtp.cfg',
    int nnLen = 19,
    bool useMetal = true,
    String? coremlModelPath,
    String? humanCoremlModelPath,
    bool humanSLEnabled = false,
  }) async {
    await NativeBridge.runGtp(
      modelPath: modelPath,
      configPath: configPath,
      nnLen: nnLen,
      useMetal: useMetal,
      coremlModelPath: coremlModelPath,
      humanCoremlModelPath: humanCoremlModelPath,
      humanSLEnabled: humanSLEnabled,
    );

    final stdoutController = StreamController<String>.broadcast();
    final eventChannel =
        EventChannel('com.katago/lines').receiveBroadcastStream();
    final eventSub = eventChannel.listen((line) {
      stdoutController.add(line as String);
    });
    return KataGoIOSEngine._internal(
        stdoutController: stdoutController, eventSub: eventSub);
  }

  @override
  void sendRawCommand(String command) async =>
      await NativeBridge.sendCommand(command);

  @override
  void close() {
    _eventSub.cancel();
    NativeBridge.sendCommand('quit');
    NativeBridge.sendMessage('\n');
    super.close();
  }
}

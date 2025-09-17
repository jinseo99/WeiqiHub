import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.katago/bridge');

  /// Starts KataGo GTP on a background thread.
  /// Returns "started" when the native side has launched the thread.
  static Future<void> runGtp({
    String? modelPath,
    bool useMetal = true,
    String? coremlModelPath,
    String? humanCoremlModelPath,
    String? configPath,
    required int nnLen,
    bool humanSLEnabled = false,
  }) async {
    final args = <String, Object?>{
      'modelPath': modelPath,
      'useMetal': useMetal,
      'coremlModelPath': coremlModelPath,
      'humanCoremlModelPath': humanCoremlModelPath,
      'configPath': configPath,
      'nnLen': nnLen,
      'humanSLEnabled': humanSLEnabled,
    };
    await _channel.invokeMethod<String>('runGtp', args);
  }

  /// Sends a raw GTP command to KataGo.
  static Future<void> sendCommand(String command) async {
    await _channel.invokeMethod<void>('sendCommand', {'command': command});
  }

  /// Sends a message (stdin) to KataGo.
  static Future<void> sendMessage(String message) async {
    await _channel.invokeMethod<void>('sendMessage', {'message': message});
  }
}

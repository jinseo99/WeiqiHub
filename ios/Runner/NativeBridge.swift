import Foundation
@preconcurrency import Flutter
import KataGoInterface

final class NativeBridge: NSObject {
    private let channelName = "com.katago/bridge"
    private let eventName = "com.katago/lines"
    private var messageTask: Task<Void, Never>?
    
    func register(with messenger: FlutterBinaryMessenger) {
        // MethodChannel
        let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
        channel.setMethodCallHandler(handle)

        let eventChannel = FlutterEventChannel(name: eventName, binaryMessenger: messenger)
        eventChannel.setStreamHandler(KataGoStreamHandler.shared)
    }

    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult){
        switch call.method {
        case "getMessageLine":
            result(KataGoHelper.getMessageLine())

        case "sendCommand":
            guard let args = call.arguments as? [String: Any],
                  let command = args["command"] as? String else {
                result(FlutterError(code: "INVALID_ARGUMENT", message: "command is required", details: nil))
                return
            }
            KataGoHelper.sendCommand(command)
            result(nil)

        case "sendMessage":
            guard let args = call.arguments as? [String: Any],
                  let message = args["message"] as? String else {
                result(FlutterError(code: "INVALID_ARGUMENT", message: "message is required", details: nil))
                return
            }
            messageTask?.cancel()

            Task {
                try? await Task.sleep(for: .seconds(1))
                KataGoHelper.sendMessage(message)
            }
            result(nil)

        case "runGtp":
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGUMENT", message: "Expected map", details: nil))
                return
            }

            let modelPath = Bundle.main.path(
                forResource: FlutterDartProject.lookupKey(
                    forAsset: "assets/katago/kata1-b18c384nbt-s9996604416-d4316597426.bin.gz"),
                ofType: nil)

            let useMetal = (args["useMetal"] as? Bool) ?? false
            let coremlModelPath = args["coremlModelPath"] as? String
            let humanCoremlModelPath = args["humanCoremlModelPath"] as? String
            let configPath = Bundle.main.path(
                forResource: FlutterDartProject.lookupKey(forAsset: "assets/katago/gtp.cfg"),
                ofType: nil)

            let humanSLEnabled = (args["humanSLEnabled"] as? Bool) ?? false
            let nnLen: Int
            if let v = args["nnLen"] as? Int {
                nnLen = v
            } else if let v = args["nnLen"] as? NSNumber {
                nnLen = v.intValue
            } else {
                result(FlutterError(code: "MISSING_ARGUMENT", message: "nnLen is required", details: nil))
                return
            }

            // Start background thread
            let thread = Thread {
                KataGoHelper.runGtp(modelPath: modelPath,
                                    useMetal: useMetal,
                                    coremlModelPath: coremlModelPath,
                                    humanCoremlModelPath: humanCoremlModelPath,
                                    configPath: configPath,
                                    nnLen: nnLen,
                                    humanSLEnabled: humanSLEnabled)
                print("KataGo GTP thread exited")
            }
            thread.stackSize = 4096 * 256
            thread.start()

            messageTask = Task {
                while true {
                    if Task.isCancelled {
                        print("Message fetching task cancelled")
                        break
                    }
                    print("Fetching KataGo line...")
                    let line = KataGoHelper.getMessageLine()
                    print("KataGo line: \(line)")
                    await KataGoStreamHandler.shared.pushLine(line)
                    try? await Task.sleep(nanoseconds: 10000000) // Sleep for 0.01 seconds
                }
            }
        

            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
}

final class KataGoStreamHandler: NSObject, FlutterStreamHandler, @unchecked Sendable {
    static let shared = KataGoStreamHandler()
    private var eventSink: FlutterEventSink?

    func onListen(withArguments args: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }

    func onCancel(withArguments args: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    @MainActor
    func pushLine(_ line: String) {
        self.eventSink?(line)
    }
}

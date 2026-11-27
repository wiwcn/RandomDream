import Foundation
import Flutter
import UIKit

/// iOS implementation of the platform channel.
///
/// iOS does not allow third-party apps to change the system wallpaper, and
/// Core ML / Metal inference is intentionally reserved for a future release.
/// The plugin therefore keeps settings and generated files local, reports an
/// honest capability list, and rejects wallpaper application with a clear
/// PlatformException that the Dart layer turns into a user-visible message.
final class RandomDreamPlugin: NSObject, FlutterPlugin {
    private let channel: FlutterMethodChannel
    private let defaults = UserDefaults.standard
    private let fileManager = FileManager.default

    init(messenger: FlutterBinaryMessenger) {
        channel = FlutterMethodChannel(
            name: "com.randomdream.random_dream/core",
            binaryMessenger: messenger
        )
        super.init()
    }

    static func register(with registrar: FlutterPluginRegistrar) {
        let plugin = RandomDreamPlugin(messenger: registrar.messenger())
        registrar.addMethodCallDelegate(plugin, channel: plugin.channel)
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any] ?? [:]
        switch call.method {
        case "getDeviceCapabilities":
            result([
                [
                    "backend": "demo_renderer",
                    "available": true,
                    "reason": "iOS 版本暂未接入 Metal/Core ML，使用演示渲染器"
                ]
            ])
        case "getDeviceInfo":
            result([
                "model": UIDevice.current.model,
                "soc": "apple-silicon",
                "isCharging": UIDevice.current.batteryState != .unplugged,
                "batteryLevel": Int(UIDevice.current.batteryLevel * 100),
                "androidVersion": UIDevice.current.systemVersion
            ])
        case "getStorageDirectory":
            result(storageDirectory().path)
        case "getCurrentLocation":
            result(nil)
        case "readSetting":
            result(defaults.string(forKey: args["key"] as? String ?? ""))
        case "writeSetting":
            if let key = args["key"] as? String, let value = args["value"] as? String {
                defaults.set(value, forKey: key)
            }
            result(nil)
        case "startInference":
            result(FlutterError(
                code: "NO_MODEL",
                message: "iOS 版尚未接入 Core ML / Metal 推理后端",
                details: nil
            ))
        case "cancelInference":
            result(nil)
        case "setWallpaper":
            result(FlutterError(
                code: "UNSUPPORTED",
                message: "iOS 不允许第三方应用直接修改系统壁纸",
                details: nil
            ))
        case "listModels":
            result(listModels())
        case "importModel":
            result(FlutterError(code: "UNSUPPORTED", message: "请使用文件 App 导入", details: nil))
        case "scheduleNightJob":
            result(nil)
        case "requestIgnoreBatteryOptimizations":
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func storageDirectory() -> URL {
        let url = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("randomdream", isDirectory: true)
        if !fileManager.fileExists(atPath: url.path) {
            try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    private func listModels() -> [[String: Any]] {
        guard let names = try? fileManager.contentsOfDirectory(atPath: storageDirectory().path) else {
            return []
        }
        return names.filter { $0.hasSuffix(".mlmodelc") }.map { name in
            [
                "id": name,
                "name": name,
                "format": "coreml",
                "backend": "metal_gpu",
                "sizeMb": 0,
                "path": storageDirectory().appendingPathComponent(name).path,
                "installed": true
            ]
        }
    }
}

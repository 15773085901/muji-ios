import Flutter
import UIKit
import Photos
import AVFoundation
import ImageIO
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var liveChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LivePhotoPlugin") {
      let ch = FlutterMethodChannel(name: "xyq/livephoto", binaryMessenger: registrar.messenger())
      ch.setMethodCallHandler { [weak self] call, result in
        guard call.method == "saveLivePhoto",
              let args = call.arguments as? [String: Any],
              let imgPath = args["image"] as? String,
              let vidPath = args["video"] as? String else {
          result(FlutterMethodNotImplemented)
          return
        }
        self?.saveLivePhoto(imagePath: imgPath, videoPath: vidPath) { ok, err in
          DispatchQueue.main.async {
            if ok {
              result(true)
            } else {
              result(FlutterError(code: "live_save_failed", message: err ?? "保存实况失败", details: nil))
            }
          }
        }
      }
      self.liveChannel = ch
    }
  }

  /// 把「一张图 + 一段 mov」保存为 iPhone 相册里的系统实况照片（Live Photo）
  /// 1) 静态图写入 MakerApple.17 = 配对 ID
  /// 2) 视频写入 com.apple.quicktime.content.identifier = 同一个配对 ID
  /// 3) PHAssetCreationRequest 用 .photo + .pairedVideo 一起写入
  private func saveLivePhoto(imagePath: String, videoPath: String, completion: @escaping (Bool, String?) -> Void) {
    let identifier = UUID().uuidString
    DispatchQueue.global(qos: .userInitiated).async {
      // ---- 1. 静态图（源文件可能是 WebP）转 JPEG 并写入配对 ID ----
      guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: imagePath) as CFURL, nil),
            let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        completion(false, "静态图解码失败")
        return
      }
      let jpgURL = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("lp_\(identifier).jpg")
      guard let dest = CGImageDestinationCreateWithURL(
        jpgURL as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
        completion(false, "静态图创建失败")
        return
      }
      let props: [CFString: Any] = [
        kCGImageDestinationLossyCompressionQuality: 0.92,
        kCGImagePropertyMakerAppleDictionary: ["17": identifier],
      ]
      CGImageDestinationAddImage(dest, cg, props as CFDictionary)
      guard CGImageDestinationFinalize(dest) else {
        completion(false, "静态图写入失败")
        return
      }

      // ---- 2. 视频写入同一个配对 ID ----
      let asset = AVURLAsset(url: URL(fileURLWithPath: videoPath))
      guard let export = AVAssetExportSession(
        asset: asset, presetName: AVAssetExportPresetPassthrough) else {
        completion(false, "视频导出初始化失败")
        return
      }
      let movURL = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("lp_\(identifier).mov")
      let item = AVMutableMetadataItem()
      item.keySpace = AVMetadataKeySpace.quickTimeMetadata
      item.key = "com.apple.quicktime.content.identifier" as NSString
      item.value = identifier as NSString
      export.metadata = [item]
      export.outputURL = movURL
      export.outputFileType = .mov
      export.exportAsynchronously {
        if export.status != .completed {
          try? FileManager.default.removeItem(at: jpgURL)
          completion(false, export.error?.localizedDescription ?? "视频导出失败")
          return
        }

        // ---- 3. 写入相册（photo + pairedVideo 同一请求） ----
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
          guard status == .authorized || status == .limited else {
            completion(false, "没有相册写入权限")
            return
          }
          PHPhotoLibrary.shared().performChanges({
            let req = PHAssetCreationRequest.forAsset()
            req.addResource(with: .photo, fileURL: jpgURL, options: nil)
            let opt = PHAssetResourceCreationOptions()
            opt.shouldMoveFile = false
            req.addResource(with: .pairedVideo, fileURL: movURL, options: opt)
          }, completionHandler: { ok, error in
            if ok {
              try? FileManager.default.removeItem(at: jpgURL)
              try? FileManager.default.removeItem(at: movURL)
            }
            completion(ok, error?.localizedDescription)
          })
        }
      }
    }
  }
}

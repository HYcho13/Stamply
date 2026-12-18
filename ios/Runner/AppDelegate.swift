import Flutter
import GoogleMaps
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Google 지도 SDK 키: ios/Flutter/Secrets.xcconfig의 MAPS_API_KEY → Info.plist GMSApiKey
    if let key = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String, !key.isEmpty {
      GMSServices.provideAPIKey(key)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // 여권 내보내기: PNG를 사진 앱에 저장
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "StamplyGallery") {
      let channel = FlutterMethodChannel(name: "stamply/gallery", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        guard call.method == "saveImage",
              let args = call.arguments as? [String: Any],
              let data = (args["bytes"] as? FlutterStandardTypedData)?.data else {
          result(FlutterMethodNotImplemented)
          return
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
          guard status == .authorized || status == .limited else {
            DispatchQueue.main.async { result(FlutterError(code: "permission", message: "사진 저장 권한이 필요해요", details: nil)) }
            return
          }
          PHPhotoLibrary.shared().performChanges({
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
          }) { ok, error in
            DispatchQueue.main.async {
              if ok { result(true) } else { result(FlutterError(code: "save_failed", message: error?.localizedDescription, details: nil)) }
            }
          }
        }
      }
    }
  }
}

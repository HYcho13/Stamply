import 'package:flutter/services.dart';

/// 이미지를 기기 갤러리(사진 앱)에 저장한다. 네이티브 쪽은 MainActivity.kt(MediaStore), AppDelegate.swift(PHPhotoLibrary).
class Gallery {
  static const _ch = MethodChannel('stamply/gallery');

  /// PNG 바이트 저장. 권한이 없으면 [PlatformException] code 'permission'.
  static Future<bool> savePng(Uint8List bytes, {required String name}) async => await _ch.invokeMethod<bool>('saveImage', {'bytes': bytes, 'name': name}) ?? false;
}

import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new_min/ffprobe_kit.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import 'media_files.dart';
import 'video_compressor.dart';

/// 갤러리에서 사진·영상을 여러 개 골라 앱의 media/ 폴더로 가져온다.
/// 사진은 그대로 복사(긴 변 2400px까지), 영상은 720p·무음으로 압축한다.
class MediaImport {
  MediaImport({MediaFiles? files, VideoCompressor compressor = const VideoCompressor()})
      : _files = files ?? MediaFiles.instance,
        _compressor = compressor;
  final MediaFiles _files;
  final VideoCompressor _compressor;

  static const _videoExt = {'.mp4', '.mov', '.m4v', '.3gp', '.webm', '.mkv', '.avi'};

  static bool isVideoPath(String path) {
    final dot = path.lastIndexOf('.');
    return dot >= 0 && _videoExt.contains(path.substring(dot).toLowerCase());
  }

  /// 고르기 창을 띄운다. 아무것도 안 고르면 빈 목록.
  Future<List<XFile>> pick() => ImagePicker().pickMultipleMedia(maxWidth: 2400, maxHeight: 2400, imageQuality: 88);

  /// 고른 파일 하나를 가져온다. [onVideo]는 영상 압축을 시작할 때 불린다(진행 표시용).
  Future<MediaItem> importOne(XFile x, {void Function()? onVideo}) async {
    final video = (x.mimeType?.startsWith('video/') ?? false) || isVideoPath(x.path) || isVideoPath(x.name);
    if (!video) {
      final rel = await _files.import(x.path, prefix: 'p');
      return MediaItem(path: rel, kind: MediaKind.image, aspect: await imageAspect(_files.resolve(rel)));
    }
    onVideo?.call();
    final rel = await _files.reserve('.mp4', prefix: 'v');
    try {
      await _compressor.compress(x.path, _files.resolve(rel));
    } catch (_) {
      await _files.delete(rel);
      rethrow;
    }
    return MediaItem(path: rel, kind: MediaKind.video, aspect: await videoAspect(_files.resolve(rel)));
  }

  /// 사진의 가로/세로. 작게 디코딩해서 회전(EXIF)이 반영된 크기를 얻는다.
  static Future<double> imageAspect(String path) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final codec = await ui.instantiateImageCodecWithSize(buffer, getTargetSize: (w, h) => ui.TargetImageSize(width: w > 96 ? 96 : w));
    final img = (await codec.getNextFrame()).image;
    final a = img.width / img.height;
    img.dispose();
    codec.dispose();
    return a;
  }

  /// 압축한 영상의 가로/세로. 압축할 때 회전을 이미 적용했으므로 저장된 크기 그대로다.
  /// (video_player로 재면 망가진 파일에서 끝나지 않는 일이 있어 FFprobe로 잰다)
  static Future<double> videoAspect(String path) async {
    try {
      final session = await FFprobeKit.getMediaInformation(path).timeout(const Duration(seconds: 5));
      final streams = session.getMediaInformation()?.getStreams() ?? const [];
      final v = streams.where((s) => s.getType() == 'video').firstOrNull;
      final w = v?.getWidth(), h = v?.getHeight();
      if (w != null && h != null && w > 0 && h > 0) return w / h;
    } catch (_) {}
    return 16 / 9;
  }
}

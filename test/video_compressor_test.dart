import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/services/media_import.dart';
import 'package:stamply/services/video_compressor.dart';

void main() {
  test('기기마다 하드웨어 H.264를 먼저, 안 되면 mpeg4', () {
    expect(VideoCompressor.encodersFor(TargetPlatform.android), [VideoEncoder.mediacodec, VideoEncoder.mpeg4]);
    expect(VideoCompressor.encodersFor(TargetPlatform.iOS), [VideoEncoder.videotoolbox, VideoEncoder.mpeg4]);
  });

  test('소리를 빼고, 짧은 변을 720까지 줄이고, 결과는 mp4', () {
    final args = VideoCompressor.arguments('/in/IMG_1.MOV', '/docs/media/v_1.mp4', VideoEncoder.mediacodec);
    expect(args.first, '-y');
    expect(args.sublist(1, 3), ['-i', '/in/IMG_1.MOV']);
    expect(args, contains('-an'));
    final vf = args[args.indexOf('-vf') + 1];
    expect(vf, contains('min(720,iw)'));
    expect(vf, contains('min(720,ih)'));
    expect(vf, contains('-2')); // 짝수 크기
    expect(args.sublist(args.indexOf('-c:v'), args.indexOf('-c:v') + 2), ['-c:v', 'h264_mediacodec']);
    expect(args.last, '/docs/media/v_1.mp4');
  });

  test('확장자로 영상을 알아본다', () {
    expect(MediaImport.isVideoPath('/a/b/IMG_0001.MOV'), isTrue);
    expect(MediaImport.isVideoPath('clip.mp4'), isTrue);
    expect(MediaImport.isVideoPath('photo.HEIC'), isFalse);
    expect(MediaImport.isVideoPath('no_extension'), isFalse);
  });
}

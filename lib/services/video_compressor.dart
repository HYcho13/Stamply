import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:flutter/foundation.dart';

/// 엽서 영상을 720p(짧은 변 720), 소리 없이 다시 인코딩한다.
///
/// LGPL 빌드(ffmpeg_kit_flutter_new_min)를 쓰므로 GPL인 libx264는 없다.
/// 기기의 하드웨어 H.264 인코더(Android MediaCodec, iOS VideoToolbox)를 먼저 쓰고,
/// 실패하거나 멈추면 FFmpeg 내장 mpeg4 인코더로 한 번 더 한다.
class VideoCompressor {
  const VideoCompressor({this.stallTimeout = const Duration(seconds: 12)});

  /// 이 시간 동안 인코딩한 프레임 수가 늘지 않으면 멈춘 것으로 보고 다음 인코더로 넘어간다.
  /// (에뮬레이터의 소프트웨어 MediaCodec 인코더는 출력 없이 멈추는 일이 있다)
  final Duration stallTimeout;

  /// 짧은 변의 최대 길이(720p)
  static const shortSide = 720;

  /// 이보다 작은 결과 파일은 영상이 들어 있지 않은 것으로 본다
  static const minOutputBytes = 1024;

  /// 시도할 인코더 순서
  static List<VideoEncoder> encodersFor(TargetPlatform platform) => switch (platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => const [VideoEncoder.videotoolbox, VideoEncoder.mpeg4],
        TargetPlatform.android => const [VideoEncoder.mediacodec, VideoEncoder.mpeg4],
        _ => const [VideoEncoder.mpeg4],
      };

  /// FFmpeg 인자. 짧은 변이 720보다 크면 줄이고(작으면 그대로), 가로세로 비율과 회전은 지키고, 소리는 뺀다.
  static List<String> arguments(String input, String output, VideoEncoder encoder) => [
        '-y',
        '-i', input,
        '-an', // 소리 없음
        '-map_metadata', '-1',
        // 짧은 변 기준으로 720까지 줄이고, 인코더가 요구하는 짝수 크기로 맞춘다. 회전 정보는 FFmpeg가 미리 적용한다.
        '-vf', "scale='if(lte(iw,ih),min($shortSide,iw),-2)':'if(lte(iw,ih),-2,min($shortSide,ih))',format=${encoder.pixelFormat}",
        ...encoder.args,
        '-movflags', '+faststart',
        output,
      ];

  /// [input]을 압축해 [output](.mp4)에 쓴다. 쓴 인코더를 돌려주고, 모두 실패하면 예외.
  Future<VideoEncoder> compress(String input, String output, {TargetPlatform? platform}) async {
    final tried = <String>[];
    for (final enc in encodersFor(platform ?? defaultTargetPlatform)) {
      debugPrint('[video] ${enc.name} 시작');
      final (ok, frames, log) = await _run(arguments(input, output, enc));
      final f = File(output);
      final size = await f.exists() ? await f.length() : 0;
      // 성공이라고 해도 프레임을 하나도 못 썼으면(빈 mp4) 실패로 본다. 에뮬레이터 MediaCodec에서 실제로 일어난다.
      final good = ok && frames > 0 && size >= minOutputBytes;
      debugPrint('[video] ${enc.name} ${good ? '성공' : '실패'} (frames $frames, $size B)');
      if (good) return enc;
      if (await f.exists()) await f.delete();
      tried.add('${enc.name}: frames $frames, $size B ${log.length > 400 ? log.substring(log.length - 400) : log}');
    }
    throw VideoCompressException(tried);
  }

  /// 한 번 실행한다. 진행이 [stallTimeout] 동안 멈추면 취소하고 실패로 돌려준다.
  /// (성공 여부, 인코딩한 프레임 수, 실패 로그)
  Future<(bool, int, String)> _run(List<String> args) async {
    final done = Completer<bool>();
    var lastFrame = -1;
    var lastProgress = DateTime.now();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (s) async {
        final ok = ReturnCode.isSuccess(await s.getReturnCode());
        if (!done.isCompleted) done.complete(ok);
      },
      null,
      (stats) {
        if (stats.getVideoFrameNumber() != lastFrame) {
          lastFrame = stats.getVideoFrameNumber();
          lastProgress = DateTime.now();
        }
      },
    );
    var stalled = false;
    final watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!done.isCompleted && DateTime.now().difference(lastProgress) > stallTimeout) {
        stalled = true;
        done.complete(false);
        unawaited(FFmpegKit.cancel(session.getSessionId()));
      }
    });
    final ok = await done.future;
    watchdog.cancel();
    if (ok) return (true, lastFrame, '');
    if (stalled) return (false, lastFrame, 'stalled');
    // 멈춘 세션의 로그를 기다리다 같이 멈추지 않게 시간을 둔다
    final log = await session.getAllLogsAsString(2000).timeout(const Duration(seconds: 3), onTimeout: () => null);
    return (false, lastFrame, log ?? 'failed');
  }
}

enum VideoEncoder {
  mediacodec('nv12', ['-c:v', 'h264_mediacodec', '-b:v', '2500k', '-g', '60']),
  videotoolbox('yuv420p', ['-c:v', 'h264_videotoolbox', '-b:v', '2500k', '-g', '60', '-allow_sw', '1']),
  mpeg4('yuv420p', ['-c:v', 'mpeg4', '-q:v', '4', '-g', '60']);

  const VideoEncoder(this.pixelFormat, this.args);
  final String pixelFormat;
  final List<String> args;
}

class VideoCompressException implements Exception {
  VideoCompressException(this.attempts);
  final List<String> attempts;
  @override
  String toString() => '영상 압축 실패\n${attempts.join('\n---\n')}';
}

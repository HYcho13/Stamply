import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../models/models.dart';
import 'media_files.dart';

/// 영상 재생기를 같이 쓰고 잠깐 남겨 두는 곳.
///
/// 영상마다 재생기를 새로 만들고 여는 데 시간이 오래 걸려서(특히 여러 개를 한꺼번에),
/// - 같은 영상은 재생기 하나를 같이 쓰고(Hero로 날아가는 동안, 탭을 오갈 때),
/// - 다 쓴 재생기는 바로 버리지 않고 최근 [keepIdle]개까지 남겨 두었다가 다시 쓰고,
/// - 한꺼번에 여는 재생기는 [maxOpening]개까지만 둔다(나머지는 차례를 기다린다).
class VideoPool {
  VideoPool._();
  static final instance = VideoPool._();

  static const keepIdle = 4;
  static const maxOpening = 2;

  final _live = <String, PooledVideo>{};
  final _idle = <String, PooledVideo>{}; // 넣은 순서를 지킨다(가장 오래 쉰 것부터 버린다)
  int _opening = 0;
  final _waiting = Queue<Completer<void>>();

  /// [m]의 재생기(소리 없음, 반복). 다 쓰면 [release]를 꼭 부른다.
  PooledVideo acquire(MediaItem m) {
    final key = _key(m);
    final e = _live[key] ?? _idle.remove(key) ?? _open(m);
    _live[key] = e;
    e.users++;
    return e;
  }

  void release(MediaItem m) {
    final key = _key(m);
    final e = _live[key];
    if (e == null) return;
    if (--e.users > 0) return;
    _live.remove(key);
    if (e.failed) {
      e.c.dispose();
      return;
    }
    e.c.pause();
    _idle[key] = e;
    while (_idle.length > keepIdle) {
      final old = _idle.remove(_idle.keys.first)!;
      old.c.dispose();
    }
  }

  static String _key(MediaItem m) => '${m.isAsset ? 'a' : 'f'}:${m.path}';

  PooledVideo _open(MediaItem m) {
    final opts = VideoPlayerOptions(mixWithOthers: true);
    final c = m.isAsset
        ? VideoPlayerController.asset(m.path, videoPlayerOptions: opts)
        : VideoPlayerController.file(File(MediaFiles.instance.resolve(m.path)), videoPlayerOptions: opts);
    final e = PooledVideo(c);
    e.ready = _turn(() async {
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
    }).catchError((Object err) {
      e.failed = true;
      throw err;
    });
    return e;
  }

  /// 한꺼번에 [maxOpening]개까지만 연다
  Future<void> _turn(Future<void> Function() job) async {
    if (_opening >= maxOpening) {
      final wait = Completer<void>();
      _waiting.add(wait);
      await wait.future;
    }
    _opening++;
    try {
      await job();
    } finally {
      _opening--;
      if (_waiting.isNotEmpty) _waiting.removeFirst().complete();
    }
  }
}

class PooledVideo {
  PooledVideo(this.c);
  final VideoPlayerController c;

  /// 재생기가 열리면 끝난다(실패하면 오류)
  late Future<void> ready;
  int users = 0;
  bool failed = false;
}

/// 영상의 첫 장면 그림(포스터). 재생기가 열리기 전에 바로 보여주고, 작은 미리보기는 이것만 쓴다.
/// 한 번 만든 그림은 캐시 폴더에 두고 다시 쓴다. 만들 수 없으면(테스트, 오류) null.
class VideoPosters {
  VideoPosters._();
  static final instance = VideoPosters._();

  final _jobs = <String, Future<File?>>{};

  /// 이미 만들어 둔 그림(바로 그릴 수 있게)
  final _done = <String, File>{};

  File? cached(MediaItem m) => _done[m.path];

  Future<File?> poster(MediaItem m) => _jobs[m.path] ??= _make(m).then((f) {
        if (f != null) _done[m.path] = f;
        return f;
      });

  /// 캐시 파일 이름: 경로마다 다르고 파일 이름으로 쓸 수 있게
  @visibleForTesting
  static String fileName(MediaItem m) => '${m.isAsset ? 'a' : 'f'}_${m.path.hashCode.toUnsigned(32).toRadixString(16)}_${m.path.split('/').last.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}.jpg';

  Future<File?> _make(MediaItem m) async {
    try {
      final dir = Directory('${(await getTemporaryDirectory()).path}/video_posters');
      final out = File('${dir.path}/${fileName(m)}');
      if (await out.exists() && await out.length() > 0) return out;
      await dir.create(recursive: true);
      var input = m.isAsset ? null : MediaFiles.instance.resolve(m.path);
      if (m.isAsset) {
        // FFmpeg는 앱 안 asset을 못 읽으므로 한 번 꺼내 둔다
        final tmp = File('${dir.path}/src_${fileName(m)}.mp4');
        if (!await tmp.exists()) {
          final data = await rootBundle.load(m.path);
          await tmp.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
        }
        input = tmp.path;
      }
      final s = await FFmpegKit.executeWithArguments(['-y', '-i', input!, '-frames:v', '1', '-vf', "scale='min(720,iw)':-2", '-q:v', '4', out.path]);
      if (!ReturnCode.isSuccess(await s.getReturnCode()) || !await out.exists()) return null;
      return out;
    } catch (e) {
      debugPrint('영상 포스터 실패: $e');
      return null;
    }
  }
}

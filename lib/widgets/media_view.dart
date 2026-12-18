import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/models.dart';
import '../services/media_files.dart';
import '../services/video_pool.dart';
import 'motion.dart';

/// 사진이나 영상을 꽉 채워 보여준다. 영상은 소리 없이 계속 반복 재생(GIF처럼).
/// 모션 줄이기가 켜져 있으면 영상은 첫 장면으로 멈춰 있고, 직접 열어 본 화면([play])에서만 재생된다.
class MediaView extends StatelessWidget {
  const MediaView(this.media, {super.key, this.fit = BoxFit.cover, this.still = false, this.play = false});
  final MediaItem media;
  final BoxFit fit;

  /// 영상을 재생하지 않고 첫 화면만 보여준다(작은 미리보기용)
  final bool still;

  /// 사용자가 직접 열어 보는 화면(크게 보기, 엽서 상세). 모션 줄이기여도 재생한다.
  final bool play;

  @override
  Widget build(BuildContext context) {
    if (media.isVideo) {
      final stop = still || (!play && Motion.of(context));
      // 멈춘 미리보기는 재생기를 열지 않고 첫 장면 그림만 보여준다(그림을 못 만들면 재생기로 첫 장면)
      return stop ? _Poster(media: media, fit: fit, fallback: true) : _LoopVideo(media: media, fit: fit);
    }
    final img = media.isAsset ? Image.asset(media.path, fit: fit, gaplessPlayback: true) : Image.file(File(MediaFiles.instance.resolve(media.path)), fit: fit, gaplessPlayback: true);
    return SizedBox.expand(child: img);
  }
}

/// 영상의 첫 장면 그림. 아직 없으면 옅은 회색, 만들 수 없으면 [fallback]일 때 멈춘 재생기로.
class _Poster extends StatelessWidget {
  const _Poster({required this.media, required this.fit, this.fallback = false});
  final MediaItem media;
  final BoxFit fit;
  final bool fallback;

  static const blank = ColoredBox(color: Color(0xFFE5E5EA));

  @override
  Widget build(BuildContext context) {
    final ready = VideoPosters.instance.cached(media);
    if (ready != null) return SizedBox.expand(child: Image.file(ready, fit: fit, gaplessPlayback: true));
    return FutureBuilder<File?>(
      future: VideoPosters.instance.poster(media),
      builder: (context, snap) {
        final f = snap.data;
        if (f != null) return SizedBox.expand(child: Image.file(f, fit: fit, gaplessPlayback: true));
        if (snap.connectionState == ConnectionState.done && fallback) return _LoopVideo(media: media, fit: fit, still: true);
        return blank;
      },
    );
  }
}

class _LoopVideo extends StatefulWidget {
  const _LoopVideo({required this.media, required this.fit, this.still = false});
  final MediaItem media;
  final BoxFit fit;
  final bool still;
  @override
  State<_LoopVideo> createState() => _LoopVideoState();
}

class _LoopVideoState extends State<_LoopVideo> {
  late final PooledVideo _v = VideoPool.instance.acquire(widget.media);
  VideoPlayerController get _c => _v.c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _ready = _c.value.isInitialized;
    if (_ready) {
      if (!widget.still) _c.play();
    } else {
      _v.ready.then((_) {
        if (!mounted) return;
        setState(() => _ready = true);
        if (!widget.still) _c.play();
      }, onError: (Object e) => debugPrint('영상 열기 실패: $e'));
    }
  }

  @override
  void dispose() {
    VideoPool.instance.release(widget.media);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 열리는 동안은 첫 장면 그림을 깔아 두고, 열리면 그 위로 영상이 부드럽게 나타난다
    final video = !_ready
        ? null
        : SizedBox.expand(
            child: FittedBox(
              fit: widget.fit,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(width: _c.value.size.width, height: _c.value.size.height, child: VideoPlayer(_c)),
            ),
          );
    return Stack(fit: StackFit.expand, children: [
      _Poster(media: widget.media, fit: widget.fit),
      if (video != null)
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 220),
          builder: (context, t, child) => Opacity(opacity: t, child: child),
          child: video,
        ),
    ]);
  }
}

import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';

/// 사진·영상 파일을 앱 문서 폴더의 `media/` 아래에 두고, DB에는 문서 폴더 기준 상대 경로만 저장한다.
///
/// iOS는 앱을 업데이트하면 문서 폴더의 절대 경로가 바뀌므로 절대 경로를 저장하면 파일을 잃는다.
/// 화면에서 파일을 열 때는 [resolve]로 지금 기기의 절대 경로를 얻는다.
class MediaFiles {
  MediaFiles(String root) : root = _norm(root);

  /// 앱 문서 폴더(슬래시로 정규화)
  final String root;

  static MediaFiles? _instance;
  static MediaFiles get instance => _instance ?? (throw StateError('MediaFiles.init()을 먼저 불러야 해요'));
  static set instance(MediaFiles v) => _instance = v;

  static Future<MediaFiles> init() async {
    final dir = await getApplicationDocumentsDirectory();
    return _instance = MediaFiles(dir.path);
  }

  static const folder = 'media';

  static String _norm(String p) {
    var s = p.replaceAll('\\', '/');
    while (s.length > 1 && s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static bool _isAbsolute(String p) => p.startsWith('/') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(p);

  /// 저장된 경로를 지금 기기에서 열 수 있는 절대 경로로 바꾼다. 예전 절대 경로는 그대로 둔다.
  String resolve(String path) => _isAbsolute(path) ? path : '$root/$path';

  /// 문서 폴더 안의 절대 경로면 상대 경로로, 아니면 null
  String? toRelative(String path) {
    final p = _norm(path);
    return p.startsWith('$root/') ? p.substring(root.length + 1) : null;
  }

  /// 파일을 `media/`로 복사하고 상대 경로를 돌려준다. 이미 문서 폴더 안에 있으면 복사하지 않는다.
  Future<String> import(String source, {String prefix = 'm'}) async {
    final rel = toRelative(source);
    if (rel != null) return rel;
    await Directory('$root/$folder').create(recursive: true);
    final dot = source.lastIndexOf('.');
    final ext = dot > source.lastIndexOf(RegExp(r'[\\/]')) && dot >= 0 ? source.substring(dot).toLowerCase() : '';
    final name = '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_rand.nextInt(1 << 32).toRadixString(36)}$ext';
    final relPath = '$folder/$name';
    await File(source).copy('$root/$relPath');
    return relPath;
  }

  /// media/ 안에 새 파일 자리를 만든다(다른 도구가 결과를 써 넣을 때). 상대 경로를 돌려준다.
  Future<String> reserve(String ext, {String prefix = 'm'}) async {
    await Directory('$root/$folder').create(recursive: true);
    return '$folder/${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_rand.nextInt(1 << 32).toRadixString(36)}$ext';
  }

  /// 앱이 관리하는 파일(상대 경로)만 지운다
  Future<void> delete(String path) async {
    if (_isAbsolute(path)) return;
    final f = File(resolve(path));
    if (await f.exists()) await f.delete();
  }

  static final _rand = Random();
}

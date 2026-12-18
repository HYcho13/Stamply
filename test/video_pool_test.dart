import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/video_pool.dart';

void main() {
  test('포스터 파일 이름: 경로마다 다르고 파일 이름에 쓸 수 없는 글자는 바꾼다', () {
    MediaItem v(String p, {bool asset = false}) => MediaItem(path: p, kind: MediaKind.video, aspect: 1, isAsset: asset);
    final a = VideoPosters.fileName(v('media/trip1/일본 영상.mp4'));
    final b = VideoPosters.fileName(v('media/trip2/일본 영상.mp4'));
    final c = VideoPosters.fileName(v('assets/sample/train.mp4', asset: true));
    expect(a, isNot(b));
    expect(a, matches(RegExp(r'^f_[0-9a-f]+_[A-Za-z0-9._-]+\.jpg$')));
    expect(c, startsWith('a_'));
    expect(c, endsWith('_train.mp4.jpg'));
  });
}

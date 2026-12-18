import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/services/media_files.dart';

void main() {
  late Directory docs, outside;
  late MediaFiles files;
  setUp(() async {
    docs = await Directory.systemTemp.createTemp('stamply_docs');
    outside = await Directory.systemTemp.createTemp('stamply_out');
    files = MediaFiles(docs.path);
  });
  tearDown(() async {
    await docs.delete(recursive: true);
    await outside.delete(recursive: true);
  });

  test('상대 경로는 문서 폴더 기준으로 풀고, 절대 경로는 그대로 둔다', () {
    final m = MediaFiles('/var/mobile/Containers/Data/ABC/Documents/');
    expect(m.resolve('media/a.jpg'), '/var/mobile/Containers/Data/ABC/Documents/media/a.jpg');
    expect(m.resolve('/tmp/x.jpg'), '/tmp/x.jpg');
    expect(MediaFiles(r'C:\docs').resolve(r'D:\x.jpg'), r'D:\x.jpg');
  });

  test('문서 폴더 안의 절대 경로만 상대 경로로 바뀐다', () {
    final m = MediaFiles(r'C:\Users\me\Documents');
    expect(m.toRelative(r'C:\Users\me\Documents\media\a.jpg'), 'media/a.jpg');
    expect(m.toRelative(r'C:\Users\me\Documents2\a.jpg'), isNull);
    expect(m.toRelative('/elsewhere/a.jpg'), isNull);
  });

  test('밖의 파일은 media/로 복사하고 확장자를 지킨다, 이름은 겹치지 않는다', () async {
    final src = File('${outside.path}/IMG_1.HEIC')..writeAsBytesSync([7, 8]);
    final a = await files.import(src.path);
    final b = await files.import(src.path);
    expect(a, matches(RegExp(r'^media/m_.+\.heic$')));
    expect(a, isNot(b));
    expect(File(files.resolve(a)).readAsBytesSync(), [7, 8]);
    expect(src.existsSync(), isTrue);
  });

  test('이미 문서 폴더 안이면 복사하지 않는다', () async {
    final inside = File('${docs.path}/media/x.jpg')..createSync(recursive: true);
    expect(await files.import(inside.path), 'media/x.jpg');
    expect(Directory('${docs.path}/media').listSync().length, 1);
  });

  test('앱이 관리하는 파일만 지운다', () async {
    final rel = await files.import((File('${outside.path}/a.jpg')..writeAsBytesSync([1])).path);
    final ext = File('${outside.path}/b.jpg')..writeAsBytesSync([1]);
    await files.delete(rel);
    await files.delete(ext.path);
    expect(File(files.resolve(rel)).existsSync(), isFalse);
    expect(ext.existsSync(), isTrue);
  });
}

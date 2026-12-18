import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/services/metadata_strip.dart';
import 'package:stamply/sync/sync_engine.dart';

List<int> seg(int marker, List<int> data) => [0xFF, marker, (data.length + 2) >> 8, (data.length + 2) & 0xFF, ...data];

/// GPS 포인터와 회전 값이 든 EXIF(리틀 엔디언)
List<int> exifWithGps(int orientation) {
  final t = ByteData(64);
  t.setUint8(0, 0x49);
  t.setUint8(1, 0x49);
  t.setUint16(2, 42, Endian.little);
  t.setUint32(4, 8, Endian.little);
  t.setUint16(8, 2, Endian.little); // 항목 2개
  t.setUint16(10, 0x0112, Endian.little);
  t.setUint16(12, 3, Endian.little);
  t.setUint32(14, 1, Endian.little);
  t.setUint16(18, orientation, Endian.little);
  t.setUint16(22, 0x8825, Endian.little); // GPS IFD
  t.setUint16(24, 4, Endian.little);
  t.setUint32(26, 1, Endian.little);
  t.setUint32(30, 38, Endian.little);
  return [...'Exif'.codeUnits, 0, 0, ...t.buffer.asUint8List(), ...utf8.encode('GPS 37.5665N 126.9780E')];
}

bool contains(Uint8List b, String s) => latin1.decode(b, allowInvalid: true).contains(s);

void main() {
  final scan = [0x12, 0xFF, 0x00, 0x34, 0xFF, 0xD0, 0x56];
  Uint8List jpeg({int orientation = 6, bool app0 = true}) => Uint8List.fromList([
        0xFF, 0xD8,
        if (app0) ...seg(0xE0, [...'JFIF'.codeUnits, 0, 1, 1, 0, 0, 1, 0, 1, 0, 0]),
        ...seg(0xE1, exifWithGps(orientation)),
        ...seg(0xE1, utf8.encode('http://ns.adobe.com/xap/1.0/\u0000<x:xmpmeta GPSLatitude="37"/>')),
        ...seg(0xE2, [...'ICC_PROFILE'.codeUnits, 0, 1, 1, 9, 9]),
        ...seg(0xE2, [...'MPF'.codeUnits, 0, 7, 7]),
        ...seg(0xED, utf8.encode('Photoshop 3.0 city=Seoul')),
        ...seg(0xFE, utf8.encode('comment')),
        ...seg(0xDB, List.filled(5, 1)),
        ...seg(0xDA, [1, 2, 3]),
        ...scan,
        0xFF, 0xD9,
        // 보조 이미지(게인 맵): 자기 EXIF를 갖고 있다
        0xFF, 0xD8, ...seg(0xE1, exifWithGps(1)), 0xFF, 0xD9,
      ]);

  test('JPEG: 위치·기기 정보는 지우고 회전·색 프로필·사진 데이터는 남긴다', () {
    final out = stripImageMetadata(jpeg());
    expect(contains(out, 'GPS'), isFalse);
    expect(contains(out, 'xmpmeta'), isFalse);
    expect(contains(out, 'Seoul'), isFalse);
    expect(contains(out, 'comment'), isFalse);
    expect(contains(out, 'MPF'), isFalse);
    expect(contains(out, 'ICC_PROFILE'), isTrue);
    expect(jpegOrientation(out), 6);
    // APP0 바로 뒤에 회전 EXIF
    expect(out.sublist(0, 4), [0xFF, 0xD8, 0xFF, 0xE0]);
    expect(out.sublist(20, 22), [0xFF, 0xE1]);
    // 스캔 데이터 그대로, 사진 끝(EOI)에서 끝난다
    final s = out.length - 2 - scan.length;
    expect(out.sublist(s), [...scan, 0xFF, 0xD9]);
    expect(stripImageMetadata(out), out, reason: '두 번 해도 같다');
  });

  test('JPEG: 회전 값이 1이면 EXIF를 아예 넣지 않는다, APP0이 없어도 된다', () {
    final out = stripImageMetadata(jpeg(orientation: 1, app0: false));
    expect(contains(out, 'Exif'), isFalse);
    expect(jpegOrientation(out), isNull);
    final rotated = stripImageMetadata(jpeg(orientation: 8, app0: false));
    expect(rotated.sublist(0, 4), [0xFF, 0xD8, 0xFF, 0xE1]);
    expect(jpegOrientation(rotated), 8);
  });

  test('PNG: 텍스트·EXIF 조각만 지운다', () {
    List<int> chunk(String type, List<int> data) => [
          ...(ByteData(4)..setUint32(0, data.length)).buffer.asUint8List(),
          ...type.codeUnits,
          ...data,
          0, 0, 0, 0,
        ];
    final png = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      ...chunk('IHDR', List.filled(13, 0)),
      ...chunk('eXIf', exifWithGps(6)),
      ...chunk('tEXt', utf8.encode('Location\u0000Seoul')),
      ...chunk('IDAT', [1, 2, 3]),
      ...chunk('IEND', []),
    ]);
    final out = stripImageMetadata(png);
    expect(contains(out, 'GPS'), isFalse);
    expect(contains(out, 'Seoul'), isFalse);
    expect(contains(out, 'IHDR'), isTrue);
    expect(contains(out, 'IDAT'), isTrue);
    expect(out.length, png.length - 12 - exifWithGps(6).length - 12 - 'Location\u0000Seoul'.length);
  });

  test('모르는 형식·깨진 파일은 그대로 돌려준다', () {
    final mp4 = Uint8List.fromList([0, 0, 0, 0x18, ...'ftypmp42'.codeUnits, 1, 2, 3]);
    expect(identical(stripImageMetadata(mp4), mp4), isTrue);
    final broken = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE1, 0x40, 0x00, 1, 2]);
    expect(identical(stripImageMetadata(broken), broken), isTrue);
  });

  test('친구가 보낸 기록의 파일 경로가 media 폴더 밖을 가리키면 받지 않는다', () {
    expect(SyncEngine.isSafeMediaPath('media/p_123_ab.jpg'), isTrue);
    expect(SyncEngine.isSafeMediaPath('media/../shared_prefs/x.xml'), isFalse);
    expect(SyncEngine.isSafeMediaPath('media/a/../../x'), isFalse);
    expect(SyncEngine.isSafeMediaPath('media/..'), isFalse);
    expect(SyncEngine.isSafeMediaPath('media/'), isFalse);
    expect(
        SyncEngine.filesIn({
          'media': [
            {'path': 'media/ok.jpg'},
            {'path': 'media/../../evil.db'},
          ],
          'deco': '{"src":"media/../x.png","b":"media/good.png"}',
        }),
        {'media/ok.jpg', 'media/good.png'});
  });
}

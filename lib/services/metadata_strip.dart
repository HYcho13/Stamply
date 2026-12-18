import 'dart:typed_data';

/// 사진을 서버에 올리기 전에 위치(GPS)·촬영 기기 같은 메타데이터를 지운다.
///
/// * JPEG: EXIF·XMP(APP1), IPTC(APP13), 주석(COM), 다중 사진 정보(MPF)와 사진 끝 뒤에 붙은
///   보조 이미지(HDR 게인 맵·깊이 맵 등, 이것도 EXIF를 갖고 있다)를 지운다.
///   사진이 눕지 않도록 회전(Orientation) 값 하나만 새 EXIF로 다시 넣는다. 색 프로필(ICC)은 둔다.
/// * PNG: eXIf·tEXt·zTXt·iTXt·tIME 조각을 지운다.
/// * 그 밖의 형식(영상 등)은 그대로 돌려준다. 영상은 압축할 때 이미 메타데이터를 뺀다(VideoCompressor).
///
/// 픽셀은 다시 인코딩하지 않으므로 화질이 그대로다. 구조가 깨진 파일은 손대지 않고 그대로 돌려준다.
Uint8List stripImageMetadata(Uint8List bytes) {
  try {
    if (_isJpeg(bytes)) return _stripJpeg(bytes);
    if (_isPng(bytes)) return _stripPng(bytes);
  } on _Malformed {
    return bytes;
  } on RangeError {
    return bytes;
  }
  return bytes;
}

class _Malformed implements Exception {}

bool _isJpeg(Uint8List b) => b.length > 4 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;

const _pngSig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
bool _isPng(Uint8List b) {
  if (b.length < 8) return false;
  for (var i = 0; i < 8; i++) {
    if (b[i] != _pngSig[i]) return false;
  }
  return true;
}

// ── JPEG ─────────────────────────────────────────────

Uint8List _stripJpeg(Uint8List b) {
  final out = BytesBuilder(copy: false);
  out.add(const [0xFF, 0xD8]);
  final orientation = jpegOrientation(b);
  var wroteOrientation = false;
  var pos = 2;

  // 회전 EXIF는 APP0(JFIF)이 있으면 그 바로 뒤, 없으면 맨 앞에 둔다
  void writeOrientation() {
    if (wroteOrientation) return;
    wroteOrientation = true;
    if (orientation != null && orientation >= 2) out.add(_orientationApp1(orientation));
  }

  while (true) {
    if (pos + 1 >= b.length || b[pos] != 0xFF) throw _Malformed();
    // 채움 바이트(FF FF …)는 건너뛴다
    while (b[pos + 1] == 0xFF) {
      pos++;
      if (pos + 1 >= b.length) throw _Malformed();
    }
    final marker = b[pos + 1];
    if (marker == 0xD9) {
      // 사진 끝. 그 뒤에 붙은 보조 이미지·꼬리 데이터는 버린다.
      out.add(const [0xFF, 0xD9]);
      return out.takeBytes();
    }
    if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
      out.add([0xFF, marker]);
      pos += 2;
      continue;
    }
    if (pos + 3 >= b.length) throw _Malformed();
    final len = (b[pos + 2] << 8) | b[pos + 3];
    if (len < 2 || pos + 2 + len > b.length) throw _Malformed();
    final segEnd = pos + 2 + len;
    final data = Uint8List.sublistView(b, pos + 4, segEnd);

    var keep = true;
    if (marker == 0xE1) {
      keep = false; // EXIF·XMP(회전 값은 위에서 미리 읽었다)
    } else if (marker == 0xED || marker == 0xEC || marker == 0xFE) {
      keep = false; // IPTC·Photoshop, Ducky, 주석
    } else if (marker == 0xE2 && _startsWith(data, 'MPF\u0000')) {
      keep = false; // 다중 사진 정보(뒤의 보조 이미지를 버리므로 함께 버린다)
    }

    if (marker != 0xE0) writeOrientation();
    if (keep) out.add(Uint8List.sublistView(b, pos, segEnd));
    if (marker == 0xE0) writeOrientation();
    pos = segEnd;

    if (marker == 0xDA) {
      // 스캔 데이터: 다음 마커(FF 뒤에 00·RST가 아닌 값)까지 그대로 복사한다
      var p = pos;
      while (true) {
        if (p + 1 >= b.length) {
          // EOI 없이 끝난 파일: 남은 것을 그대로 둔다
          out.add(Uint8List.sublistView(b, pos));
          return out.takeBytes();
        }
        if (b[p] == 0xFF) {
          final n = b[p + 1];
          if (n != 0x00 && !(n >= 0xD0 && n <= 0xD7) && n != 0xFF) break;
        }
        p++;
      }
      out.add(Uint8List.sublistView(b, pos, p));
      pos = p;
    }
  }
}

bool _startsWith(Uint8List d, String s) {
  if (d.length < s.length) return false;
  for (var i = 0; i < s.length; i++) {
    if (d[i] != s.codeUnitAt(i)) return false;
  }
  return true;
}

/// APP1 데이터('Exif\0\0' + TIFF)에서 회전 값(태그 0x0112)을 읽는다. 없으면 null.
int? _exifOrientation(Uint8List d) {
  if (!_startsWith(d, 'Exif\u0000\u0000') || d.length < 14) return null;
  const t = 6; // TIFF 시작
  final little = d[t] == 0x49 && d[t + 1] == 0x49;
  final big = d[t] == 0x4D && d[t + 1] == 0x4D;
  if (!little && !big) return null;
  final bd = ByteData.sublistView(d, t);
  final endian = little ? Endian.little : Endian.big;
  if (bd.lengthInBytes < 8) return null;
  final ifd = bd.getUint32(4, endian);
  if (ifd + 2 > bd.lengthInBytes) return null;
  final count = bd.getUint16(ifd, endian);
  for (var i = 0; i < count; i++) {
    final e = ifd + 2 + i * 12;
    if (e + 12 > bd.lengthInBytes) return null;
    if (bd.getUint16(e, endian) == 0x0112) {
      final v = bd.getUint16(e + 8, endian);
      return v >= 1 && v <= 8 ? v : null;
    }
  }
  return null;
}

/// 회전 값 하나만 담은 APP1(EXIF) 조각
Uint8List _orientationApp1(int orientation) {
  final tiff = <int>[
    0x4D, 0x4D, 0x00, 0x2A, 0x00, 0x00, 0x00, 0x08, // big-endian, IFD0은 8에서
    0x00, 0x01, // 항목 1개
    0x01, 0x12, 0x00, 0x03, 0x00, 0x00, 0x00, 0x01, // Orientation, SHORT, 1개
    0x00, orientation, 0x00, 0x00, // 값
    0x00, 0x00, 0x00, 0x00, // 다음 IFD 없음
  ];
  final payload = [...'Exif'.codeUnits, 0, 0, ...tiff];
  final len = payload.length + 2;
  return Uint8List.fromList([0xFF, 0xE1, len >> 8, len & 0xFF, ...payload]);
}

/// JPEG 안의 회전 값(EXIF Orientation, 없으면 null)
int? jpegOrientation(Uint8List b) {
  if (!_isJpeg(b)) return null;
  var pos = 2;
  while (pos + 3 < b.length && b[pos] == 0xFF) {
    final marker = b[pos + 1];
    if (marker == 0xDA || marker == 0xD9) return null;
    if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
      pos += 2;
      continue;
    }
    final len = (b[pos + 2] << 8) | b[pos + 3];
    if (len < 2 || pos + 2 + len > b.length) return null;
    if (marker == 0xE1) {
      final o = _exifOrientation(Uint8List.sublistView(b, pos + 4, pos + 2 + len));
      if (o != null) return o;
    }
    pos += 2 + len;
  }
  return null;
}

// ── PNG ──────────────────────────────────────────────

const _pngDrop = {'eXIf', 'tEXt', 'zTXt', 'iTXt', 'tIME'};

Uint8List _stripPng(Uint8List b) {
  final out = BytesBuilder(copy: false)..add(Uint8List.sublistView(b, 0, 8));
  var pos = 8;
  while (pos < b.length) {
    if (pos + 12 > b.length) throw _Malformed();
    final len = ByteData.sublistView(b, pos, pos + 4).getUint32(0);
    final end = pos + 12 + len;
    if (end > b.length) throw _Malformed();
    final type = String.fromCharCodes(b.sublist(pos + 4, pos + 8));
    if (!_pngDrop.contains(type)) out.add(Uint8List.sublistView(b, pos, end));
    pos = end;
    if (type == 'IEND') break;
  }
  return out.takeBytes();
}

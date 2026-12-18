import 'dart:math' as math;
import 'dart:ui';

import '../../models/models.dart';

/// 콜라주 판의 폭(논리 픽셀). 화면 폭에 맞춰 줄여 보인다.
const boardWidth = 640.0;

enum CollageMode { collage, days, grid }

/// 판 위의 사진 한 장의 기본 자리(꾸미기로 옮기기 전)
class PhotoSlot {
  PhotoSlot({required this.item, required this.k, required this.rect, required this.rot, required this.z, required this.label});
  final TripItem item;
  final int k;
  final Rect rect;
  final double rot; // 도
  final int z;
  final String label;

  String get key => '${item.id}:$k';
  MediaItem get media => item.card!.media[k];
  bool get first => k == 0 && item.card!.media.length > 1;
}

class DayLabel {
  const DayLabel(this.day, this.index, this.pos);
  final String day;
  final int index;
  final Offset pos;
}

class CollageLayout {
  CollageLayout(this.slots, this.height, [this.labels = const []]);
  final List<PhotoSlot> slots;
  final double height;
  final List<DayLabel> labels;
}

/// 문자열 → 고정 난수 씨앗(FNV-1a)
int hashOf(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// 0~1 고정 난수열(mulberry32)
double Function() seededRandom(int seed) {
  var a = seed & 0xFFFFFFFF;
  return () {
    a = (a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = a;
    t = ((t ^ (t >> 15)) * (t | 1)) & 0xFFFFFFFF;
    t ^= (t + (((t ^ (t >> 7)) * (t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296;
  };
}

/// 콜라주 보기: 장소마다 한 묶음. 왼쪽·오른쪽 두 열로 촘촘히 쌓고, 다섯 번째마다 가운데에 걸쳐 살짝 겹친다.
/// 묶음 안의 두 번째 사진부터는 첫 사진 뒤로 조금씩 어긋나 쌓인다.
CollageLayout collageLayout(List<TripItem> cards) {
  final groups = <String, List<TripItem>>{};
  final labels = <String, String>{};
  for (final it in cards) {
    final k = it.place.isNotEmpty ? it.place : it.id;
    groups.putIfAbsent(k, () => []).add(it);
    labels.putIfAbsent(k, () => it.place.isNotEmpty ? it.place : it.text);
  }
  const cx0 = boardWidth / 2, gap = 96.0, pat = ['L', 'R', 'C', 'L', 'R'];
  var yL = 48.0, yR = 78.0, height = 420.0;
  final slots = <PhotoSlot>[];
  var gi = 0;
  for (final e in groups.entries) {
    final label = labels[e.key]!;
    final r = seededRandom(hashOf(label));
    final photos = [for (final it in e.value) for (var k = 0; k < it.card!.media.length; k++) (it, k)];
    if (photos.isEmpty) continue;
    final typ = pat[gi % 5];
    final a0 = photos.first.$1.card!.media[photos.first.$2].aspect;
    var cw = 148 + (r() - .5) * 16, chh = cw / a0;
    if (chh > 196) {
      cw = cw * 196 / chh;
      chh = 196;
    }
    if (cw > 176) {
      cw = 176;
      chh = cw / a0;
    }
    if (typ == 'C') {
      cw *= .86;
      chh *= .86;
    }
    final xtra = math.min(photos.length - 1, 3) * 9.0;
    double cx, ctop;
    if (typ == 'L') {
      cx = cx0 - gap + (r() - .5) * 10;
      ctop = yL;
      yL = ctop + chh + xtra - 18;
    } else if (typ == 'R') {
      cx = cx0 + gap + (r() - .5) * 10;
      ctop = yR;
      yR = ctop + chh + xtra - 18;
    } else {
      cx = cx0 + (r() - .5) * 16;
      ctop = math.max(yL, yR) - chh * .5;
      yL = ctop + chh + xtra - 30;
      yR = yL + 28;
    }
    var maxB = 0.0;
    for (var n = 0; n < photos.length; n++) {
      final (it, k) = photos[n];
      final ar = it.card!.media[k].aspect;
      final w = n > 0 ? cw * (1 - math.min(n, 3) * .04) : cw;
      final h = n > 0 ? math.min(w / ar, 200.0) : chh;
      final odx = n > 0 ? (n.isOdd ? 1 : -1) * (10 + n * 5.0) : 0.0, ody = n > 0 ? n * 9 + 3.0 : 0.0;
      final left = cx + odx - w / 2, top = ctop + ody + (n > 0 ? (chh - h) / 2 : 0);
      final rot = (r() - .5) * (n > 0 ? 16 : 9);
      slots.add(PhotoSlot(
        item: it,
        k: k,
        rect: Rect.fromLTWH(left, top, w, h),
        rot: rot,
        z: 10 + gi * 6 + (photos.length - n) + (typ == 'C' ? 40 : 0),
        label: label,
      ));
      maxB = math.max(maxB, top + h);
    }
    height = math.max(height, maxB + 90);
    gi++;
  }
  return CollageLayout(slots, height);
}

/// 날짜별 묶음(두 열, 날마다 사진이 부채꼴로 겹침) 또는 격자(3열 정사각형)
CollageLayout flatLayout(List<PhotoSlot> base, CollageMode mode) {
  final byDay = <String, List<PhotoSlot>>{};
  for (final s in base) {
    byDay.putIfAbsent(s.item.day, () => []).add(s);
  }
  final days = byDay.keys.toList()..sort();
  int byTime(PhotoSlot a, PhotoSlot b) {
    final c = a.item.time.compareTo(b.item.time);
    return c != 0 ? c : a.k.compareTo(b.k);
  }

  final out = <PhotoSlot>[];
  final labels = <DayLabel>[];
  if (mode == CollageMode.grid) {
    const cols = 3, pad = 24.0, gap = 8.0;
    const w = (boardWidth - pad * 2 - gap * (cols - 1)) / cols;
    var y = 56.0;
    for (var di = 0; di < days.length; di++) {
      labels.add(DayLabel(days[di], di, Offset(pad, y)));
      y += 58;
      final arr = byDay[days[di]]!..sort(byTime);
      for (var i = 0; i < arr.length; i++) {
        out.add(PhotoSlot(item: arr[i].item, k: arr[i].k, rect: Rect.fromLTWH(pad + (i % cols) * (w + gap), y + (i ~/ cols) * (w + gap), w, w), rot: 0, z: 10 + out.length, label: arr[i].label));
      }
      y += (arr.length / cols).ceil() * (w + gap) + 26;
    }
    return CollageLayout(out, y + 30, labels);
  }
  const w = 178.0;
  var y0 = 60.0, rowH = 0.0;
  for (var di = 0; di < days.length; di++) {
    final col = di % 2;
    if (col == 0 && di > 0) {
      y0 += rowH + 36;
      rowH = 0;
    }
    final arr = byDay[days[di]]!..sort(byTime);
    final n = arr.length;
    final cx = boardWidth / 4 * (1 + 2 * col);
    final st = math.min(11.0, 52 / math.max(1, n - 1));
    labels.add(DayLabel(days[di], di, Offset(cx - w / 2, y0)));
    for (var i = 0; i < n; i++) {
      final s = arr[i];
      final h = math.min(w / s.media.aspect, w * 1.35);
      final k = i - (n - 1) / 2;
      out.add(PhotoSlot(item: s.item, k: s.k, rect: Rect.fromLTWH(cx - w / 2 + k * st, y0 + 66 + i * 5 - (n > 1 ? 10 : 0), w, h), rot: k * 3.6, z: 20 + i, label: s.label));
      rowH = math.max(rowH, 66 + i * 5 + h);
    }
  }
  return CollageLayout(out, y0 + rowH + 70, labels);
}

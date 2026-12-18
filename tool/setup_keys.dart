// 새 작업 폴더(클론·worktree)에 키 파일을 채워 넣는다. 저장소에는 키를 넣지 않으므로
// 컴퓨터마다 한 곳(~/.stamply/keys.json)에 원본을 두고, 폴더마다 이 스크립트로 옮긴다.
//
//   dart run tool/setup_keys.dart
//
// - config/keys.json의 빈 칸을 원본에서 채운다(없으면 만든다).
// - 원본에 없던 값이 이 폴더에 있으면 원본에도 저장한다. 그래서 키가 있는 폴더에서 한 번 돌리면 원본이 생긴다.
// - iOS용 ios/Flutter/Secrets.xcconfig(MAPS_API_KEY)도 같이 맞춘다.
// - 키 값은 화면에 찍지 않고, 어떤 키가 있고 없는지만 알려 준다.
// 원본 위치는 STAMPLY_KEYS 환경 변수로 바꿀 수 있다.
import 'dart:convert';
import 'dart:io';

/// 앱이 읽는 키와 비었을 때 생기는 일
const keyInfo = {
  'MAPBOX_ACCESS_TOKEN': '여정 지도가 "지도를 불러올 수 없어요"로 보여요',
  'SUPABASE_URL': '로그인·동기화가 꺼지고 기기 안에서만 동작해요',
  'SUPABASE_PUBLISHABLE_KEY': '로그인·동기화가 꺼지고 기기 안에서만 동작해요',
  'PLACES_API_KEY': '장소 자동완성이 꺼져요(MAPS_API_KEY가 있으면 그걸 써요)',
  'MAPS_API_KEY': '앱 안 구글 지도 대신 구글 지도 앱을 열어요',
};

/// 쓸 수 있는 값인지. 비었거나 예시 파일의 안내 문구 그대로면 없는 것으로 본다.
bool usable(Object? v, [Map<String, dynamic> example = const {}, String? key]) {
  if (v is! String || v.trim().isEmpty) return false;
  if (key != null && example[key] == v) return false;
  if (key == 'MAPBOX_ACCESS_TOKEN' && !v.startsWith('pk.')) return false;
  return true;
}

class KeysMerge {
  KeysMerge(this.local, this.central, this.filledLocal, this.savedCentral, this.conflicts);

  /// 이 폴더의 config/keys.json, 컴퓨터 원본에 쓸 내용
  final Map<String, dynamic> local, central;

  /// 원본에서 이 폴더로 채운 키, 이 폴더에서 원본으로 올린 키, 양쪽 값이 다른 키(이 폴더 값을 그대로 둔다)
  final List<String> filledLocal, savedCentral, conflicts;
}

/// 빈 칸만 서로 채운다. 양쪽에 다른 값이 있으면 건드리지 않고 알려 준다.
KeysMerge mergeKeys(Map<String, dynamic> local, Map<String, dynamic> central, {Map<String, dynamic> example = const {}}) {
  final l = Map<String, dynamic>.of(local), c = Map<String, dynamic>.of(central);
  final filled = <String>[], saved = <String>[], conflicts = <String>[];
  final keys = {...keyInfo.keys, ...l.keys, ...c.keys};
  for (final k in keys) {
    final lv = l[k], cv = c[k];
    final lok = usable(lv, example, k), cok = usable(cv, example, k);
    if (!lok && cok) {
      l[k] = cv;
      filled.add(k);
    } else if (lok && !cok) {
      c[k] = lv;
      saved.add(k);
    } else if (lok && cok && lv != cv) {
      conflicts.add(k);
    }
  }
  return KeysMerge(l, c, filled, saved, conflicts);
}

Map<String, dynamic> _read(File f) {
  if (!f.existsSync()) return {};
  try {
    final v = jsonDecode(f.readAsStringSync());
    return v is Map<String, dynamic> ? v : {};
  } on FormatException {
    stderr.writeln('${f.path}이(가) JSON 형식이 아니라서 건너뛰어요.');
    return {};
  }
}

void _write(File f, Map<String, dynamic> m) {
  f.parent.createSync(recursive: true);
  f.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(m)}\n');
}

File centralFile() {
  final env = Platform.environment;
  final custom = env['STAMPLY_KEYS'];
  if (custom != null && custom.isNotEmpty) return File(custom);
  final home = env['USERPROFILE'] ?? env['HOME'] ?? '.';
  return File('$home${Platform.pathSeparator}.stamply${Platform.pathSeparator}keys.json');
}

void main(List<String> args) {
  final root = Directory.current;
  if (!File('${root.path}/pubspec.yaml').existsSync()) {
    stderr.writeln('Stamply 폴더(pubspec.yaml이 있는 곳)에서 실행해 주세요.');
    exitCode = 2;
    return;
  }
  final localFile = File('${root.path}/config/keys.json');
  final central = centralFile();
  final example = _read(File('${root.path}/config/keys.example.json'));
  final m = mergeKeys(_read(localFile), _read(central), example: example);

  if (m.filledLocal.isNotEmpty || !localFile.existsSync()) _write(localFile, m.local);
  if (m.savedCentral.isNotEmpty) _write(central, m.central);

  // iOS 네이티브 빌드는 dart-define을 못 읽어서 구글 지도 키를 따로 둔다
  final maps = m.local['MAPS_API_KEY'];
  final xc = File('${root.path}/ios/Flutter/Secrets.xcconfig');
  if (usable(maps, example, 'MAPS_API_KEY')) {
    final want = 'MAPS_API_KEY = $maps\n';
    if (!xc.existsSync() || xc.readAsStringSync() != want) xc.writeAsStringSync(want);
  }

  stdout.writeln('키 원본: ${central.path}');
  if (m.filledLocal.isNotEmpty) stdout.writeln('원본에서 채움: ${m.filledLocal.join(', ')}');
  if (m.savedCentral.isNotEmpty) stdout.writeln('원본에 저장함: ${m.savedCentral.join(', ')}');
  for (final k in m.conflicts) {
    stdout.writeln('주의: $k 값이 원본과 달라요. 이 폴더 값을 그대로 둬요.');
  }
  var missing = 0;
  for (final e in keyInfo.entries) {
    final ok = usable(m.local[e.key], example, e.key);
    if (!ok) missing++;
    stdout.writeln('${ok ? '  ✓' : '  ✗'} ${e.key}${ok ? '' : ' — 없으면 ${e.value}'}');
  }
  if (missing > 0) {
    stdout.writeln('\n빠진 키는 config/keys.json에 넣고 이 스크립트를 한 번 더 돌리면 원본에도 저장돼요.');
  }
  stdout.writeln('\n실행: flutter run --dart-define-from-file=config/keys.json');
}

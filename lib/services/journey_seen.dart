import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 여행 마치기 시네마틱을 한 번 본 여행들. 본 뒤에는 스케줄 탭의 "여행 마치기"가 사라지고
/// 콜라주 지도의 "여정 다시 보기"로만 볼 수 있다. 기기 설정이라 동기화하지 않는다.
class JourneySeen extends ChangeNotifier {
  JourneySeen._();
  static final instance = JourneySeen._();
  static const _key = 'stamply.journey.seen.v1';

  SharedPreferences? _prefs;
  final _ids = <String>{};

  void init(SharedPreferences prefs) {
    _prefs = prefs;
    _ids
      ..clear()
      ..addAll(prefs.getStringList(_key) ?? const []);
  }

  bool has(String tripId) => _ids.contains(tripId);

  void mark(String tripId) {
    if (!_ids.add(tripId)) return;
    _prefs?.setStringList(_key, _ids.toList());
    notifyListeners();
  }
}

import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

/// Mapbox 공개 토큰(pk.). 코드에 넣지 않고 `--dart-define=MAPBOX_ACCESS_TOKEN=...`으로 넣는다.
const mapboxToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');

/// 토큰이 있을 때만 앱 안 지도를 쓴다. 없으면 여정 목록만 보인다.
const mapboxEnabled = mapboxToken != '';

void initMapbox() {
  if (mapboxEnabled) MapboxOptions.setAccessToken(mapboxToken);
}

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/lang.dart';
import '../models/models.dart';
import 'glass.dart';
import 'look.dart';

/// Google 지도 SDK 키가 들어 있는지. 없으면 앱 안 지도 대신 구글 지도 앱을 연다.
/// (Android는 같은 dart-define을 Gradle이 매니페스트에 넣고, iOS는 Secrets.xcconfig에 같은 키를 둔다)
const mapsSdkEnabled = String.fromEnvironment('MAPS_API_KEY') != '';

/// 구글 지도 앱(없으면 웹)에서 장소를 연다. 고른 장소면 placeId로 정확히 찾는다.
Uri googleMapsUrl({required String name, Place? place}) => Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': place == null ? name : '${place.lat},${place.lng}',
      if (place != null && place.placeId.isNotEmpty && !place.placeId.startsWith('mapbox:')) 'query_place_id': place.placeId,
    });

Future<void> openInGoogleMaps({required String name, Place? place}) =>
    launchUrl(googleMapsUrl(name: name, place: place), mode: LaunchMode.externalApplication);

/// 지도 버튼: 검색해서 고른 장소면 유리 시트에 지도를 보여주고, 아니면 바로 구글 지도 앱으로 연다.
Future<void> showPlace(BuildContext context, {required String name, Place? place}) async {
  if (name.trim().isEmpty && place == null) return;
  if (place == null || !mapsSdkEnabled) return openInGoogleMaps(name: name, place: place);
  final look = TripLook.of(context);
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .12),
    builder: (ctx) => TripLook(
      theme: look.theme,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Glass(radius: 28, opacity: .86, padding: const EdgeInsets.all(14), child: _PlaceMapBody(place: place)),
        ),
      ),
    ),
  );
}

class _PlaceMapBody extends StatelessWidget {
  const _PlaceMapBody({required this.place});
  final Place place;

  @override
  Widget build(BuildContext context) {
    final pos = LatLng(place.lat, place.lng);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 240,
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: pos, zoom: 15),
            markers: {Marker(markerId: MarkerId(place.placeId), position: pos, infoWindow: InfoWindow(title: place.name))},
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(place.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: TripLook.ink)),
          if (place.address.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(place.address, style: const TextStyle(fontSize: 13, color: TripLook.ink2)),
          ],
        ]),
      ),
      const SizedBox(height: 14),
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: TripLook.ink, minimumSize: const Size.fromHeight(46), shape: const StadiumBorder()),
        onPressed: () => openInGoogleMaps(name: place.name, place: place),
        icon: const Icon(Icons.map_outlined, size: 18),
        label: Text(tr('구글 지도에서 열기', 'Open in Google Maps')),
      ),
    ]);
  }
}

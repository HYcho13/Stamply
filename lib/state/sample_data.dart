import '../models/models.dart';

MediaItem _p(String name, double aspect) => MediaItem(path: 'assets/sample/$name.jpg', kind: MediaKind.image, aspect: aspect, isAsset: true);
MediaItem _v(String name, double aspect) => MediaItem(path: 'assets/sample/$name.mp4', kind: MediaKind.video, aspect: aspect, isAsset: true);

/// 예시 여행의 장소 좌표(여정 지도에 쓴다). placeId가 비어 있으면 지도 앱은 이름으로 찾는다.
const _coords = <String, (double, double, String)>{
  '신치토세 공항': (42.7752, 141.6923, 'JP'),
  '신치토세 공항 포켓몬 스토어': (42.7757, 141.6926, 'JP'),
  '삿포로 TV타워': (43.0611, 141.3564, 'JP'),
  '스스키노': (43.0553, 141.3534, 'JP'),
  '홋카이도 신궁': (43.0545, 141.3075, 'JP'),
  '오도리 공원': (43.0597, 141.3487, 'JP'),
  '오타루역': (43.1979, 140.9937, 'JP'),
  '오타루 오르골당': (43.1906, 141.005, 'JP'),
  '사카이마치 거리': (43.1925, 141.0035, 'JP'),
  '오타루 운하': (43.199, 141.0014, 'JP'),
  '제주국제공항': (33.5104, 126.4914, 'KR'),
  '애월': (33.463, 126.311, 'KR'),
  '성산일출봉': (33.4581, 126.9425, 'KR'),
  '동문재래시장': (33.5116, 126.5262, 'KR'),
};

Place? _place(String name) {
  final c = _coords[name];
  return c == null ? null : Place(name: name, placeId: '', lat: c.$1, lng: c.$2, countryCode: c.$3);
}

const sampleTripId = 'sample-sapporo';

/// 처음 설치했을 때 보여줄 예시 여행
Trip sampleTripInfo() => Trip(id: sampleTripId, title: 'Sapporo', startDay: '2026-11-03', endDay: '2026-11-06', country: 'JP');

const sampleJejuId = 'sample-jeju';

/// 계획만 있는 두 번째 예시 여행(엽서 없음 → 빈 폴더)
Trip sampleJejuInfo() => Trip(id: sampleJejuId, title: 'Jeju', startDay: '2026-12-19', endDay: '2026-12-21', country: 'KR', sortOrder: 1);

List<TripItem> sampleJeju() {
  var n = 0;
  TripItem it(String day, String time, String text, [String place = '']) =>
      TripItem(id: 'j${n++}', tripId: sampleJejuId, day: day, time: time, text: text, place: place, placeInfo: _place(place), order: n);
  return [
    it('2026-12-19', '10:30', '김포에서 제주로', '제주국제공항'),
    it('2026-12-19', '14:00', '애월 해안도로 드라이브', '애월'),
    it('2026-12-20', '07:00', '성산일출봉에서 일출 보기', '성산일출봉'),
    it('2026-12-20', '12:00', '고기국수로 점심'),
    it('2026-12-21', '15:00', '공항 가기 전 동문시장', '동문재래시장'),
  ];
}

/// 시안과 같은 삿포로·오타루 여행 예시.
List<TripItem> sampleTrip() {
  var n = 0;
  TripItem it(String day, String time, String text, {String place = '', bool done = false, List<MediaItem>? media, String cardMemo = ''}) =>
      TripItem(
        id: 's${n++}', tripId: sampleTripId, day: day, time: time, text: text, place: place, placeInfo: _place(place), done: done, order: n,
        card: media == null ? null : Postcard(media: media, memo: cardMemo),
      );
  return [
    it('2026-11-03', '09:40', '인천에서 신치토세로. 창가 자리', place: '신치토세 공항', done: true,
        media: [_p('window', .75), _p('meal', .75)], cardMemo: '설산이 끝도 없이 이어졌다. 기내식은 생각보다 맛있었다'),
    it('2026-11-03', '13:30', '공항 포켓몬 스토어 들르기', place: '신치토세 공항 포켓몬 스토어', done: true,
        media: [_p('pikachu', .75)], cardMemo: '기장 피카츄가 마중 나와 있었다'),
    it('2026-11-03', '18:30', '삿포로 TV타워 야경', place: '삿포로 TV타워', done: true, media: [_p('tower', .75)], cardMemo: '눈 내리는 6시 42분'),
    it('2026-11-03', '20:30', '스스키노 밤 산책', place: '스스키노', done: true, media: [_p('nikka', .75)], cardMemo: '니카 아저씨 간판을 실물로 봤다'),
    it('2026-11-04', '09:30', '홋카이도 신궁까지 눈길 걷기', place: '홋카이도 신궁', done: true, media: [_p('path', .5625)], cardMemo: '발목까지 쌓인 눈길'),
    it('2026-11-04', '12:30', '수프카레로 점심', done: true, media: [_p('curry', 1.3326)], cardMemo: '치즈 그라탕까지 시켜버렸다'),
    it('2026-11-04', '16:00', '오도리 공원 눈축제 구경', place: '오도리 공원', done: true,
        media: [_p('yubaba', .6133), _p('snowball', .75)], cardMemo: '유바바랑 동글동글한 눈사람'),
    it('2026-11-04', '19:00', '료칸에서 가이세키 저녁', done: true, media: [_p('kaiseki', 1.3326)], cardMemo: '작은 화로마다 불이 하나씩 켜졌다'),
    it('2026-11-04', '22:00', '편의점 털기, 푸딩 전부 사기', done: true,
        media: [_p('basket', 1.7778), _p('self', 1.5006), _p('pudding', .7683)], cardMemo: '푸딩만 다섯 개. 데우는 건 셀프'),
    it('2026-11-05', '09:20', 'JR 타고 오타루, 바다 쪽 창가', place: '오타루역', done: true, media: [_v('train', 16 / 9)], cardMemo: '창밖으로 바로 바다가 지나갔다'),
    it('2026-11-05', '11:00', '오르골당 앞 거리 구경', place: '오타루 오르골당', done: true,
        media: [_p('selfie', 1.3333), _p('sign', .75)], cardMemo: '눈사람이랑 셀카'),
    it('2026-11-05', '12:30', '회전초밥으로 점심', done: true, media: [_v('sushi', 4 / 3), _p('fabric', 1.6667)], cardMemo: '접시가 계속 지나가서 멈출 수가 없었다'),
    it('2026-11-05', '14:30', '사카이마치 거리에서 소프트아이스크림', place: '사카이마치 거리', done: true,
        media: [_p('icecream', .75)], cardMemo: '추워도 아이스크림은 먹어야 한다'),
    it('2026-11-05', '16:00', '오타루 운하 해질녘 산책', place: '오타루 운하'),
    it('2026-11-05', '19:30', '삿포로로 돌아와 징기스칸 저녁'),
    it('2026-11-06', '10:00', '체크아웃'),
    it('2026-11-06', '13:00', '공항에서 로이스 초콜릿 사기', place: '신치토세 공항'),
    it('2026-11-06', '16:20', '신치토세에서 인천으로', place: '신치토세 공항'),
  ];
}

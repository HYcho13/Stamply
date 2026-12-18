import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/cities.dart';
import 'package:stamply/services/marks.dart';
import 'package:stamply/state/home_store.dart';

import 'helpers.dart';

MarkCatalog catalog() => MarkCatalog.fromJson({
      'countries': {
        'JP': {
          'name': {'en': 'Japan'},
          'seal': {'file': 'JP.png', 'date': [0.3, 0.7, 0.4, 0.05]},
        },
        'IE': {'name': {'en': 'Ireland'}, 'postage': 'IE.webp'},
      },
      'cities': {
        'JP-tokyo': {
          'country': 'JP',
          'name': {'en': 'Tokyo', 'ko': '도쿄'},
          'aliases': ['Tokyo', '東京都'],
          'seal': {'file': 'JP-tokyo.png', 'date': [0.3, 0.7, 0.4, 0.05], 'name': {'box': [0.3, 0.2, 0.4, 0.05]}},
        },
        'JP-kyoto': {
          'country': 'JP',
          'name': {'en': 'Kyoto'},
          'aliases': ['Kyoto'],
        },
        'IE-cork': {
          'country': 'IE',
          'name': {'en': 'Cork'},
          'aliases': ['Cork'],
          'seal': {'file': 'IE-cork.png', 'date': [0.3, 0.7, 0.4, 0.05]},
          'postage': 'IE-cork.webp',
        },
        'US-new-york': {
          'country': 'US',
          'name': {'en': 'New York'},
          'aliases': ['New York', '뉴욕'],
        },
      },
    });

void main() {
  group('도시 찾기', () {
    final c = catalog();
    test('주소의 별칭으로 찾고, 대소문자는 무시', () {
      expect(c.cityFor('jp', ['3 Chome Shibakoen, Minato City, TOKYO 105-0011, Japan']), 'JP-tokyo');
      expect(c.cityFor('JP', ['일본 도쿄도 미나토구']), 'JP-tokyo');
      expect(c.cityFor('JP', ['日本、〒105-0011 東京都港区']), 'JP-tokyo');
    });

    test('나라가 다르면 맞추지 않는다', () {
      expect(c.cityFor('US', ['Tokyo Ramen, 5th Ave']), isNull);
      expect(c.cityFor(null, ['Tokyo']), isNull);
    });

    test('라틴 문자 별칭은 단어 단위', () {
      expect(c.cityFor('IE', ['Corkscrew Hill']), isNull);
      expect(c.cityFor('IE', ['Cork City Gaol, Cork']), 'IE-cork');
      expect(c.cityFor('US', ['Central Park, New York, NY']), 'US-new-york');
      expect(c.cityFor('US', ['뉴욕주 뉴욕']), 'US-new-york');
    });

    test('못 찾으면 null', () => expect(c.cityFor('JP', ['Sapporo', '']), isNull));
  });

  group('도장 그림 고르기', () {
    final c = catalog();
    test('도시 그림 → 나라 그림 → 없음', () {
      expect(c.seal('JP-tokyo')!.seal!.asset, 'assets/marks/seal/JP-tokyo.png');
      expect(c.seal('JP-kyoto')!.key, 'JP');
      expect(c.seal('JP')!.key, 'JP');
      expect(c.seal('IE'), isNull);
      expect(c.seal('FR'), isNull);
    });

    test('글자 칸은 0~1 비율', () {
      final s = c.seal('JP-tokyo')!.seal!;
      expect([s.date.left, s.date.top, s.date.width, s.date.height], [closeTo(0.3, 1e-9), closeTo(0.7, 1e-9), closeTo(0.4, 1e-9), closeTo(0.05, 1e-9)]);
      expect(s.nameBox, isNotNull);
      expect(c.seal('JP')!.seal!.nameBox, isNull);
    });

    test('도장 키의 나라', () {
      expect(MarkCatalog.countryOf('VN-ho-chi-minh-city'), 'VN');
      expect(MarkCatalog.countryOf('JP'), 'JP');
    });
  });

  test('우표: 도시 그림 → 나라 그림 → 없음', () {
    final c = catalog();
    expect(c.postage('IE-cork'), 'assets/marks/postage/IE-cork.webp');
    expect(c.postage('IE-galway'), 'assets/marks/postage/IE.webp');
    expect(c.postage('IE'), 'assets/marks/postage/IE.webp');
    expect(c.postage('JP-tokyo'), isNull);
    expect(c.postage(null), isNull);
  });

  group('여권 도장 모으기', () {
    final c = catalog();
    test('끝낸 일정만, 도시를 찾으면 도시 도장, 날짜는 처음 끝낸 날', () {
      final trip = Trip(id: 't', title: 'Japan', country: 'JP');
      final tower = item('a', '2026-04-03', '10:00')
        ..done = true
        ..placeInfo = const Place(name: 'Tokyo Tower', placeId: 'p1', lat: 35.65, lng: 139.74, countryCode: 'JP', address: 'Minato City, Tokyo, Japan');
      final shrine = item('b', '2026-04-02', '10:00')
        ..done = true
        ..place = '東京都 明治神宮';
      final kyoto = item('c', '2026-04-05', '10:00')
        ..done = true
        ..place = 'Kyoto Station';
      final planned = item('d', '2026-04-06', '10:00')..place = 'Tokyo';
      expect(visitedSeals(trip, [tower, shrine, kyoto, planned], c), {'JP-tokyo': '2026-04-02', 'JP-kyoto': '2026-04-05'});
    });

    test('장소에서 못 찾으면 여행에 고른 도시', () {
      final it = item('a', '2026-04-03', '10:00')..done = true;
      expect(visitedSeals(Trip(id: 't', title: '봄 여행', country: 'JP', city: 'JP-tokyo'), [it], c), {'JP-tokyo': '2026-04-03'});
      expect(visitedSeals(Trip(id: 't', title: '봄 여행', country: 'JP', city: 'JP-okinawa'), [it], c), {'JP': '2026-04-03'});
    });

    test('도시를 못 찾으면 여행 이름, 그래도 없으면 나라', () {
      final it = item('a', '2026-04-03', '10:00')..done = true;
      expect(visitedSeals(Trip(id: 't', title: 'Tokyo 3박', country: 'JP'), [it], c), {'JP-tokyo': '2026-04-03'});
      expect(visitedSeals(Trip(id: 't', title: '봄 여행', country: 'JP'), [it], c), {'JP': '2026-04-03'});
    });

    test('다녀온 나라는 모두 도장으로 남는다', () {
      final trip = Trip(id: 't', title: 'Trip', country: 'JP');
      final ny = item('a', '2026-04-03', '10:00')
        ..done = true
        ..placeInfo = const Place(name: 'MoMA', placeId: 'p', lat: 40.7, lng: -74, countryCode: 'us', address: 'New York, NY, USA');
      expect(visitedSeals(trip, [ny], c), {'US-new-york': '2026-04-03', 'JP': '2026-04-03'});
    });

    test('여러 나라 여행: 장소 글자로 목적지 나라를 찾고, 마친 여행의 나라는 고른 도시 도장', () {
      final trip = Trip(id: 't', title: 'Trip', destinations: const [Destination('IE'), Destination('JP', 'JP-tokyo')]);
      final kyoto = item('a', '2026-04-03', '10:00')
        ..done = true
        ..place = 'Kyoto Station';
      final pub = item('b', '2026-04-05', '10:00')..done = true;
      expect(visitedSeals(trip, [kyoto, pub], c), {'JP-kyoto': '2026-04-03', 'IE': '2026-04-05'});
      final only = item('c', '2026-04-01', '10:00')..done = true;
      expect(visitedSeals(Trip(id: 't', title: 'Trip', destinations: const [Destination('IE'), Destination('JP', 'JP-tokyo')]), [only], c),
          {'IE': '2026-04-01', 'JP-tokyo': '2026-04-01'});
    });

    test('목록이 없으면 나라 도장만', () {
      final it = item('a', '2026-04-03', '10:00')
        ..done = true
        ..place = 'Tokyo';
      expect(visitedSeals(Trip(id: 't', title: 'Tokyo', country: 'JP'), [it]), {'JP': '2026-04-03'});
    });
  });

  test('들어 있는 매니페스트: 파일이 모두 있고 칸이 캔버스 안', () {
    final j = jsonDecode(File('assets/marks/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final c = MarkCatalog.fromJson(j);
    for (final e in [...c.countries.values, ...c.cities.values]) {
      final s = e.seal;
      if (e.postage != null) expect(File('assets/marks/postage/${e.postage}').existsSync(), isTrue, reason: e.postage);
      if (s == null) continue;
      expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
      expect(s.bbox.width < 1 && s.bbox.height < 1, isTrue, reason: '${e.key} bbox');
      for (final r in [s.date, s.bbox, if (s.nameBox != null) s.nameBox!]) {
        expect(r.left >= 0 && r.top >= 0 && r.right <= 1 && r.bottom <= 1, isTrue, reason: e.key);
      }
      if (e.key.contains('-')) expect(c.countries.containsKey(e.country), isTrue, reason: '${e.key}의 나라');
    }
  });

  test('새 우표 도시(멜버른·교토·제주)는 매니페스트에 있고 도시 선택에도 나온다', () {
    final j = jsonDecode(File('assets/marks/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final c = MarkCatalog.fromJson(j);
    for (final k in ['AU-melbourne', 'JP-kyoto', 'KR-jeju']) {
      expect(c.postage(k), 'assets/marks/postage/$k.webp');
      expect(Cities.of(MarkCatalog.countryOf(k)).map((e) => e.$1), contains(k));
    }
    expect(c.cityFor('KR', ['제주특별자치도 서귀포시']), 'KR-jeju');
    expect(c.cityFor('JP', ['Kyoto, Japan']), 'JP-kyoto');
    expect(c.cityFor('AU', ['Melbourne VIC 3000']), 'AU-melbourne');
  });
  test('v7 우표: 새 나라·도시가 매니페스트에 있고 도시 선택과 주소 찾기에 나온다', () {
    final j = jsonDecode(File('assets/marks/manifest.json').readAsStringSync()) as Map<String, dynamic>;
    final c = MarkCatalog.fromJson(j);
    for (final k in ['AO', 'CL', 'EG', 'GA', 'KP', 'MV', 'NP', 'PE', 'PY', 'SK', 'SM', 'TC', 'TZ', 'UG', 'VA']) {
      expect(c.postage(k), 'assets/marks/postage/$k.webp', reason: k);
    }
    for (final k in ['CA-banff', 'EE-tallinn', 'FR-villandry', 'IN-agra', 'IT-pisa', 'JP-aizuwakamatsu', 'KR-gyeongju', 'LV-riga', 'PT-sintra', 'US-honolulu', 'US-las-vegas', 'US-miami', 'US-texas']) {
      expect(c.postage(k), 'assets/marks/postage/$k.webp', reason: k);
      expect(Cities.of(MarkCatalog.countryOf(k)).map((e) => e.$1), contains(k), reason: k);
    }
    expect(c.cityFor('KR', ['경상북도 경주시 첨성로']), 'KR-gyeongju');
    expect(c.cityFor('JP', ['福島県会津若松市']), 'JP-aizuwakamatsu');
    expect(c.cityFor('US', ['Las Vegas, NV']), 'US-las-vegas');
    expect(c.cityFor('IN', ['Taj Mahal, Agra']), 'IN-agra');
  });

  group('재방문 우표', () {
    final c = MarkCatalog.fromJson({
      'countries': {
        'KR': {'postage': 'KR.webp'},
        'JP': {'postage': 'JP.webp'},
      },
      'cities': {
        'KR-seoul': {'country': 'KR', 'postage': 'KR-seoul.webp'},
        'KR-daegu': {'country': 'KR'},
      },
    }, variants: {
      'variants': {
        'KR': [
          {'postage': 'KR@2.webp'},
          {'postage': 'KR@3.webp'},
        ],
        'KR-seoul': [
          {'postage': 'KR-seoul@2.webp'},
        ],
        'RU': [
          {'seal': {'file': 'RU@2.png'}},
        ],
      },
    });

    test('두 번째 방문부터 다른 그림, 다 쓰면 처음부터', () {
      expect(c.postage('KR'), 'assets/marks/postage/KR.webp');
      expect(c.postage('KR', visit: 1), 'assets/marks/postage/KR@2.webp');
      expect(c.postage('KR', visit: 2), 'assets/marks/postage/KR@3.webp');
      expect(c.postage('KR', visit: 3), 'assets/marks/postage/KR.webp');
      expect(c.postage('KR-seoul', visit: 1), 'assets/marks/postage/KR-seoul@2.webp');
      expect(c.postage('JP', visit: 1), 'assets/marks/postage/JP.webp');
      // 도시 그림이 없으면 나라 우표의 차례를 따른다
      expect(c.postage('KR-daegu', visit: 1), 'assets/marks/postage/KR@2.webp');
      expect(c.postageKey('KR-daegu'), 'KR');
      expect(c.postageVariants.containsKey('RU'), isFalse);
    });

    test('같은 우표의 곳을 날짜순으로 센다', () {
      TripSummary s(String id, String? country, {String? city, String? start, int order = 0}) => TripSummary(
            trip: Trip(id: id, title: id, country: country, city: city, startDay: start, sortOrder: order),
            postcardCount: 0,
            covers: const [],
            itemCount: 0,
            firstDay: start,
          );
      final v = stampVisits([
        s('later', 'KR', start: '2026-05-01', order: 0),
        s('first', 'KR', start: '2025-01-01', order: 1),
        s('daegu', 'KR', city: 'KR-daegu', start: '2025-06-01', order: 2),
        s('seoul', 'KR', city: 'KR-seoul', start: '2026-01-01', order: 3),
        s('plan', 'KR', order: 4),
        s('jp', 'JP', start: '2026-02-01', order: 5),
        s('none', null, order: 6),
      ], c);
      expect(v, {'first': 0, 'daegu': 1, 'seoul': 0, 'later': 2, 'plan': 3, 'jp': 0});
    });

    test('들어 있는 variants.json의 우표 파일이 모두 있다', () {
      final j = jsonDecode(File('assets/marks/manifest.json').readAsStringSync()) as Map<String, dynamic>;
      final v = jsonDecode(File('assets/marks/variants.json').readAsStringSync()) as Map<String, dynamic>;
      final cat = MarkCatalog.fromJson(j, variants: v);
      expect(cat.postageVariants.keys, containsAll(['JP', 'JP-tokyo', 'KR', 'KR-seoul', 'PH', 'FR', 'FR-paris', 'US', 'US-new-york', 'KR-gyeongju']));
      expect(cat.postageVariants['JP'], ['JP@2.webp', 'JP@3.webp', 'JP@4.webp', 'JP@5.webp']);
      cat.postageVariants.forEach((k, files) {
        expect(cat.postageKey(k), k);
        for (final f in files) {
          expect(File('assets/marks/postage/$f').existsSync(), isTrue, reason: f);
        }
      });
      expect(cat.postage('JP-tokyo', visit: 1), 'assets/marks/postage/JP-tokyo@2.webp');
      expect(cat.postage('US-new-york', visit: 3), 'assets/marks/postage/US-new-york@4.webp');
    });
  });
}

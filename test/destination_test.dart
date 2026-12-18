import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';

void main() {
  group('목적지 목록', () {
    test('JSON으로 저장하고 읽는다', () {
      const l = [Destination('IT', 'IT-milan'), Destination('FR')];
      final raw = Destination.encodeList(l);
      expect(Destination.decodeList(raw), l);
      expect(Destination.encodeList(const []), isNull);
    });

    test('목록이 없거나 깨졌으면 예전 나라·도시 칸으로 하나', () {
      expect(Destination.decodeList(null, country: 'jp', city: 'JP-tokyo'), const [Destination('JP', 'JP-tokyo')]);
      expect(Destination.decodeList('not json', country: 'FR'), const [Destination('FR')]);
      expect(Destination.decodeList(null), isEmpty);
    });

    test('겹치는 목적지와 빈 나라는 빼고 읽는다', () {
      expect(Destination.decodeList('[{"country":"IT"},{"country":"IT"},{"country":""},{"city":"x"},{"country":"it","city":"IT-rome"}]'), const [Destination('IT'), Destination('IT', 'IT-rome')]);
    });

    test('여행의 대표 나라·도시는 첫 목적지, 나라 목록은 겹치지 않게', () {
      final t = Trip(id: 't', title: 'x', destinations: const [Destination('IT', 'IT-milan'), Destination('IT', 'IT-rome'), Destination('FR')]);
      expect((t.country, t.city), ('IT', 'IT-milan'));
      expect(t.countries, ['IT', 'FR']);
      expect(Trip(id: 't', title: 'x', country: 'JP').destinations, const [Destination('JP')]);
      expect(Trip(id: 't', title: 'x').country, isNull);
    });
  });
}

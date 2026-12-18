import '../l10n/lang.dart';
import 'marks.dart';

/// 나라별 주요 도시. 키는 여권 도장 그림과 같은 '나라코드-도시' 꼴이다(assets/marks/manifest.json).
/// 새 여행 창의 도시 선택에 쓴다. 도장 그림이 없는 도시는 나라 도장을 쓴다.
class Cities {
  Cities._();

  /// 나라 코드 → [(도시 키, 한국어 이름)], 고르기 쉬운 순서(대표 도시 먼저)
  static const byCountry = <String, List<(String, String)>>{
    'GB': [('GB-london', '런던'), ('GB-manchester', '맨체스터'), ('GB-edinburgh', '에든버러')],
    'FR': [('FR-paris', '파리'), ('FR-lyon', '리옹'), ('FR-marseille', '마르세유'), ('FR-villandry', '빌랑드리')],
    'DE': [('DE-berlin', '베를린'), ('DE-munich', '뮌헨'), ('DE-hamburg', '함부르크'), ('DE-frankfurt', '프랑크푸르트')],
    'IT': [('IT-rome', '로마'), ('IT-milan', '밀라노'), ('IT-naples', '나폴리'), ('IT-florence', '피렌체'), ('IT-pisa', '피사')],
    'ES': [('ES-madrid', '마드리드'), ('ES-barcelona', '바르셀로나'), ('ES-seville', '세비야')],
    'PT': [('PT-lisbon', '리스본'), ('PT-porto', '포르투'), ('PT-sintra', '신트라')],
    'NL': [('NL-amsterdam', '암스테르담'), ('NL-rotterdam', '로테르담')],
    'BE': [('BE-brussels', '브뤼셀'), ('BE-antwerp', '앤트워프')],
    'CH': [('CH-bern', '베른'), ('CH-zurich', '취리히'), ('CH-geneva', '제네바')],
    'AT': [('AT-vienna', '빈'), ('AT-salzburg', '잘츠부르크')],
    'CZ': [('CZ-prague', '프라하'), ('CZ-brno', '브르노')],
    'PL': [('PL-warsaw', '바르샤바'), ('PL-krakow', '크라쿠프')],
    'HU': [('HU-budapest', '부다페스트'), ('HU-debrecen', '데브레첸')],
    'GR': [('GR-athens', '아테네'), ('GR-thessaloniki', '테살로니키')],
    'SE': [('SE-stockholm', '스톡홀름'), ('SE-gothenburg', '예테보리')],
    'NO': [('NO-oslo', '오슬로'), ('NO-bergen', '베르겐')],
    'DK': [('DK-copenhagen', '코펜하겐'), ('DK-aarhus', '오르후스')],
    'FI': [('FI-helsinki', '헬싱키'), ('FI-tampere', '탐페레')],
    'IE': [('IE-dublin', '더블린'), ('IE-cork', '코크')],
    'TR': [('TR-ankara', '앙카라'), ('TR-istanbul', '이스탄불'), ('TR-izmir', '이즈미르')],
    'US': [('US-washington-dc', '워싱턴 D.C.'), ('US-new-york', '뉴욕'), ('US-los-angeles', '로스앤젤레스'), ('US-chicago', '시카고'), ('US-san-francisco', '샌프란시스코'), ('US-california', '캘리포니아'), ('US-las-vegas', '라스베이거스'), ('US-miami', '마이애미'), ('US-honolulu', '호놀룰루'), ('US-texas', '텍사스')],
    'CA': [('CA-ottawa', '오타와'), ('CA-toronto', '토론토'), ('CA-vancouver', '밴쿠버'), ('CA-montreal', '몬트리올'), ('CA-banff', '밴프')],
    'MX': [('MX-mexico-city', '멕시코시티'), ('MX-guadalajara', '과달라하라'), ('MX-monterrey', '몬테레이')],
    'KR': [('KR-seoul', '서울'), ('KR-busan', '부산'), ('KR-jeju', '제주'), ('KR-gyeongju', '경주')],
    'JP': [('JP-tokyo', '도쿄'), ('JP-osaka', '오사카'), ('JP-yokohama', '요코하마'), ('JP-nagoya', '나고야'), ('JP-fukuoka', '후쿠오카'), ('JP-sapporo', '삿포로'), ('JP-kyoto', '교토'), ('JP-okinawa', '오키나와'), ('JP-aizuwakamatsu', '아이즈와카마쓰')],
    'CN': [('CN-beijing', '베이징'), ('CN-shanghai', '상하이'), ('CN-guangzhou', '광저우'), ('CN-shenzhen', '선전'), ('CN-chengdu', '청두'), ('CN-chongqing', '충칭')],
    'TW': [('TW-taipei', '타이베이'), ('TW-kaohsiung', '가오슝'), ('TW-taichung', '타이중')],
    'MN': [('MN-ulaanbaatar', '울란바토르'), ('MN-darkhan', '다르항')],
    'VN': [('VN-hanoi', '하노이'), ('VN-ho-chi-minh-city', '호찌민'), ('VN-da-nang', '다낭')],
    'TH': [('TH-bangkok', '방콕'), ('TH-chiang-mai', '치앙마이'), ('TH-phuket', '푸껫')],
    'ID': [('ID-jakarta', '자카르타'), ('ID-surabaya', '수라바야'), ('ID-bali', '발리')],
    'PH': [('PH-manila', '마닐라'), ('PH-cebu', '세부'), ('PH-davao', '다바오')],
    'MY': [('MY-kuala-lumpur', '쿠알라룸푸르'), ('MY-johor-bahru', '조호르바루'), ('MY-penang', '페낭')],
    'SG': [('SG-singapore', '싱가포르')],
    'AU': [('AU-sydney', '시드니'), ('AU-melbourne', '멜버른')],
    'BR': [('BR-sao-paulo', '상파울루')],
    'EE': [('EE-tallinn', '탈린')],
    'LV': [('LV-riga', '리가')],
    'IN': [('IN-agra', '아그라')],
    'RU': [('RU-moscow', '모스크바'), ('RU-sochi', '소치'), ('RU-volgograd', '볼고그라드')],
  };

  /// [country]의 주요 도시. 없으면 빈 목록.
  static List<(String, String)> of(String? country) {
    final l = byCountry[country?.toUpperCase()] ?? const <(String, String)>[];
    return L10n.en ? [for (final (k, _) in l) (k, nameEn(k))] : l;
  }

  /// 도시 키의 영어 이름: 도장 목록의 영문 이름, 없으면 키에서 만든다('US-new-york' → 'New York')
  static String nameEn(String key) {
    final m = MarkCatalog.maybeInstance?.nameOf(key);
    if (m != null && m.isNotEmpty) return m;
    return key.split('-').skip(1).map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
  }

  /// 도시 키의 이름(화면 언어). 목록에 없으면 null.
  static String? name(String? key) {
    if (key == null) return null;
    for (final (k, n) in of(key.split('-').first)) {
      if (k == key) return n;
    }
    return null;
  }
}

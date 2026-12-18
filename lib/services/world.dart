import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/lang.dart';

/// 점 세계지도와 나라 목록(assets/world/world.json, Natural Earth 기반 시안 데이터).
///
/// [dots]는 (행, 열, 나라 번호). 나라 번호는 [countries]의 순서다.
class World {
  World({required this.cols, required this.rows, required this.countries, required this.dots});

  final int cols, rows;
  final List<(String code, String name)> countries;
  final List<(int row, int col, int country)> dots;

  /// 방문 비율의 분모: UN 회원국 193개 + 옵서버 2개(바티칸, 팔레스타인)
  static const denominator = 195;
  static String get denominatorNote => tr('UN 회원국 193 + 옵서버 2', 'UN members 193 + 2 observers');

  /// 기본 우표 그림이 있는 나라(나머지는 국기)
  static const stampArt = {'JP', 'KR', 'FR', 'GB', 'US', 'IT', 'CN', 'TW', 'TH', 'VN', 'SG'};

  static World? _instance;
  static World get instance => _instance ?? (throw StateError('World.load()를 먼저 불러야 해요'));
  static set instance(World w) => _instance = w;

  static Future<World> load([AssetBundle? bundle]) async {
    final raw = await (bundle ?? rootBundle).loadString('assets/world/world.json');
    return _instance = World.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  factory World.fromJson(Map<String, dynamic> j) => World(
        cols: j['cols'] as int,
        rows: j['rows'] as int,
        countries: [for (final c in j['countries'] as List) (c[0] as String, c[1] as String)],
        dots: [for (final d in j['dots'] as List) (d[0] as int, d[1] as int, d[2] as int)],
      );

  /// 나라 영어 이름(영어 화면). 없으면 한국어 이름을 쓴다.
  static const namesEn = <String, String>{
    'FJ': 'Fiji',
    'TZ': 'Tanzania',
    'EH': 'Western Sahara',
    'CA': 'Canada',
    'US': 'United States',
    'KZ': 'Kazakhstan',
    'UZ': 'Uzbekistan',
    'PG': 'Papua New Guinea',
    'ID': 'Indonesia',
    'AR': 'Argentina',
    'CL': 'Chile',
    'CD': 'DR Congo',
    'SO': 'Somalia',
    'KE': 'Kenya',
    'SD': 'Sudan',
    'TD': 'Chad',
    'HT': 'Haiti',
    'DO': 'Dominican Republic',
    'RU': 'Russia',
    'BS': 'Bahamas',
    'FK': 'Falkland Islands',
    'NO': 'Norway',
    'GL': 'Greenland',
    'TF': 'French Southern Lands',
    'TL': 'Timor-Leste',
    'ZA': 'South Africa',
    'LS': 'Lesotho',
    'MX': 'Mexico',
    'UY': 'Uruguay',
    'BR': 'Brazil',
    'BO': 'Bolivia',
    'PE': 'Peru',
    'CO': 'Colombia',
    'PA': 'Panama',
    'CR': 'Costa Rica',
    'NI': 'Nicaragua',
    'HN': 'Honduras',
    'SV': 'El Salvador',
    'GT': 'Guatemala',
    'BZ': 'Belize',
    'VE': 'Venezuela',
    'GY': 'Guyana',
    'SR': 'Suriname',
    'FR': 'France',
    'EC': 'Ecuador',
    'PR': 'Puerto Rico',
    'JM': 'Jamaica',
    'CU': 'Cuba',
    'ZW': 'Zimbabwe',
    'BW': 'Botswana',
    'NA': 'Namibia',
    'SN': 'Senegal',
    'ML': 'Mali',
    'MR': 'Mauritania',
    'BJ': 'Benin',
    'NE': 'Niger',
    'NG': 'Nigeria',
    'CM': 'Cameroon',
    'TG': 'Togo',
    'GH': 'Ghana',
    'CI': "Côte d'Ivoire",
    'GN': 'Guinea',
    'GW': 'Guinea-Bissau',
    'LR': 'Liberia',
    'SL': 'Sierra Leone',
    'BF': 'Burkina Faso',
    'CF': 'Central African Republic',
    'CG': 'Congo',
    'GA': 'Gabon',
    'GQ': 'Equatorial Guinea',
    'ZM': 'Zambia',
    'MW': 'Malawi',
    'MZ': 'Mozambique',
    'SZ': 'Eswatini',
    'AO': 'Angola',
    'BI': 'Burundi',
    'IL': 'Israel',
    'LB': 'Lebanon',
    'MG': 'Madagascar',
    'PS': 'Palestine',
    'GM': 'Gambia',
    'TN': 'Tunisia',
    'DZ': 'Algeria',
    'JO': 'Jordan',
    'AE': 'United Arab Emirates',
    'QA': 'Qatar',
    'KW': 'Kuwait',
    'IQ': 'Iraq',
    'OM': 'Oman',
    'VU': 'Vanuatu',
    'KH': 'Cambodia',
    'TH': 'Thailand',
    'LA': 'Laos',
    'MM': 'Myanmar',
    'VN': 'Vietnam',
    'KP': 'North Korea',
    'KR': 'South Korea',
    'MN': 'Mongolia',
    'IN': 'India',
    'BD': 'Bangladesh',
    'BT': 'Bhutan',
    'NP': 'Nepal',
    'PK': 'Pakistan',
    'AF': 'Afghanistan',
    'TJ': 'Tajikistan',
    'KG': 'Kyrgyzstan',
    'TM': 'Turkmenistan',
    'IR': 'Iran',
    'SY': 'Syria',
    'AM': 'Armenia',
    'SE': 'Sweden',
    'BY': 'Belarus',
    'UA': 'Ukraine',
    'PL': 'Poland',
    'AT': 'Austria',
    'HU': 'Hungary',
    'MD': 'Moldova',
    'RO': 'Romania',
    'LT': 'Lithuania',
    'LV': 'Latvia',
    'EE': 'Estonia',
    'DE': 'Germany',
    'BG': 'Bulgaria',
    'GR': 'Greece',
    'TR': 'Türkiye',
    'AL': 'Albania',
    'HR': 'Croatia',
    'CH': 'Switzerland',
    'LU': 'Luxembourg',
    'BE': 'Belgium',
    'NL': 'Netherlands',
    'PT': 'Portugal',
    'ES': 'Spain',
    'IE': 'Ireland',
    'NC': 'New Caledonia',
    'SB': 'Solomon Islands',
    'NZ': 'New Zealand',
    'AU': 'Australia',
    'LK': 'Sri Lanka',
    'CN': 'China',
    'TW': 'Taiwan',
    'IT': 'Italy',
    'DK': 'Denmark',
    'GB': 'United Kingdom',
    'IS': 'Iceland',
    'AZ': 'Azerbaijan',
    'GE': 'Georgia',
    'PH': 'Philippines',
    'MY': 'Malaysia',
    'BN': 'Brunei',
    'SI': 'Slovenia',
    'FI': 'Finland',
    'SK': 'Slovakia',
    'CZ': 'Czechia',
    'ER': 'Eritrea',
    'JP': 'Japan',
    'PY': 'Paraguay',
    'YE': 'Yemen',
    'SA': 'Saudi Arabia',
    'CY': 'Cyprus',
    'MA': 'Morocco',
    'EG': 'Egypt',
    'LY': 'Libya',
    'ET': 'Ethiopia',
    'DJ': 'Djibouti',
    'UG': 'Uganda',
    'RW': 'Rwanda',
    'BA': 'Bosnia and Herzegovina',
    'MK': 'North Macedonia',
    'RS': 'Serbia',
    'ME': 'Montenegro',
    'XK': 'Kosovo',
    'TT': 'Trinidad and Tobago',
    'SS': 'South Sudan',
    'HK': 'Hong Kong',
    'SG': 'Singapore',
    'MO': 'Macau',
    'MV': 'Maldives',
    'MT': 'Malta',
  };

  late final Map<String, String> _names = {for (final c in countries) c.$1: c.$2};

  /// 한국어 이름(화면 언어와 상관없이)
  String nameKo(String code) => _names[code] ?? code;

  /// 화면 언어에 맞는 나라 이름
  String name(String code) => L10n.en ? (namesEn[code] ?? nameKo(code)) : nameKo(code);
  bool has(String code) => _names.containsKey(code);

  /// 가나다(영어 화면은 ABC) 순 나라 목록, [query]가 있으면 한국어·영어 이름과 코드로 거른다(공백 무시)
  List<(String, String)> search(String query) {
    final q = query.replaceAll(RegExp(r'\s'), '').toLowerCase();
    final l = [
      for (final c in countries)
        if (q.isEmpty || '${c.$2}${namesEn[c.$1] ?? ''}${c.$1}'.replaceAll(RegExp(r'\s'), '').toLowerCase().contains(q)) (c.$1, name(c.$1)),
    ];
    l.sort((a, b) => a.$2.toLowerCase().compareTo(b.$2.toLowerCase()));
    return l;
  }
}

/// 작은 국기 이미지(flag-icons, MIT)
class FlagImage extends StatelessWidget {
  const FlagImage(this.code, {super.key, this.height = 14});
  final String? code;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = code;
    if (c == null || c.isEmpty) return SizedBox(height: height);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height * .14),
      child: Image.asset('assets/flags/$c.webp', height: height, width: height * 4 / 3, fit: BoxFit.cover, errorBuilder: (_, __, ___) => SizedBox(height: height, width: height * 4 / 3)),
    );
  }
}

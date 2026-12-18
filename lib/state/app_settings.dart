import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/lang.dart';
import '../widgets/snap_button.dart';

/// 여권 커버 종류. 앞 6개는 클래식 색, 뒤는 소재 커버(속지 색이 따로 있다).
class PassportCover {
  const PassportCover(this.id, this.name, {this.page = const Color(0xFFEAF2F6), this.ink = const Color(0xFF223A5E), this.tab, this.side = const Color(0xFF0F2050), this.pages, this.visas = 'abcdefghijklmn'});
  final String id, name;

  /// 입체 여권의 옆면(책등·커버 두께) 색
  final Color side;

  /// 속지 바탕색, 속지 글자색
  final Color page, ink;

  /// 스냅 탭(여권을 열 때 젖혀지며 분리되는 단추 탭). 원본 1024x1382 기준 좌표.
  final SnapTab? tab;

  /// 화면 언어에 맞는 커버 이름
  String get label => tr(name, _coverNamesEn[id] ?? name);

  /// 속지 그림 묶음(`assets/passport/<pages>/`). 없으면 앱이 종이색 위에 길로셰 무늬를 그린다.
  /// 묶음에는 page_map, page_profile, page_visa_<글자>가 있고 VISA 쪽은 [visas] 순서로 돌아가며 쓴다.
  final String? pages;

  /// 묶음에 든 VISA 그림 글자들. 클래식은 a~n(14장), 소재 커버는 a~d(4장).
  final String visas;

  /// [index]쪽(0: 세계지도, 1: 프로필, 2~: VISA)의 속지 그림. 묶음이 없으면 null.
  String? pageArt(int index) {
    final p = pages;
    if (p == null) return null;
    final name = switch (index) {
      0 => 'map',
      1 => 'profile',
      _ => 'visa_${visas[(index - 2) % visas.length]}',
    };
    return 'assets/passport/$p/page_$name.webp';
  }

  String get asset => 'assets/covers/$id.webp';
  String get tabAsset => 'assets/covers/${id}_tab.webp';
}

class SnapTab {
  const SnapTab({required this.left, required this.top, required this.bottom, required this.studX, required this.studY, required this.studD, required this.radius, required this.metal});
  final double left, top, bottom, studX, studY, studD, radius;

  /// 스냅 단추 금속. 탭 그림에는 단추가 없고, 탭을 젖히면 드러나는 스터드만 앱이 그린다.
  final SnapMetal metal;
}

const passportCovers = <PassportCover>[
  PassportCover('navy', '클래식 네이비', side: Color(0xFF0F2050), pages: 'classic'),
  PassportCover('wine', '클래식 와인', side: Color(0xFF40101E), pages: 'classic'),
  PassportCover('forest', '클래식 포레스트', side: Color(0xFF102F24), pages: 'classic'),
  PassportCover('plum', '클래식 플럼', side: Color(0xFF2B1C47), pages: 'classic'),
  PassportCover('teal', '클래식 틸', side: Color(0xFF0C3A42), pages: 'classic'),
  PassportCover('ink', '클래식 잉크', side: Color(0xFF171A21), pages: 'classic'),
  PassportCover('navy2', '네이비 크리스탈', page: Color(0xFFE6ECF7), ink: Color(0xFF1F2F5A), side: Color(0xFF0A1430), pages: 'navy2', visas: 'abcd'),
  PassportCover('burg', '버건디 하트', page: Color(0xFFDDF1EC), ink: Color(0xFF1F5C52), side: Color(0xFF5A1424), pages: 'burg', visas: 'abcd'),
  PassportCover('tooled', '민트 플로럴 가죽',
      page: Color(0xFFE8F3EA),
      ink: Color(0xFF2F5A3C),
      side: Color(0xFF7FB8A4),
      pages: 'tooled',
      visas: 'abcd',
      tab: SnapTab(left: 756, top: 587, bottom: 784, studX: 862, studY: 685, studD: 15.6, radius: 11.7, metal: SnapMetal.brass)),
  PassportCover('pinkq', '핑크 하트 퀼팅',
      page: Color(0xFFF8E9EE),
      ink: Color(0xFF7A3A52),
      side: Color(0xFFF1B4C4),
      pages: 'pinkq',
      visas: 'abcd',
      tab: SnapTab(left: 723, top: 530, bottom: 800, studX: 855, studY: 655, studD: 17.6, radius: 13.7, metal: SnapMetal.roseGold)),
  PassportCover('cow', '카우 퍼', page: Color(0xFFF3EEE4), ink: Color(0xFF4A4036), side: Color(0xFFD9CBB8), pages: 'cow', visas: 'abcd'),
];

const _coverNamesEn = {
  'navy': 'Classic Navy', 'wine': 'Classic Wine', 'forest': 'Classic Forest', 'plum': 'Classic Plum', 'teal': 'Classic Teal', 'ink': 'Classic Ink',
  'navy2': 'Navy Crystal', 'burg': 'Burgundy Heart', 'tooled': 'Mint Floral Leather', 'pinkq': 'Pink Heart Quilt', 'cow': 'Cow Fur',
};

PassportCover coverOf(String id) => passportCovers.firstWhere((c) => c.id == id, orElse: () => passportCovers.first);

/// 앱 전체 설정과 프로필. 이 기기에만 저장된다(shared_preferences).
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs) {
    final raw = _prefs?.getString(_key);
    if (raw != null) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      themeMode = ThemeMode.values.asNameMap()[j['theme']] ?? ThemeMode.system;
      name = j['name'] as String? ?? '';
      bio = j['bio'] as String? ?? '';
      avatarPath = j['avatar'] as String?;
      ppCover = j['ppCover'] as String? ?? 'navy';
      ppPhotoPath = j['ppPhoto'] as String?;
      stickers = [for (final s in j['stickers'] as List? ?? const []) s as String];
      mapColor = j['mapColor'] == null ? null : Color(j['mapColor'] as int);
      reduceMotion = j['motion'] as bool?;
      language = AppLang.parse(j['lang'] as String?);
    }
  }

  static const _key = 'stamply.app.v1';
  final SharedPreferences? _prefs;

  ThemeMode themeMode = ThemeMode.system;
  String name = '';
  String bio = '';
  String? avatarPath;
  String ppCover = 'navy';
  String? ppPhotoPath;

  /// 내 스티커 팩(여러 여행에서 같이 쓴다). 문서 폴더 상대 경로, 최신이 앞.
  List<String> stickers = [];

  /// 세계지도에서 다녀온 나라 색(없으면 진한 남색/잉크)
  Color? mapColor;

  /// 모션 줄이기. null이면 기기의 '동작 줄이기' 설정을 따른다.
  bool? reduceMotion;

  /// 화면 언어. null이면 기기 언어를 따른다.
  AppLang? language;

  /// 지금 모션을 줄여야 하는지([system]은 기기 설정)
  bool reducesMotion(bool system) => reduceMotion ?? system;

  static Future<AppSettings> open() async => AppSettings(await SharedPreferences.getInstance());

  void update(void Function(AppSettings s) f) {
    f(this);
    _prefs?.setString(
        _key,
        jsonEncode({
          'theme': themeMode.name, 'name': name, 'bio': bio, 'avatar': avatarPath,
          'ppCover': ppCover, 'ppPhoto': ppPhotoPath, 'stickers': stickers, 'mapColor': mapColor?.toARGB32(),
          'motion': reduceMotion, 'lang': language?.code,
        }));
    notifyListeners();
  }

  /// 지금 화면이 다크 모드인지(시스템 설정 따름 포함)
  bool isDark(BuildContext context) =>
      themeMode == ThemeMode.dark || (themeMode == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
}

class AppScope extends InheritedNotifier<AppSettings> {
  const AppScope({super.key, required AppSettings settings, required super.child}) : super(notifier: settings);
  static AppSettings of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppSettings read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppSettings? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
}

/// 앱 공통 색. 다크 모드면 바탕과 글자가 바뀐다.
class AppColors {
  const AppColors(this.dark);
  final bool dark;
  static AppColors of(BuildContext context) => AppColors(AppScope.maybeOf(context)?.isDark(context) ?? false);

  Color get bg => dark ? const Color(0xFF111114) : const Color(0xFFF2F2F5);
  Color get ink => dark ? const Color(0xFFF5F5F7) : const Color(0xFF1D1D1F);
  Color get ink2 => dark ? const Color(0xFFA1A1A8) : const Color(0xFF55555B);
  Color get ink3 => dark ? const Color(0xFF55555B) : const Color(0xFF7C7C82);
  Color get card => dark ? const Color(0xFF1E1E22) : Colors.white;
  Color get fill => dark ? const Color(0xFF2A2A2F) : const Color(0xFFE5E5EA);
  Color get line => dark ? Colors.white.withValues(alpha: .08) : Colors.black.withValues(alpha: .08);
  Color get glassTint => dark ? const Color(0xFF2A2A30) : Colors.white;
}

/// 앱이 지금 다크 모드인지(AppScope가 없으면 라이트)
bool appDarkOf(BuildContext context) => AppScope.maybeOf(context)?.isDark(context) ?? false;

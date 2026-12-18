import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/widgets.dart';

/// 앱 화면 언어. 설정에서 고르고, 고르지 않으면 기기 언어를 따른다(한국어가 아니면 영어).
enum AppLang {
  ko('ko', '한국어'),
  en('en', 'English');

  const AppLang(this.code, this.label);
  final String code;

  /// 그 언어로 쓴 언어 이름(설정 목록에 그대로 보인다)
  final String label;

  Locale get locale => Locale(code);

  static AppLang? parse(String? code) => code == null ? null : values.asNameMap()[code];

  /// 기기 언어에 맞는 화면 언어
  static AppLang fromLocale(Locale l) => l.languageCode == 'ko' ? ko : en;
}

/// 지금 화면 언어. [L10n.apply]로 바꾸면 화면 전체가 다시 그려진다.
class L10n {
  L10n._();

  static AppLang lang = AppLang.ko;

  static bool get en => lang == AppLang.en;

  /// 설정 값([choice], null이면 기기 언어)으로 화면 언어를 정한다. 바뀌었으면 true.
  static bool resolve(AppLang? choice) {
    final next = choice ?? AppLang.fromLocale(PlatformDispatcher.instance.locale);
    if (next == lang) return false;
    lang = next;
    return true;
  }

  /// 언어를 바꾸기 직전에 부른다(화면을 찍어 부드럽게 넘기는 LanguageCrossfade)
  static VoidCallback? beforeApply;

  /// 화면 언어를 바꾸고, 떠 있는 모든 화면을 상태는 그대로 둔 채 다시 그린다.
  static void apply(AppLang? choice) {
    final next = choice ?? AppLang.fromLocale(PlatformDispatcher.instance.locale);
    if (next != lang) beforeApply?.call();
    if (!resolve(choice)) return;
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return;
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    root.visitChildren(mark);
  }
}

/// 화면 문구: 지금 언어에 맞는 쪽을 고른다. `tr('일정 추가', 'Add plan')`
String tr(String ko, String en) => L10n.lang == AppLang.en ? en : ko;

/// 영어 수 표현: plural(1, 'trip') → '1 trip', plural(3, 'trip') → '3 trips'
String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// 'yyyy-MM-dd' 날짜를 화면 언어로: '3월 5일' / 'Mar 5'. [time]이 있으면 뒤에 붙인다.
String dayLabel(String day, [String time = '']) {
  final m = int.parse(day.substring(5, 7)), d = int.parse(day.substring(8, 10));
  final s = L10n.en ? '${_monthsEn[m - 1]} $d' : '$m월 $d일';
  return time.isEmpty ? s : '$s $time';
}
/// 달력 머리글: '2026년 3월' / 'March 2026'
String monthLabel(int year, int month) => L10n.en ? '${_monthsLong[month - 1]} $year' : '$year년 $month월';

const _monthsLong = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

import 'package:flutter/widgets.dart';

/// 모션 줄이기.
///
/// 켜져 있으면 화면이 커지고 날아가는 전환 대신 짧게 흐려졌다 나타나고(크로스페이드),
/// 배경에서 계속 움직이는 효과는 멈추고, 영상은 직접 열어 보기 전까지 첫 장면으로 멈춰 있다.
/// 앱 맨 위에서 [MediaQueryData.disableAnimations]를 이 값으로 덮어쓰므로
/// 화면 안에서는 [Motion.of]로, 화면 밖(전환 경로를 만드는 함수)에서는 [Motion.reduce]로 읽는다.
class Motion {
  Motion._();

  /// 앱 전체의 현재 값. 앱 맨 위 빌더가 맞춰 둔다.
  static bool reduce = false;

  /// 모션 줄이기일 때 쓰는 크로스페이드 시간
  static const fade = Duration(milliseconds: 220);

  static bool of(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? reduce;

  /// 전환 시간: 모션 줄이기면 짧은 크로스페이드 시간
  static Duration duration(Duration normal) => reduce ? fade : normal;

  /// 모션 줄이기면 [child]를 흐려졌다 나타나게만 한다. 아니면 [normal]이 만든 원래 전환을 쓴다.
  static Widget transition(Animation<double> animation, Widget child, Widget Function() normal) {
    if (!reduce) return normal();
    return FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child);
  }

  /// 화면(pageBuilder의 결과)을 감싼다. 모션 줄이기면 이 화면의 Hero 비행을 꺼서 요소가 날아가지 않게 한다.
  /// Hero는 경로의 화면 안쪽에서 찾으므로 전환(transitionsBuilder)이 아니라 여기서 꺼야 한다.
  static Widget page(Widget page) => reduce ? HeroMode(enabled: false, child: page) : page;

  /// 계속 도는 배경 애니메이션을 모션 설정에 맞춰 멈추거나 다시 돌린다
  static void loop(AnimationController c, BuildContext context, {bool reverse = false}) {
    if (of(context)) {
      if (c.isAnimating) c.stop();
    } else if (!c.isAnimating) {
      c.repeat(reverse: reverse);
    }
  }
}

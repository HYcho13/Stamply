import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 자식을 화면의 [from] 자리에서 제자리까지 키워 보인다(진행도는 [animation]).
///
/// Hero를 쓸 수 없는 곳(이미 다른 Hero 안에 있는 요소)에서 같은 효과를 낸다.
/// 그리는 순간 자기 화면 위치를 재서 옮기므로, 레이아웃이 끝난 자리로 정확히 날아간다.
class GrowFromRect extends SingleChildRenderObjectWidget {
  const GrowFromRect({super.key, required this.from, required this.animation, this.curve = Curves.linear, required super.child});
  final Rect? from;
  final Animation<double> animation;
  final Curve curve;

  @override
  RenderGrowFromRect createRenderObject(BuildContext context) => RenderGrowFromRect(from, animation, curve);

  @override
  void updateRenderObject(BuildContext context, RenderGrowFromRect renderObject) => renderObject
    ..from = from
    ..animation = animation
    ..curve = curve;
}

class RenderGrowFromRect extends RenderProxyBox {
  RenderGrowFromRect(this._from, this._animation, this.curve);

  Rect? _from;
  set from(Rect? v) {
    if (v == _from) return;
    _from = v;
    markNeedsPaint();
  }

  Animation<double> _animation;
  set animation(Animation<double> v) {
    if (v == _animation) return;
    if (attached) {
      _animation.removeListener(markNeedsPaint);
      v.addListener(markNeedsPaint);
    }
    _animation = v;
    markNeedsPaint();
  }

  Curve curve;

  double get _t => curve.transform(_animation.value.clamp(0.0, 1.0));

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _animation.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => _t >= 1 && super.hitTest(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) {
    final from = _from, t = _t;
    if (from == null || t >= 1 || size.isEmpty) return super.paint(context, offset);
    final me = localToGlobal(Offset.zero) & size;
    final r = Rect.lerp(from, me, t)!;
    final m = Matrix4.translationValues(r.left - me.left, r.top - me.top, 0)..scaleByDouble(r.width / size.width, r.height / size.height, 1, 1);
    context.pushTransform(needsCompositing, offset, m, super.paint);
  }
}

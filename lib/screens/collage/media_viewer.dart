
import 'package:flutter/material.dart';
import '../../l10n/lang.dart';
import '../../widgets/glass.dart';
import '../../widgets/liquid_glass.dart';

import '../../models/models.dart';
import '../../widgets/look.dart';
import '../../widgets/media_view.dart';
import '../../widgets/motion.dart';

/// 사진을 누르면 그 사진이 제자리에서 날아올라 크게 펼쳐진다(Hero). 좌우로 같은 엽서의 사진을 넘긴다.
Route<void> mediaViewerRoute({required TripItem item, required int index, required String heroPrefix}) => PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: Motion.duration(const Duration(milliseconds: 520)),
      reverseTransitionDuration: Motion.duration(const Duration(milliseconds: 460)),
      pageBuilder: (c, a, s) => Motion.page(MediaViewer(item: item, index: index, heroPrefix: heroPrefix)),
      transitionsBuilder: (c, a, s, child) => Motion.transition(a, child, () => child),
    );

class MediaViewer extends StatefulWidget {
  const MediaViewer({super.key, required this.item, required this.index, required this.heroPrefix});
  final TripItem item;
  final int index;
  final String heroPrefix;
  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> with SingleTickerProviderStateMixin {
  late final _pc = PageController(initialPage: widget.index);
  late int _page = widget.index;

  /// 0: 사진 + 짧은 설명(시간·제목), 1: 위로 쓸어올려 상세 정보(시간·제목·장소·메모)가 펼쳐진 상태
  late final _info = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    _pc.dispose();
    _info.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d, double h) => _info.value -= (d.primaryDelta ?? 0) / (h * .55);

  void _settle(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final open = v.abs() > 300 ? v < 0 : _info.value > .4;
    _info.animateTo(open ? 1 : 0, curve: Curves.easeOutCubic, duration: Motion.duration(const Duration(milliseconds: 420)));
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.item.card!.media;
    final a = ModalRoute.of(context)!.animation!;
    final it = widget.item;
    final memo = it.card!.memo.isNotEmpty ? it.card!.memo : it.memo;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(children: [
        Positioned.fill(
          child: FadeTransition(
            opacity: a,
            child: ClipRect(child: BackdropFilter(filter: glassFilter(30), child: ColoredBox(color: const Color(0xFFF2F2F5).withValues(alpha: .66)))),
          ),
        ),
        SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              // 떠 있는 닫기 단추: 리퀴드 글래스 구슬
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 16, 6),
                child: Tooltip(
                  message: tr('닫기', 'Close'),
                  child: Semantics(
                    button: true,
                    label: tr('닫기', 'Close'),
                    child: LiquidGlassContainer(
                      radius: 20,
                      dark: false,
                      pressDepth: .08,
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(width: 40, height: 40, child: Icon(Icons.close_rounded, size: 22)),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final h = box.maxHeight;
                // 사진 칸은 위쪽 70%. 짧은 설명은 그 바로 아래(화면 맨 아래가 아니라 사진 가까이)
                final photoH = h * .7;
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragUpdate: (d) => _drag(d, h),
                  onVerticalDragEnd: _settle,
                  child: AnimatedBuilder(
                    animation: _info,
                    builder: (context, _) {
                      final t = _info.value;
                      return Stack(children: [
                        // 쓸어올리면 사진이 위로 붙으며 작아진다(아이폰 사진 앱처럼)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: photoH,
                          child: Transform.scale(
                            scale: 1 - .42 * t,
                            alignment: Alignment.topCenter,
                            child: PageView.builder(
                              controller: _pc,
                              itemCount: media.length,
                              onPageChanged: (i) => setState(() => _page = i),
                              itemBuilder: (_, i) => Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 24),
                                  child: Hero(
                                    tag: '${widget.heroPrefix}-${it.id}-$i',
                                    child: AspectRatio(
                                      aspectRatio: media[i].aspect,
                                      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: MediaView(media[i], play: true)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // 짧은 설명: 페이지 점 + 시간 + 제목
                        Positioned(
                          top: photoH + 6,
                          left: 24,
                          right: 24,
                          child: IgnorePointer(
                            ignoring: t > .5,
                            child: Opacity(
                              opacity: (1 - t * 2.2).clamp(0.0, 1.0),
                              child: FadeTransition(
                                opacity: a,
                                child: GestureDetector(
                                  onTap: () => _info.animateTo(1, curve: Curves.easeOutCubic, duration: Motion.duration(const Duration(milliseconds: 420))),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    if (media.length > 1)
                                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                        for (var i = 0; i < media.length; i++)
                                          Container(margin: const EdgeInsets.all(3), width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: i == _page ? TripLook.ink : Colors.black12)),
                                      ]),
                                    const SizedBox(height: 12),
                                    Text(dayLabel(it.day, it.time), style: const TextStyle(fontSize: 13, color: TripLook.ink2)),
                                    const SizedBox(height: 3),
                                    Text(it.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: TripLook.ink)),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // 상세 정보: 아래에서 올라오는 둥근 카드들
                        if (t > 0)
                          Positioned(
                            top: h - (h - photoH * .58 - 10) * t,
                            left: 16,
                            right: 16,
                            bottom: 0,
                            child: Opacity(
                              opacity: t.clamp(0.0, 1.0),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  _InfoCard(children: [
                                    Text(dayLabel(it.day, it.time), style: const TextStyle(fontSize: 14, color: TripLook.ink2)),
                                    const SizedBox(height: 4),
                                    Text(it.text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: TripLook.ink)),
                                  ]),
                                  if (it.place.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    _InfoCard(children: [
                                      Row(children: [
                                        const Icon(Icons.place_outlined, size: 20, color: TripLook.ink2),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(it.place, style: const TextStyle(fontSize: 16, color: TripLook.ink))),
                                      ]),
                                    ]),
                                  ],
                                  if (memo.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    _InfoCard(children: [
                                      Text(tr('메모', 'Note'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: TripLook.ink2)),
                                      const SizedBox(height: 6),
                                      Text(memo, style: const TextStyle(fontSize: 16, height: 1.45, color: TripLook.ink)),
                                    ]),
                                  ],
                                ]),
                              ),
                            ),
                          ),
                      ]);
                    },
                  ),
                );
              }),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// 상세 정보 카드(아이폰 사진 앱 정보 칸처럼 둥근 흰 판)
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .86), borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );
}

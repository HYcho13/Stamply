import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../services/world.dart';
import '../../models/models.dart';
import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import '../../sync/account.dart';
import '../share/shared_folder.dart';
import '../../widgets/liquid_glass.dart';
import '../../widgets/line_icon.dart';
import '../user/user_view.dart';
import '../world/world_view.dart';
import 'new_trip_sheet.dart';
import 'trip_folder.dart';
import 'trip_menu.dart';
import 'trip_route.dart';

enum HomeTab { trips, world, user }

/// 앱의 첫 화면: 아래 유리 탭(아이콘만)으로 홈(여행 폴더) · 세계지도 · 유저를 오간다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeTab _tab = HomeTab.trips;
  final _trips = GlobalKey<_TripsViewState>();

  void _openTrip(String id) {
    setState(() => _tab = HomeTab.trips);
    WidgetsBinding.instance.addPostFrameCallback((_) => _trips.currentState?._open(id));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(children: [
        Positioned.fill(
          child: IndexedStack(index: _tab.index, children: [
            _TripsView(key: _trips),
            WorldView(active: _tab == HomeTab.world, onOpenTrip: _openTrip),
            UserView(active: _tab == HomeTab.user),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: bottom + 16,
          child: Center(child: _TabBar(tab: _tab, onTap: (t) => setState(() => _tab = t))),
        ),
      ]),
    );
  }
}

class _TripsView extends StatefulWidget {
  const _TripsView({super.key});
  @override
  State<_TripsView> createState() => _TripsViewState();
}

class _TripsViewState extends State<_TripsView> {
  final _keys = <String, GlobalKey>{};
  final _q = TextEditingController();
  bool _search = false;
  bool _sharedOnly = false; // 공유 폴더만 보기
  String? _openId; // 여행 화면이 커져 나온 폴더
  bool _opening = false;

  GlobalKey _key(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  /// 폴더 칸 전체(폴더 + 이름 + 장수). 길게 누르기 메뉴가 이 자리에서 떠오른다.
  final _tileKeys = <String, GlobalKey>{};
  GlobalKey _tileKey(String id) => _tileKeys.putIfAbsent(id, GlobalKey.new);
  String? _menuId; // 길게 누르기 메뉴가 떠 있는 폴더

  Future<void> _menu(TripSummary s, Widget? badge) async {
    final box = _tileKey(s.trip.id).currentContext?.findRenderObject() as RenderBox?;
    if (box == null || _menuId != null || _openId != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await openTripMenu(
      context,
      summary: s,
      from: box.localToGlobal(Offset.zero) & box.size,
      preview: TripFolder(summary: s, folderKey: GlobalKey(), onOpen: () {}, badge: badge),
      onShown: () => setState(() => _menuId = s.trip.id),
      onHidden: () {
        if (mounted) setState(() => _menuId = null);
      },
    );
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  /// 검색 칸 바깥을 누르면 검색을 닫는다. 손가락을 뗀 뒤에 닫아서, 누른 폴더·단추의 탭이
  /// 먼저 처리되고 그 사이에 목록이 바뀌지 않는다.
  void _closeSearchAfter(PointerDownEvent down) {
    FocusManager.instance.primaryFocus?.unfocus();
    final router = GestureBinding.instance.pointerRouter;
    late final PointerRoute route;
    route = (e) {
      if (e.pointer != down.pointer || (e is! PointerUpEvent && e is! PointerCancelEvent)) return;
      router.removeGlobalRoute(route);
      if (!mounted || !_search) return;
      setState(() {
        _search = false;
        _q.clear();
      });
    };
    router.addGlobalRoute(route);
  }

  Future<void> _open(String tripId) async {
    if (_opening) return;
    final box = _key(tripId).currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    _opening = true;
    final home = HomeScope.read(context);
    final store = await home.openTrip(tripId);
    if (!mounted) return;
    final from = box.localToGlobal(Offset.zero) & box.size;
    final route = tripRoute(store: store, from: from);
    setState(() => _openId = tripId);
    _opening = false;
    final done = Navigator.of(context).push(route);
    // 작아지는 전환이 끝나 폴더 자리에 닿으면 폴더를 다시 보인다(사진이 폴더로 떨어진다)
    route.animation!.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && mounted) setState(() => _openId = null);
    });
    await done;
    // 배경이 엽서인 여행이면 보던 엽서 사진이 폴더 첫 자리로 꽂힌다
    final cardsBg = store.themes.values.any((t) => t.mode == BgMode.cards);
    home.setFocus(tripId, cardsBg ? store.focusMedia.value?.path : null);
    await store.flush();
    await home.load(); // 엽서 장수·사진·우표를 새로 고친다
    store.dispose(); // 동기화 알림 구독을 끊는다
  }

  Future<void> _create() async {
    final r = await showNewTripSheet(context);
    if (r == null || !mounted) return;
    final trip = await HomeScope.read(context).create(title: r.title, destinations: r.destinations);
    if (!mounted) return;
    // 새 폴더가 자리를 잡은 다음 프레임에 연다
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (mounted) _open(trip.id);
  }

  @override
  Widget build(BuildContext context) {
    final home = HomeScope.of(context);
    final c = AppColors.of(context);
    final pad = MediaQuery.paddingOf(context);
    final q = _q.text.trim().toLowerCase();
    final acc = AccountScope.maybeOf(context);
    final sharedCount = acc == null ? 0 : home.trips.where((s) => acc.isShared(s.trip.id)).length;
    final sharedOnly = _sharedOnly && sharedCount > 0;
    final trips = [
      for (final s in home.trips)
        if ((q.isEmpty || s.trip.title.toLowerCase().contains(q) || s.trip.countries.any((cc) => World.instance.name(cc).contains(q))) &&
            (!sharedOnly || acc!.isShared(s.trip.id)))
          s
    ];
    return CustomScrollView(slivers: [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, pad.top + 22, 20, 0),
        sliver: SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(tr('내 여행', 'My trips'), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -.6, color: c.ink))),
              // 검색 단추는 검색 칸과 한 묶음: 눌러도 '바깥을 눌렀다'로 치지 않고 단추가 직접 열고 닫는다
              TextFieldTapRegion(
                child: CircleButton(
                  icon: LineIcons.search,
                  tooltip: tr('여행 검색', 'Search trips'),
                  onTap: () => setState(() {
                    _search = !_search;
                    if (!_search) _q.clear();
                  }),
                ),
              ),
              const SizedBox(width: 10),
              CircleButton(icon: LineIcons.plus18, tooltip: tr('새 여행 만들기', 'New trip'), dark: true, onTap: _create),
            ]),
            const SizedBox(height: 4),
            Text(tr('여행 ${home.trips.length}개  ·  엽서 ${home.postcardCount}장', '${plural(home.trips.length, 'trip')}  ·  ${plural(home.postcardCount, 'postcard')}'), style: TextStyle(fontSize: 14, color: c.ink2)),
            if (sharedCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(children: [
                  for (final (on, label) in [(false, tr('전체', 'All')), (true, tr('공유 폴더 $sharedCount', 'Shared $sharedCount'))])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Semantics(
                        button: true,
                        selected: sharedOnly == on,
                        child: GestureDetector(
                          onTap: () => setState(() => _sharedOnly = on),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 32,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sharedOnly == on ? c.ink : (c.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .05)),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: sharedOnly == on ? c.bg : c.ink)),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: !_search
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 14),
                      // 키보드를 내린 뒤에도 바깥을 누르면 닫히도록 포커스와 상관없이 바깥 탭을 받는다
                      child: TextFieldTapRegion(
                        onTapOutside: _closeSearchAfter,
                        child: TextField(
                          controller: _q,
                          autofocus: true,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(color: c.ink),
                          decoration: InputDecoration(
                            hintText: tr('여행 이름으로 찾기', 'Search by trip name'),
                            hintStyle: TextStyle(color: c.ink3),
                            isDense: true,
                            filled: true,
                            fillColor: c.card,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                    ),
            ),
          ]),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(20, 30, 20, pad.bottom + 120),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            // 폴더는 칸 폭의 95%, 줄 간격(폴더 높이 + 사이)도 그만큼 줄였다
            mainAxisSpacing: 34 * .95,
            crossAxisSpacing: 16,
            mainAxisExtent: 222 * .95,
          ),
          itemCount: trips.length + (q.isEmpty && !sharedOnly ? 1 : 0),
          itemBuilder: (_, i) {
            if (i == trips.length) return _shrink(NewTripTile(onTap: _create));
            final s = trips[i];
            // 공유 폴더: 함께 쓰는 사람 표시
            final badge = (acc?.isShared(s.trip.id) ?? false) ? SharedBadge(tripId: s.trip.id) : null;
            // 메뉴가 떠 있는 동안 원래 폴더는 비워 두고, 같은 폴더가 그 자리에서 떠오른다
            return _shrink(Opacity(
              key: _tileKey(s.trip.id),
              opacity: _menuId == s.trip.id ? 0 : 1,
              child: TripFolder(
                key: ValueKey(s.trip.id),
                summary: s,
                folderKey: _key(s.trip.id),
                hidden: _openId == s.trip.id,
                onOpen: () => _open(s.trip.id),
                badge: badge,
                // 길게 누르면 이름·목적지·공유·삭제 메뉴
                onLongPress: () => _menu(s, badge),
              ),
            ));
          },
        ),
      ),
    ]);
  }
}

/// 홈 폴더 크기: 칸 폭의 95%로 가운데 둔다
Widget _shrink(Widget child) => Align(alignment: Alignment.topCenter, child: FractionallySizedBox(widthFactor: .95, child: child));

class _TabBar extends StatelessWidget {
  const _TabBar({required this.tab, required this.onTap});
  final HomeTab tab;
  final ValueChanged<HomeTab> onTap;
  static List<(HomeTab, LineIconData, String)> get _items => [
    (HomeTab.trips, LineIcons.folder, tr('홈', 'Home')),
    (HomeTab.world, LineIcons.globe, tr('세계지도', 'Map')),
    (HomeTab.user, LineIcons.user, tr('유저', 'Me')),
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    // 하단 바: 리퀴드 글래스
    return LiquidGlassContainer(
      radius: 30,
      dark: c.dark,
      // 다크 모드에선 그림자가 바 아래 검은 띠로 보여서 그리지 않는다
      shadow: !c.dark,
      padding: const EdgeInsets.all(6),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final (t, icon, label) in _items)
          Semantics(
            selected: t == tab,
            button: true,
            label: label,
            child: GestureDetector(
              onTap: () => onTap(t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 56,
                height: 44,
                decoration: BoxDecoration(
                  color: t == tab ? (c.dark ? Colors.white.withValues(alpha: .16) : Colors.white.withValues(alpha: .95)) : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: t == tab && !c.dark ? [BoxShadow(color: Colors.black.withValues(alpha: .1), blurRadius: 3, offset: const Offset(0, 1))] : null,
                ),
                child: Center(child: LineIcon(icon, size: 18, color: t == tab ? c.ink : c.ink2)),
              ),
            ),
          ),
      ]),
    );
  }
}

/// 둥근 버튼(흰 바탕, 또는 진한 바탕)
class CircleButton extends StatelessWidget {
  const CircleButton({super.key, required this.icon, required this.tooltip, required this.onTap, this.dark = false});
  final LineIconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final bg = dark ? c.ink : (c.dark ? Colors.white.withValues(alpha: .12) : Colors.white);
    final fg = dark ? (c.dark ? const Color(0xFF111114) : Colors.white) : c.ink;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              // 다크 모드에선 검은 덩어리로 보여서 그림자를 그리지 않는다
              boxShadow: c.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: dark ? .35 : .18), blurRadius: dark ? 22 : 16, offset: Offset(0, dark ? 10 : 6), spreadRadius: -8)],
            ),
            child: Center(child: LineIcon(icon, color: fg, size: 18)),
          ),
        ),
      ),
    );
  }
}

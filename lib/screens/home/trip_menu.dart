import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import '../../sync/account.dart';
import '../../widgets/context_menu.dart';
import '../../widgets/line_icon.dart';
import '../share/share_ui.dart';
import '../share/trip_share_sheet.dart';
import 'new_trip_sheet.dart';

enum TripMenuAction { rename, destination, share, delete }

/// 홈 폴더를 길게 누르면 뜨는 메뉴: 이름 바꾸기, 목적지 바꾸기, 공유, 삭제.
///
/// [from]은 폴더 칸이 화면에 있던 자리, [preview]는 그 자리에서 떠오를 폴더 모습.
/// 메뉴가 떠 있는 동안 원래 폴더는 부르는 쪽이 숨긴다([onShown], 폴더가 제자리에 내려앉으면 [onHidden]).
Future<void> openTripMenu(
  BuildContext context, {
  required TripSummary summary,
  required Rect from,
  required Widget preview,
  required VoidCallback onShown,
  required VoidCallback onHidden,
}) async {
  final acc = AccountScope.maybeOf(context);
  final home = HomeScope.read(context);
  final trip = summary.trip;
  onShown();
  final action = await showContextMenu<TripMenuAction>(
    context,
    from: from,
    preview: preview,
    groups: [
      [
        ContextMenuEntry(value: TripMenuAction.rename, label: tr('이름 바꾸기', 'Rename'), icon: LineIcons.pencil),
        ContextMenuEntry(value: TripMenuAction.destination, label: tr('목적지 바꾸기', 'Change destination'), icon: LineIcons.pinBig),
      ],
      if (acc?.configured ?? false) [ContextMenuEntry(value: TripMenuAction.share, label: tr('공유', 'Share'), icon: LineIcons.share)],
      [ContextMenuEntry(value: TripMenuAction.delete, label: tr('삭제', 'Delete'), icon: LineIcons.trash, destructive: true)],
    ],
    onClosed: onHidden,
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case TripMenuAction.rename:
      final name = await showGlassSheet<String>(context, (_) => _RenamePanel(title: trip.title));
      if (name != null) await home.rename(trip.id, name);
    case TripMenuAction.destination:
      final r = await showDestinationSheet(context, trip.destinations);
      if (r != null) await home.setDestinations(trip.id, r);
    case TripMenuAction.share:
      await showTripShareSheet(context, tripId: trip.id, title: trip.title);
    case TripMenuAction.delete:
      final shared = acc?.isShared(trip.id) ?? false;
      final ok = await showGlassSheet<bool>(context, (sheet) => _DeletePanel(title: trip.title, shared: shared));
      if (ok != true) return;
      await home.delete(trip.id);
      if (acc != null && acc.signedIn) acc.syncNow().catchError((Object _) {});
  }
}

class _RenamePanel extends StatefulWidget {
  const _RenamePanel({required this.title});
  final String title;
  @override
  State<_RenamePanel> createState() => _RenamePanelState();
}

class _RenamePanelState extends State<_RenamePanel> {
  late final _c = TextEditingController(text: widget.title)..selection = TextSelection(baseOffset: 0, extentOffset: widget.title.length);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = _c.text.trim();
    if (v.isEmpty) return;
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHead(tr('이름 바꾸기', 'Rename trip')),
      TextField(
        controller: _c,
        autofocus: true,
        maxLength: 40,
        textInputAction: TextInputAction.done,
        style: TextStyle(color: c.ink, fontSize: 16),
        decoration: sheetField(context, tr('여행 이름', 'Trip name')),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: SheetButton(label: tr('취소', 'Cancel'), onTap: () => Navigator.pop(context))),
        const SizedBox(width: 10),
        Expanded(child: SheetButton(label: tr('저장', 'Save'), primary: true, onTap: _c.text.trim().isEmpty ? null : _save)),
      ]),
    ]);
  }
}

class _DeletePanel extends StatelessWidget {
  const _DeletePanel({required this.title, required this.shared});
  final String title;
  final bool shared;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHead(
        tr('‘$title’ 여행을 삭제할까요?', 'Delete “$title”?'),
        body: shared
            ? tr('이 기기에서 여행이 지워지고 함께 쓰기에서 나가요. 내가 만든 여행이면 친구에게서도 지워져요.', 'This removes the trip from this device and leaves the shared trip. If you made it, it’s deleted for your friends too.')
            : tr('일정과 엽서, 사진이 모두 지워져요. 되돌릴 수 없어요.', 'All plans, postcards and photos in it will be deleted. This can’t be undone.'),
      ),
      SheetButton(label: tr('삭제', 'Delete'), danger: true, onTap: () => Navigator.pop(context, true)),
      const SizedBox(height: 8),
      SheetButton(label: tr('취소', 'Cancel'), onTap: () => Navigator.pop(context, false)),
    ]);
  }
}

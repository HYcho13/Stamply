import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../sync/account.dart';
import '../../sync/remote.dart';

/// 공유 폴더 표시: 함께 쓰는 사람 얼굴(이름 첫 글자)을 겹쳐 놓고 "함께 N명"
class SharedBadge extends StatelessWidget {
  const SharedBadge({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context) {
    final acc = AccountScope.maybeOf(context);
    final members = acc?.tripMembers[tripId] ?? const <Member>[];
    if (members.length < 2) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final me = acc?.user?.id;
    // 나는 맨 뒤, 친구가 앞에 보이게
    final list = [...members.where((m) => m.userId != me), ...members.where((m) => m.userId == me)];
    const size = 20.0, step = 13.0;
    final shown = list.take(4).toList();
    return Semantics(
      label: tr('친구 ${members.length - 1}명과 함께 쓰는 폴더', 'Shared with ${plural(members.length - 1, 'friend')}'),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: size + step * (shown.length - 1),
          height: size,
          child: Stack(children: [
            for (final (i, m) in shown.indexed)
              Positioned(
                left: step * i,
                child: Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _tone(m.userId, c.dark),
                    border: Border.all(color: c.bg, width: 1.5),
                  ),
                  child: Text(
                    m.name.isEmpty ? '?' : m.name.characters.first,
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 6),
        Text(tr('함께 ${members.length}명', '${members.length} together'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: c.ink2)),
      ]),
    );
  }

  /// 사람마다 다른, 차분한 색(계정 id로 고정)
  static Color _tone(String id, bool dark) {
    const tones = [Color(0xFF5E7CE2), Color(0xFFE0795F), Color(0xFF4FA98A), Color(0xFFB07BD8), Color(0xFFD4A23F), Color(0xFF5AA7C7)];
    final h = id.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0x7fffffff);
    return tones[h % tones.length];
  }
}

import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import 'liquid_glass.dart';
import 'look.dart';
import 'motion.dart';

/// 한 번 더 묻는 유리 팝업(되돌릴 수 없는 일 앞에서). 확인하면 true.
/// [destructive]면 확인 단추가 빨간 글자.
Future<bool> showGlassConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirm,
  bool destructive = true,
}) async {
  final ok = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black.withValues(alpha: .18),
    transitionDuration: Motion.duration(const Duration(milliseconds: 320)),
    transitionBuilder: (c, a, _, child) => Motion.transition(a, child, () {
      final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(opacity: t, child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(t), child: child));
    }),
    pageBuilder: (c, _, __) => Center(
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          width: 290,
          child: LiquidGlassContainer(
            radius: 26,
            dark: false,
            tintOpacity: .82,
            reactive: false,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: TripLook.ink)),
              if (message != null) ...[
                const SizedBox(height: 6),
                Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.4, color: TripLook.ink2)),
              ],
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: _Btn(label: tr('취소', 'Cancel'), color: TripLook.ink, onTap: () => Navigator.pop(c, false))),
                const SizedBox(width: 8),
                Expanded(
                  child: _Btn(label: confirm, color: destructive ? const Color(0xFFFF3B30) : TripLook.ink, bold: true, onTap: () => Navigator.pop(c, true)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    ),
  );
  return ok ?? false;
}

class _Btn extends StatelessWidget {
  const _Btn({required this.label, required this.color, required this.onTap, this.bold = false});
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool bold;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(22)),
            child: Text(label, style: TextStyle(fontSize: 15.5, fontWeight: bold ? FontWeight.w600 : FontWeight.w500, color: color)),
          ),
        ),
      );
}

import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../widgets/glass.dart';

/// 계정·공유 화면이 함께 쓰는 유리 시트와 버튼(새 여행 시트와 같은 모양)
Future<T?> showGlassSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      // 키보드가 올라와 시트가 길어져도 상태 표시줄 아래에서 멈춘다
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .18),
      builder: (ctx) => _SheetFrame(child: builder(ctx)),
    );

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final pad = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, inset + pad + 18),
      child: Glass(
        radius: 28,
        opacity: c.dark ? .55 : .7,
        tint: c.glassTint,
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(child: child),
      ),
    );
  }
}

/// 시트 제목(작은 회색 글자) + 설명
class SheetHead extends StatelessWidget {
  const SheetHead(this.title, {super.key, this.body});
  final String title;
  final String? body;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink2)),
      if (body != null) ...[
        const SizedBox(height: 8),
        Text(body!, style: TextStyle(fontSize: 15, height: 1.45, color: c.ink)),
      ],
      const SizedBox(height: 14),
    ]);
  }
}

InputDecoration sheetField(BuildContext context, String hint) {
  final c = AppColors.of(context);
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: c.ink3),
    filled: true,
    fillColor: c.dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .7),
    isDense: true,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
  );
}

/// 알약 버튼. [busy]면 돌아가는 표시와 함께 눌리지 않는다.
class SheetButton extends StatelessWidget {
  const SheetButton({super.key, required this.label, required this.onTap, this.primary = false, this.busy = false, this.danger = false, this.leading});
  final String label;
  final VoidCallback? onTap;
  final bool primary, busy, danger;
  final Widget? leading;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = primary ? (c.dark ? const Color(0xFF111114) : Colors.white) : (danger ? const Color(0xFFFF3B30) : c.ink);
    return Semantics(
      button: true,
      enabled: onTap != null && !busy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: busy ? null : onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: onTap == null ? .45 : 1,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: primary ? (c.dark ? Colors.white : const Color(0xFF1D1D1F).withValues(alpha: .88)) : (c.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .06)),
              borderRadius: BorderRadius.circular(24),
            ),
            child: busy
                ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    if (leading != null) ...[leading!, const SizedBox(width: 8)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg))),
                  ]),
          ),
        ),
      ),
    );
  }
}

/// 큰 글씨 코드 칸(초대·여권 코드)
class CodeBox extends StatelessWidget {
  const CodeBox(this.code, {super.key});
  final String code;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(16)),
      child: SelectableText(code, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 6, color: c.ink, fontFeatures: const [FontFeature.tabularFigures()])),
    );
  }
}

void toast(BuildContext context, String msg) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

/// 서버 오류를 짧은 문장으로
String friendlyError(Object e) {
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('ClientException') || s.contains('Failed host lookup')) return tr('인터넷에 연결되지 않았어요', 'You’re offline');
  final m = RegExp(r'message: ([^,)]+)').firstMatch(s);
  final out = m?.group(1) ?? s.replaceFirst(RegExp(r'^\w+(Exception|Error): ?'), '');
  return out.length > 100 ? '${out.substring(0, 100)}…' : out;
}

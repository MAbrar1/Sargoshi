// @summary Token-driven QR painter shared by contact links and invite cards.
// SG:ACC-02 — QR code for adding a contact.
// SG:ACC-14 — rotating contact link QR.
// SG:GRW-03 — invite card QR with deferred deep link.
// SG:SCR-009 SG:SCR-016
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../core/theme/sg_theme.dart';

class SgQrCode extends StatelessWidget {
  const SgQrCode({
    super.key,
    required this.payload,
    this.size = 168,
    this.background,
    this.foreground,
  });

  final String payload;
  final double size;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    final bg = background ?? sg.bg;
    final fg = foreground ?? sg.text;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SgQrPainter(payload: payload, moduleColor: fg, background: bg),
      ),
    );
  }
}

class _SgQrPainter extends CustomPainter {
  const _SgQrPainter({
    required this.payload,
    required this.moduleColor,
    required this.background,
  });

  final String payload;
  final Color moduleColor;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final code = QrCode(
      payload: QrPayload.fromString(payload),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    );
    final image = QrImage(code);
    final modules = image.moduleCount;
    const quiet = 2;
    final total = modules + quiet * 2;
    final cell = size.shortestSide / total;
    final paint = Paint()..color = moduleColor;
    for (var row = 0; row < modules; row++) {
      for (var col = 0; col < modules; col++) {
        if (image.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(
              (col + quiet) * cell,
              (row + quiet) * cell,
              cell + 0.2,
              cell + 0.2,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SgQrPainter oldDelegate) =>
      oldDelegate.payload != payload ||
      oldDelegate.moduleColor != moduleColor ||
      oldDelegate.background != background;
}

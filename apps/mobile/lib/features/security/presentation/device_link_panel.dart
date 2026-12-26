// @summary Pending device-link panel shared by recovery-key and passkey sign-in: shows the match code, check approval action and one-time code fallback.
// SG:ACC-12 — match code comparison and waiting state for new-device approval.
// SG:ACC-03 — QR payload shown by the new device for the trusted device to scan.
// SG:ACC-13 — recovery-key sign-in completes through device linking.
// SG:ACC-07 — passkey sign-in completes through device linking.
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_bidi_text.dart';
import 'device_approval_sheet.dart';

class SgDeviceLinkPanel extends StatelessWidget {
  const SgDeviceLinkPanel({
    super.key,
    required this.matchCode,
    this.approvalId,
    this.expiresAtMs,
    this.nowMs,
    this.busy = false,
    this.onCheck,
    this.onCodeFallback,
  });

  final String matchCode;
  final String? approvalId;
  final int? expiresAtMs;
  final int? nowMs;
  final bool busy;
  final VoidCallback? onCheck;
  final VoidCallback? onCodeFallback;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    return Column(
      key: const Key('sg-link-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (approvalId != null) ...<Widget>[
          Center(
            child: Container(
              key: const Key('sg-link-qr'),
              width: 168,
              height: 168,
              padding: EdgeInsets.all(SgTokens.space[2]),
              color: sg.bg,
              child: CustomPaint(
                painter: _SgDeviceLinkQrPainter(
                  payload: sgDeviceLinkQrPayload(approvalId!),
                  moduleColor: sg.text,
                  background: sg.bg,
                ),
              ),
            ),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            l10n.devicesLinkQrHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (expiresAtMs != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-link-countdown'),
            level: SgAlertLevel.info,
            title: l10n.linkCountdownTitle,
            message: l10n.linkCountdownBody(
              _remainingLabel(expiresAtMs!, nowMs ?? DateTime.now().millisecondsSinceEpoch),
            ),
            tall: true,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        SgAlertCard(
          key: const Key('sg-link-waiting'),
          level: SgAlertLevel.info,
          title: l10n.linkWaitingTitle,
          message: l10n.linkWaitingBody(matchCode),
          tall: true,
        ),
        SizedBox(height: SgTokens.space[3]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            if (onCheck != null)
              SgTonalButton(
                key: const Key('sg-link-check'),
                label: l10n.linkCheckAction,
                icon: 'seal-check',
                loading: busy,
                onPressed: busy ? null : onCheck,
              ),
            if (onCodeFallback != null)
              SgTonalButton(
                key: const Key('sg-link-code-fallback'),
                label: l10n.linkCodeFallback,
                icon: 'chat-circle-dots',
                onPressed: onCodeFallback,
              ),
          ],
        ),
      ],
    );
  }
}


String _remainingLabel(int expiresAtMs, int nowMs) {
  final remaining = expiresAtMs - nowMs;
  if (remaining <= 0) return '0m';
  final totalMinutes = remaining ~/ 60000;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  return '${hours}h ${minutes}m';
}

class _SgDeviceLinkQrPainter extends CustomPainter {
  const _SgDeviceLinkQrPainter({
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
  bool shouldRepaint(covariant _SgDeviceLinkQrPainter oldDelegate) =>
      oldDelegate.payload != payload ||
      oldDelegate.moduleColor != moduleColor ||
      oldDelegate.background != background;
}

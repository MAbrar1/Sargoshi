// @summary Status chip CMP-34: inline and picker variants, height 28, radius 999, emoji plus text and end-time ring with tokens and RTL.
// SG:CMP-34 — status chip used by the home shell, status picker and profile screens.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_pressable.dart';

enum SgStatusChipVariant { inline, picker }

class SgStatusChip extends StatelessWidget {
  const SgStatusChip({
    super.key,
    required this.text,
    this.emoji = '',
    this.endAtMs,
    this.setAtMs,
    this.nowMs,
    this.variant = SgStatusChipVariant.inline,
    this.onTap,
    this.semanticLabel,
  });

  final String text;
  final String emoji;
  final int? endAtMs;
  final int? setAtMs;
  final int? nowMs;
  final SgStatusChipVariant variant;
  final VoidCallback? onTap;
  final String? semanticLabel;

  double? get _remainingFraction {
    final end = endAtMs;
    final start = setAtMs;
    final now = nowMs;
    if (end == null || start == null || now == null) return null;
    final window = end - start;
    if (window <= 0) return end > now ? 1 : 0;
    final remaining = (end - now) / window;
    return remaining.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(SgTokens.radius['chip']!);
    final placeholder = variant == SgStatusChipVariant.picker && text.isEmpty;
    final label = placeholder
        ? (semanticLabel ?? text)
        : (semanticLabel ?? '$emoji $text'.trim());
    final chip = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: SgTokens.space[5] + SgTokens.space[0],
      ),
      child: DecoratedBox(
        key: const ValueKey('sg-status-chip-surface'),
        decoration: BoxDecoration(
          color: theme.s2,
          borderRadius: radius,
          border: Border.all(
            color: theme.line,
            width: SgTokens.component.controlBorderWidth,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[2],
            vertical: SgTokens.space[1] / 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (emoji.isNotEmpty) ...<Widget>[
                ExcludeSemantics(
                  child: Text(
                    emoji,
                    style: textTheme.labelMedium?.copyWith(height: 1.2),
                  ),
                ),
                SizedBox(width: SgTokens.space[1]),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: SgBidiText(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: placeholder ? theme.text2 : theme.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_remainingFraction != null) ...<Widget>[
                SizedBox(width: SgTokens.space[1]),
                ExcludeSemantics(
                  child: CustomPaint(
                    key: const ValueKey('sg-status-chip-ring'),
                    size: const Size.square(12),
                    painter: _SgStatusRingPainter(
                      fraction: _remainingFraction!,
                      track: theme.line,
                      fill: theme.accentFill,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    final content = onTap == null
        ? Semantics(
            label: label,
            container: true,
            child: chip,
          )
        : SgPressable(
            onTap: onTap,
            semanticLabel: label,
            borderRadius: radius,
            builder: (context, state) {
              final pressed = state == SgPressableState.pressed;
              final focused = state == SgPressableState.focused;
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: focused
                      ? Border.all(
                          color: theme.accentInk,
                          width: SgTokens.component.focusRingWidth,
                        )
                      : null,
                ),
                child: Opacity(
                  opacity: pressed ? 0.85 : 1,
                  child: chip,
                ),
              );
            },
          );
    return content;
  }
}

class _SgStatusRingPainter extends CustomPainter {
  const _SgStatusRingPainter({
    required this.fraction,
    required this.track,
    required this.fill,
  });

  final double fraction;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - 2) / 2;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final fillPaint = Paint()
      ..color = fill
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);
    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * fraction,
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SgStatusRingPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.track != track ||
        oldDelegate.fill != fill;
  }
}

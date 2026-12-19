// @summary Indicator components CMP-28 to CMP-32: PIN pad, stat ring, determinate progress, skeleton shapes and empty state.
// SG:CMP-28 — PIN pad: 3 by 4 custom in-app keys, 52 dp keys with 12 dp gaps, optional scrambled layout, no digit-leaking feedback.
// SG:CMP-29 — stat ring: storage and readiness ring, 80 to 92 dp with 9 to 10 dp stroke, colour plus number plus word.
// SG:CMP-30 — progress: linear, ring and segmented determinate indicators, 4 to 10 dp thick, known durations only.
// SG:CMP-31 — skeleton: list row, grid cell and card shapes that match the final layout, delayed 400 ms and never a blocking spinner.
// SG:CMP-32 — empty state: chat, vault and backup, 64 to 96 dp duotone icon, one teaching line and one action.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_buttons.dart';
import 'sg_icon.dart';
import 'sg_identity.dart';
import 'sg_pressable.dart';

class SgPinPad extends StatefulWidget {
  const SgPinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.backspaceLabel,
    this.scramble = false,
    this.onBiometric,
    this.biometricLabel,
    this.semanticLabel,
  }) : assert(
         onBiometric == null || biometricLabel != null,
         'A biometric key needs a label',
       );

  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final String backspaceLabel;
  final bool scramble;
  final VoidCallback? onBiometric;
  final String? biometricLabel;
  final String? semanticLabel;

  @override
  State<SgPinPad> createState() => _SgPinPadState();
}

class _SgPinPadState extends State<SgPinPad> {
  late List<int> _digits;

  @override
  void initState() {
    super.initState();
    _digits = _buildDigits();
  }

  @override
  void didUpdateWidget(covariant SgPinPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scramble != widget.scramble) {
      _digits = _buildDigits();
    }
  }

  List<int> _buildDigits() {
    final digits = <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 0];
    if (widget.scramble) digits.shuffle(math.Random());
    return digits;
  }

  Widget _key({
    required Widget child,
    required String semanticLabel,
    required VoidCallback onTap,
    String? keyName,
  }) {
    final theme = SgTheme.of(context);
    return SizedBox.square(
      dimension: SgTokens.component.pinKey,
      child: SgPressable(
        key: keyName == null ? null : ValueKey(keyName),
        onTap: onTap,
        semanticLabel: semanticLabel,
        enableFeedback: false,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        builder: (context, state) {
          final pressed = state == SgPressableState.pressed;
          final focused = state == SgPressableState.focused;
          return DecoratedBox(
            key: const ValueKey('sg-pin-key-surface'),
            decoration: BoxDecoration(
              color: pressed ? theme.s3 : theme.s2,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: focused
                  ? Border.all(
                      color: theme.accentFill,
                      width: SgTokens.component.focusRingWidth,
                    )
                  : null,
            ),
            child: Center(child: child),
          );
        },
      ),
    );
  }

  Widget _slot(int index) {
    final theme = SgTheme.of(context);
    final digitIndex = index < 9 ? index : (index == 10 ? 9 : -1);
    if (digitIndex >= 0) {
      final digit = _digits[digitIndex];
      return _key(
        keyName: 'sg-pin-key-$digit',
        semanticLabel: '$digit',
        onTap: () => widget.onDigit(digit),
        child: SgBidiText(
          '$digit',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: theme.text, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      );
    }
    if (index == 9) {
      if (widget.onBiometric == null) {
        return SizedBox.square(dimension: SgTokens.component.pinKey);
      }
      return _key(
        keyName: 'sg-pin-biometric',
        semanticLabel: widget.biometricLabel!,
        onTap: widget.onBiometric!,
        child: SgIcon(
          'fingerprint',
          size: SgTokens.space[5],
          color: theme.text,
        ),
      );
    }
    return _key(
      keyName: 'sg-pin-backspace',
      semanticLabel: widget.backspaceLabel,
      onTap: widget.onBackspace,
      child: SgIcon(
        'arrow-bend-up-left',
        size: SgTokens.space[5],
        color: theme.text2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gap = SgTokens.component.pinGap;
    final key = SgTokens.component.pinKey;
    final pad = SizedBox(
      key: const ValueKey('sg-pin-pad'),
      width: key * 3 + gap * 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 4; row++) ...[
            if (row > 0) SizedBox(height: gap),
            Row(
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) SizedBox(width: gap),
                  _slot(row * 3 + col),
                ],
              ],
            ),
          ],
        ],
      ),
    );
    final semantics = widget.semanticLabel;
    if (semantics == null) return pad;
    return Semantics(label: semantics, container: true, child: pad);
  }
}

class SgStatRing extends StatelessWidget {
  const SgStatRing({
    super.key,
    required this.value,
    required this.label,
    required this.valueLabel,
    this.size,
    this.strokeWidth,
    this.color,
    this.semanticLabel,
  }) : assert(value >= 0 && value <= 1, 'Stat ring value must be 0 to 1');

  final double value;
  final String label;
  final String valueLabel;
  final double? size;
  final double? strokeWidth;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final resolvedSize = size ?? SgTokens.component.statRingLarge;
    final resolvedStroke = strokeWidth ?? SgTokens.component.statRingStrokeMax;
    assert(
      resolvedSize >= SgTokens.component.statRingSmall &&
          resolvedSize <= SgTokens.component.statRingLarge,
      'Stat ring size must be 80 to 92',
    );
    assert(
      resolvedStroke >= SgTokens.component.statRingStrokeMin &&
          resolvedStroke <= SgTokens.component.statRingStrokeMax,
      'Stat ring stroke must be 9 to 10',
    );
    final ringColor =
        color ??
        (value >= 0.5
            ? theme.success
            : value >= 0.25
            ? theme.warning
            : theme.danger);
    final textScaler = MediaQuery.textScalerOf(context);
    final numberStyle = textTheme.titleMedium?.copyWith(
      color: theme.text,
      fontWeight: FontWeight.w700,
    );
    final wordStyle = textTheme.bodySmall?.copyWith(color: theme.text2);
    final numberLine = textScaler.scale(
      (numberStyle?.fontSize ?? 0) * (numberStyle?.height ?? 1.2),
    );
    final wordLine = textScaler.scale(
      (wordStyle?.fontSize ?? 0) * (wordStyle?.height ?? 1.2),
    );
    final innerNeeded = numberLine + wordLine * 2 + SgTokens.space[0] / 2;
    final innerSize = resolvedSize - resolvedStroke;
    final drawnSize = innerNeeded > innerSize
        ? innerNeeded + resolvedStroke
        : resolvedSize;
    final combinedLabel = semanticLabel ?? '$valueLabel $label';
    return Semantics(
      label: combinedLabel,
      container: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          key: const ValueKey('sg-stat-ring'),
          dimension: drawnSize,
          child: CustomPaint(
            painter: _SgRingPainter(
              value: value,
              color: ringColor,
              trackColor: theme.s3,
              strokeWidth: resolvedStroke,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SgBidiText(
                    valueLabel,
                    style: numberStyle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                  SgBidiText(
                    label,
                    style: wordStyle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SgRingPainter extends CustomPainter {
  const _SgRingPainter({
    required this.value,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double value;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * value.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _SgRingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

enum SgProgressVariant { linear, ring, segmented }

class SgProgress extends StatelessWidget {
  const SgProgress({
    super.key,
    required this.value,
    this.variant = SgProgressVariant.linear,
    this.thickness,
    this.segments = 4,
    this.semanticLabel,
  }) : assert(value >= 0 && value <= 1, 'Progress value must be 0 to 1'),
       assert(segments >= 2, 'Segmented progress needs at least two segments');

  final double value;
  final SgProgressVariant variant;
  final double? thickness;
  final int segments;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final resolvedThickness = thickness ?? SgTokens.component.progressThin;
    assert(
      resolvedThickness >= SgTokens.component.progressThin &&
          resolvedThickness <= SgTokens.component.progressThick,
      'Progress thickness must be 4 to 10',
    );
    final clamped = value.clamp(0.0, 1.0);
    late final Widget bar;
    switch (variant) {
      case SgProgressVariant.linear:
        bar = SizedBox(
          key: const ValueKey('sg-progress-linear'),
          height: resolvedThickness,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: theme.s3),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: clamped,
                    heightFactor: 1,
                    child: ColoredBox(color: theme.accentFill),
                  ),
                ),
              ],
            ),
          ),
        );
      case SgProgressVariant.ring:
        bar = SizedBox.square(
          key: const ValueKey('sg-progress-ring'),
          dimension: SgTokens.component.progressRingSize,
          child: CustomPaint(
            painter: _SgRingPainter(
              value: clamped,
              color: theme.accentFill,
              trackColor: theme.s3,
              strokeWidth: resolvedThickness,
            ),
          ),
        );
      case SgProgressVariant.segmented:
        final filled = clamped * segments;
        bar = SizedBox(
          key: const ValueKey('sg-progress-segmented'),
          height: resolvedThickness,
          child: Row(
            children: [
              for (var i = 0; i < segments; i++) ...[
                if (i > 0) SizedBox(width: SgTokens.space[0]),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['chip']!,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: theme.s3),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FractionallySizedBox(
                            widthFactor: (filled - i).clamp(0.0, 1.0),
                            heightFactor: 1,
                            child: ColoredBox(color: theme.accentFill),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
    }
    final semantics = semanticLabel;
    if (semantics == null) return bar;
    return Semantics(label: semantics, container: true, child: bar);
  }
}

enum SgSkeletonVariant { listRow, gridCell, card }

class SgSkeleton extends StatefulWidget {
  const SgSkeleton({
    super.key,
    this.variant = SgSkeletonVariant.listRow,
    this.animate = true,
  });

  final SgSkeletonVariant variant;
  final bool animate;

  @override
  State<SgSkeleton> createState() => _SgSkeletonState();
}

class _SgSkeletonState extends State<SgSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SgTokens.motion.emphasis,
      lowerBound: 0.55,
      upperBound: 0.9,
      value: 0.55,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.animate && !MediaQuery.disableAnimationsOf(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0.55;
    }
  }

  @override
  void didUpdateWidget(covariant SgSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      if (widget.animate && !MediaQuery.disableAnimationsOf(context)) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.value = 0.55;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bar(
    BuildContext context, {
    required double height,
    double? widthFactor,
  }) {
    final bar = SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SgTheme.of(context).s2,
          borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        ),
      ),
    );
    if (widthFactor == null) return bar;
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: bar,
    );
  }

  Widget _shape(BuildContext context) {
    switch (widget.variant) {
      case SgSkeletonVariant.listRow:
        return ConstrainedBox(
          key: const ValueKey('sg-skeleton-list-row'),
          constraints: BoxConstraints(
            minHeight: SgTokens.component.skeletonListRowHeight,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: SgTokens.space[3],
              vertical: SgTokens.space[0],
            ),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: SgTokens.component.skeletonCircle,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: SgTheme.of(context).s2,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                SizedBox(width: SgTokens.space[2]),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bar(
                        context,
                        height: SgTokens.component.skeletonLineHeight,
                        widthFactor: 0.72,
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      _bar(
                        context,
                        height: SgTokens.component.skeletonLineHeight,
                        widthFactor: 0.46,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case SgSkeletonVariant.gridCell:
        return AspectRatio(
          key: const ValueKey('sg-skeleton-grid-cell'),
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SgTheme.of(context).s2,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
          ),
        );
      case SgSkeletonVariant.card:
        return ConstrainedBox(
          key: const ValueKey('sg-skeleton-card'),
          constraints: BoxConstraints(
            minHeight: SgTokens.component.skeletonCardHeight,
          ),
          child: SgCard(
            variant: SgCardVariant.outlined,
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(
                  context,
                  height: SgTokens.component.skeletonLineHeight,
                  widthFactor: 0.64,
                ),
                SizedBox(height: SgTokens.space[1]),
                _bar(
                  context,
                  height: SgTokens.component.skeletonLineHeight,
                  widthFactor: 0.86,
                ),
              ],
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shape = _shape(context);
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      return shape;
    }
    return FadeTransition(opacity: _controller, child: shape);
  }
}

class SgDelayedSkeleton extends StatefulWidget {
  const SgDelayedSkeleton({super.key, required this.child, this.delay});

  final Widget child;
  final Duration? delay;

  @override
  State<SgDelayedSkeleton> createState() => _SgDelayedSkeletonState();
}

class _SgDelayedSkeletonState extends State<SgDelayedSkeleton> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    final delay =
        widget.delay ??
        Duration(milliseconds: SgTokens.component.skeletonDelayMs.round());
    if (delay <= Duration.zero) {
      _visible = true;
      return;
    }
    _timer?.cancel();
    _timer = Timer(delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void didUpdateWidget(covariant SgDelayedSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.delay != widget.delay) {
      _timer?.cancel();
      _visible = false;
      _start();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _visible ? widget.child : const SizedBox.shrink();
  }
}

enum SgEmptyStateVariant { chat, vault, backup }

class SgEmptyState extends StatelessWidget {
  const SgEmptyState({
    super.key,
    this.variant = SgEmptyStateVariant.chat,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.iconSize,
    this.semanticLabel,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An empty state action needs a label and a callback',
       );

  final SgEmptyStateVariant variant;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? icon;
  final double? iconSize;
  final String? semanticLabel;

  String get _icon => switch (variant) {
    SgEmptyStateVariant.chat => 'chat-circle-dots',
    SgEmptyStateVariant.vault => 'lock-key',
    SgEmptyStateVariant.backup => 'cloud-arrow-up',
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final resolvedSize = iconSize ?? SgTokens.component.emptyIconDefault;
    assert(
      resolvedSize >= SgTokens.component.emptyIconMin &&
          resolvedSize <= SgTokens.component.emptyIconMax,
      'Empty state icon must be 64 to 96 dp',
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SgIcon(
          icon ?? _icon,
          size: resolvedSize,
          color: theme.accentFill,
          style: SgIconStyle.duotone,
        ),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          title,
          style: textTheme.titleMedium?.copyWith(
            color: theme.text,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
          direction: Directionality.of(context),
        ),
        if (message != null && message!.isNotEmpty) ...[
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            message!,
            style: textTheme.bodySmall?.copyWith(color: theme.text2),
            textAlign: TextAlign.center,
            direction: Directionality.of(context),
          ),
        ],
        if (actionLabel != null) ...[
          SizedBox(height: SgTokens.space[4]),
          SgPrimaryButton(
            key: const ValueKey('sg-empty-action'),
            label: actionLabel!,
            onPressed: onAction,
          ),
        ],
      ],
    );
    final semantics = semanticLabel;
    if (semantics == null) return content;
    return Semantics(label: semantics, container: true, child: content);
  }
}

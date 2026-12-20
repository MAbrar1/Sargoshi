// @summary Inputs CMP-08 to CMP-11: text fields, toggle, slider, and checkbox and radio with states, 48 dp targets and RTL support.
// SG:CMP-08 — text field: filled, search, PIN and passphrase, height 56 or 44 for search, radius 14, helper and error line with icon.
// SG:CMP-09 — toggle: default and Vault, 46 by 26 track with 20 thumb, always paired with a one-line explanation.
// SG:CMP-10 — slider: continuous and stepped, track 4, thumb 20, value shown.
// SG:CMP-11 — checkbox and radio: 24 box with a 48 dp target.
import 'package:material_ui/material_ui.dart';

import '../core/l10n/sg_numbers.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_buttons.dart';
import 'sg_icon.dart';
import 'sg_pressable.dart';

enum SgTextFieldVariant { filled, search, pin, passphrase }

class SgTextField extends StatefulWidget {
  const SgTextField({
    super.key,
    this.variant = SgTextFieldVariant.filled,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.obscureText,
    this.maxLength,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.semanticLabel,
    this.visibilityToggleLabel,
  });

  final SgTextFieldVariant variant;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? prefixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool? obscureText;
  final int? maxLength;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? semanticLabel;
  final String? visibilityToggleLabel;

  @override
  State<SgTextField> createState() => _SgTextFieldState();
}

class _SgTextFieldState extends State<SgTextField> {
  late final TextEditingController _internalController =
      TextEditingController();
  late final FocusNode _focusNode;
  late bool _obscure;

  TextEditingController get _controller =>
      widget.controller ?? _internalController;

  bool get _isObscuringVariant =>
      widget.variant == SgTextFieldVariant.pin ||
      widget.variant == SgTextFieldVariant.passphrase;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _obscure = widget.obscureText ?? _isObscuringVariant;
  }

  @override
  void didUpdateWidget(covariant SgTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variant != widget.variant ||
        oldWidget.obscureText != widget.obscureText) {
      _obscure = widget.obscureText ?? _isObscuringVariant;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _internalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final themeData = Theme.of(context);
    final isSearch = widget.variant == SgTextFieldVariant.search;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final radius = BorderRadius.circular(SgTokens.radius['button']!);
    final bodyStyle = themeData.textTheme.bodyMedium?.copyWith(
      color: widget.enabled ? theme.text : theme.text2,
    );
    final captionStyle = themeData.textTheme.bodySmall?.copyWith(
      color: theme.text2,
    );
    final textScaler = MediaQuery.textScalerOf(context);
    final bodyLine = (bodyStyle?.fontSize ?? 0) * (bodyStyle?.height ?? 1.2);
    final lineCount =
        widget.variant == SgTextFieldVariant.pin ||
            widget.variant == SgTextFieldVariant.passphrase
        ? 1
        : (widget.maxLines < 1 ? 1 : widget.maxLines);
    final verticalPadding = SgTokens.space[1] * 2;
    final scaledContentHeight =
        textScaler.scale(bodyLine * lineCount) + verticalPadding;
    final baseHeight = isSearch
        ? SgTokens.component.textFieldSearchHeight
        : SgTokens.target.comfortable;
    final fieldHeight = scaledContentHeight > baseHeight
        ? scaledContentHeight
        : baseHeight;
    final targetHeight = fieldHeight > SgTokens.target.min
        ? fieldHeight
        : SgTokens.target.min;
    final iconColor = widget.enabled ? theme.text2 : theme.outline;
    final borderSide = BorderSide(
      color: hasError ? theme.danger : theme.line,
      width: hasError
          ? SgTokens.component.controlStrongBorderWidth
          : SgTokens.component.controlBorderWidth,
    );
    final prefix = isSearch
        ? (widget.prefixIcon ?? 'magnifying-glass')
        : widget.prefixIcon;
    final suffix = widget.variant == SgTextFieldVariant.passphrase
        ? SgIconButton(
            icon: 'eye-slash',
            semanticLabel:
                widget.visibilityToggleLabel ??
                widget.semanticLabel ??
                widget.hintText ??
                '',
            onPressed: widget.enabled
                ? () => setState(() => _obscure = !_obscure)
                : null,
            enabled: widget.enabled,
          )
        : null;
    final fieldBox = SizedBox(
      key: const ValueKey('sg-text-field-box'),
      height: fieldHeight,
      child: TextField(
        key: const ValueKey('sg-text-field-input'),
        controller: _controller,
        focusNode: _focusNode,
        enabled: widget.enabled,
        obscureText: _isObscuringVariant
            ? _obscure
            : (widget.obscureText ?? false),
        keyboardType: widget.variant == SgTextFieldVariant.pin
            ? TextInputType.number
            : widget.keyboardType,
        textInputAction: widget.textInputAction,
        maxLength: widget.maxLength,
        maxLines:
            widget.variant == SgTextFieldVariant.pin ||
                widget.variant == SgTextFieldVariant.passphrase
            ? 1
            : widget.maxLines,
        buildCounter: (
          _, {
          required currentLength,
          required isFocused,
          maxLength,
        }) => null,
        style: bodyStyle,
        cursorColor: theme.accentFill,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: widget.variant == SgTextFieldVariant.filled
              ? theme.s2
              : theme.s1,
          hintText: widget.hintText,
          hintStyle: bodyStyle?.copyWith(color: theme.text2),
          contentPadding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[3],
            vertical: SgTokens.space[1],
          ),
          prefixIcon: prefix == null
              ? null
              : Padding(
                  padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
                  child: SgIcon(
                    prefix,
                    size: SgTokens.space[5],
                    color: iconColor,
                  ),
                ),
          prefixIconConstraints: BoxConstraints(
            minWidth: SgTokens.target.min,
            minHeight: fieldHeight,
          ),
          suffixIcon: suffix,
          suffixIconConstraints: BoxConstraints(
            minWidth: SgTokens.target.min,
            minHeight: SgTokens.target.min,
          ),
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: borderSide,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: borderSide,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(
              color: hasError ? theme.danger : theme.accentFill,
              width: SgTokens.component.focusRingWidth,
            ),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: theme.line),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(
              color: theme.danger,
              width: SgTokens.component.controlStrongBorderWidth,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(
              color: theme.danger,
              width: SgTokens.component.focusRingWidth,
            ),
          ),
        ),
      ),
    );
    final field = SizedBox(
      key: const ValueKey('sg-text-field-target'),
      height: targetHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _focusNode.requestFocus : null,
        child: Center(child: fieldBox),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.semanticLabel == null)
          field
        else
          Semantics(label: widget.semanticLabel, textField: true, child: field),
        if (hasError)
          Padding(
            padding: EdgeInsets.only(top: SgTokens.space[1]),
            child: Row(
              key: const ValueKey('sg-text-field-error'),
              children: [
                SgIcon(
                  'shield-warning',
                  size: SgTokens.space[3] + SgTokens.space[0],
                  color: theme.danger,
                ),
                SizedBox(width: SgTokens.space[0]),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: captionStyle?.copyWith(color: theme.danger),
                  ),
                ),
              ],
            ),
          )
        else if (widget.helperText != null && widget.helperText!.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: SgTokens.space[1]),
            child: Text(widget.helperText!, style: captionStyle),
          ),
      ],
    );
  }
}

enum SgToggleVariant { standard, vault }

class SgToggle extends StatelessWidget {
  const SgToggle({
    super.key,
    required this.value,
    required this.onChanged,
    required this.explanation,
    this.variant = SgToggleVariant.standard,
    this.enabled = true,
    this.semanticLabel,
  }) : assert(explanation != '', 'A toggle needs a one-line explanation');

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String explanation;
  final SgToggleVariant variant;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final isVault = variant == SgToggleVariant.vault;
    final activeColor = isVault ? theme.vault : theme.accentFill;
    final ringColor = isVault ? theme.vaultInk : theme.accentFill;
    final trackColor = value ? activeColor : theme.s3;
    final thumbColor = value ? theme.onVault : theme.text2;
    final explanationStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: theme.text2);
    return SgPressable(
      onTap: enabled && onChanged != null ? () => onChanged!(!value) : null,
      enabled: enabled && onChanged != null,
      semanticLabel: semanticLabel ?? explanation,
      semanticToggled: value,
      borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final focused = state == SgPressableState.focused;
        final fill = pressed
            ? Color.alphaBlend(
                theme.text.withValues(alpha: SgTokens.opacity.pressed),
                trackColor,
              )
            : trackColor;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              key: const ValueKey('sg-toggle-track'),
              width: SgTokens.component.toggleWidth,
              height: SgTokens.component.toggleHeight,
              child: DecoratedBox(
                key: focused ? const ValueKey('sg-focus-ring') : null,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
                  border: Border.all(
                    color: focused ? ringColor : theme.line,
                    width: focused
                        ? SgTokens.component.focusRingWidth
                        : SgTokens.component.controlBorderWidth,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(SgTokens.component.togglePadding),
                  child: AnimatedAlign(
                    duration: SgTokens.motion.micro,
                    curve: Curves.easeOut,
                    alignment: value
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      key: const ValueKey('sg-toggle-thumb'),
                      width: SgTokens.component.toggleThumb,
                      height: SgTokens.component.toggleThumb,
                      decoration: BoxDecoration(
                        color: thumbColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: SgTokens.space[2]),
            Flexible(
              child: SgBidiText(
                explanation,
                style: explanationStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                direction: Directionality.of(context),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum SgSliderVariant { continuous, stepped }

class SgSlider extends StatefulWidget {
  const SgSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.variant = SgSliderVariant.continuous,
    this.valueLabel,
    this.enabled = true,
    this.semanticLabel,
  }) : assert(min < max, 'Slider max must be greater than min'),
       assert(divisions == null || divisions > 0, 'Divisions must be positive'),
       assert(
         variant == SgSliderVariant.continuous || divisions != null,
         'A stepped slider needs divisions',
       );

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final SgSliderVariant variant;
  final String? valueLabel;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<SgSlider> createState() => _SgSliderState();
}

class _SgSliderState extends State<SgSlider> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focused == _focusNode.hasFocus) return;
    setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final valueStyle = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: theme.text, fontWeight: FontWeight.w600);
    final shown =
        widget.valueLabel ??
        SgNumbers.formatDecimal(
          widget.value,
          fractionDigits: widget.variant == SgSliderVariant.stepped ? 0 : 1,
        );
    final slider = SizedBox(
      height: SgTokens.target.min,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SliderTheme(
            data: SliderThemeData(
              trackHeight: SgTokens.component.sliderTrackHeight,
              activeTrackColor: theme.accentFill,
              inactiveTrackColor: theme.s3,
              thumbColor: theme.accentFill,
              overlayColor: theme.accentFill.withValues(
                alpha: SgTokens.opacity.sliderOverlay,
              ),
              disabledActiveTrackColor: theme.outline,
              disabledInactiveTrackColor: theme.line,
              disabledThumbColor: theme.outline,
              activeTickMarkColor: theme.onVault,
              inactiveTickMarkColor: theme.text2,
              thumbShape: RoundSliderThumbShape(
                enabledThumbRadius: SgTokens.component.sliderThumb / 2,
                disabledThumbRadius: SgTokens.component.sliderThumb / 2,
              ),
              overlayShape: RoundSliderOverlayShape(
                overlayRadius: SgTokens.component.sliderOverlay,
              ),
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: Slider(
              key: const ValueKey('sg-slider'),
              focusNode: _focusNode,
              value: widget.value.clamp(widget.min, widget.max),
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              onChanged: widget.enabled ? widget.onChanged : null,
              label: shown,
              semanticFormatterCallback: (_) => shown,
            ),
          ),
          if (_focused)
            Positioned(
              left: SgTokens.space[4],
              right: SgTokens.space[4],
              top: SgTokens.space[2],
              bottom: SgTokens.space[2],
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const ValueKey('sg-focus-ring'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['chip']!,
                    ),
                    border: Border.all(
                      color: theme.accentFill,
                      width: SgTokens.component.focusRingWidth,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    final row = Row(
      children: [
        Expanded(child: slider),
        SizedBox(width: SgTokens.space[1]),
        ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: SgTokens.space[8],
            maxWidth: SgTokens.space[9],
          ),
          child: SgBidiText(
            shown,
            style: valueStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    if (widget.semanticLabel == null) return row;
    return Semantics(label: widget.semanticLabel, container: true, child: row);
  }
}

class SgCheckbox extends StatelessWidget {
  const SgCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.enabled = true,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['field']! / 2);
    final labelStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: theme.text);
    final box = SizedBox(
      key: const ValueKey('sg-checkbox-box'),
      width: SgTokens.component.checkboxSize,
      height: SgTokens.component.checkboxSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: value ? theme.accentFill : Colors.transparent,
                borderRadius: radius,
                border: Border.all(
                  color: value ? theme.accentFill : theme.outline,
                  width: SgTokens.component.focusRingWidth,
                ),
              ),
            ),
          ),
          if (value)
            Positioned.fill(
              child: CustomPaint(
                painter: _SgCheckPainter(color: theme.onVault),
              ),
            ),
        ],
      ),
    );
    return SgPressable(
      onTap: enabled && onChanged != null ? () => onChanged!(!value) : null,
      enabled: enabled && onChanged != null,
      minWidth: label == null ? SgTokens.target.min : 0,
      semanticLabel: semanticLabel ?? label,
      semanticButton: false,
      semanticChecked: value,
      borderRadius: radius,
      builder: (context, state) {
        final focused = state == SgPressableState.focused;
        final pressed = state == SgPressableState.pressed;
        final content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                if (pressed)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.text.withValues(
                        alpha: SgTokens.opacity.pressed,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: SgTokens.target.min),
                  ),
                if (focused)
                  DecoratedBox(
                    key: const ValueKey('sg-focus-ring'),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: theme.accentFill,
                        width: SgTokens.component.focusRingWidth,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: SgTokens.target.min),
                  ),
                box,
              ],
            ),
            if (label != null) ...[
              SizedBox(width: SgTokens.space[2]),
              Flexible(
                child: SgBidiText(
                  label!,
                  style: labelStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  direction: Directionality.of(context),
                ),
              ),
            ],
          ],
        );
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: SgTokens.target.min),
          child: Center(child: content),
        );
      },
    );
  }
}

class SgRadio<T> extends StatelessWidget {
  const SgRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.enabled = true,
    this.semanticLabel,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String? label;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final checked = value == groupValue;
    final labelStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: theme.text);
    final dot = SizedBox(
      key: const ValueKey('sg-radio-dot'),
      width: SgTokens.component.checkboxSize,
      height: SgTokens.component.checkboxSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: checked ? theme.accentFill : theme.outline,
                  width: SgTokens.component.focusRingWidth,
                ),
              ),
            ),
          ),
          if (checked)
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.accentFill,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: SgTokens.space[2]),
            ),
        ],
      ),
    );
    return SgPressable(
      onTap: enabled && onChanged != null ? () => onChanged!(value) : null,
      enabled: enabled && onChanged != null,
      minWidth: label == null ? SgTokens.target.min : 0,
      semanticLabel: semanticLabel ?? label,
      semanticButton: false,
      semanticChecked: checked,
      inMutuallyExclusiveGroup: true,
      borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
      builder: (context, state) {
        final focused = state == SgPressableState.focused;
        final pressed = state == SgPressableState.pressed;
        final content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                if (pressed)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.text.withValues(
                        alpha: SgTokens.opacity.pressed,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: SgTokens.target.min),
                  ),
                if (focused)
                  DecoratedBox(
                    key: const ValueKey('sg-focus-ring'),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: theme.accentFill,
                        width: SgTokens.component.focusRingWidth,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: SgTokens.target.min),
                  ),
                dot,
              ],
            ),
            if (label != null) ...[
              SizedBox(width: SgTokens.space[2]),
              Flexible(
                child: SgBidiText(
                  label!,
                  style: labelStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  direction: Directionality.of(context),
                ),
              ),
            ],
          ],
        );
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: SgTokens.target.min),
          child: Center(child: content),
        );
      },
    );
  }
}

class _SgCheckPainter extends CustomPainter {
  const _SgCheckPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = SgTokens.component.checkStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.24, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.72)
      ..lineTo(size.width * 0.77, size.height * 0.29);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SgCheckPainter oldDelegate) =>
      oldDelegate.color != color;
}

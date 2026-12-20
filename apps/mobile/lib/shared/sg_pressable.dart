// @summary SgPressable: shared pressable surface for Sargoshi controls with pressed overlay, focus ring state, 38% disabled opacity, 48 dp target and semantics.
// SG:CMP-01 SG:CMP-02 SG:CMP-03 SG:CMP-04 SG:CMP-05 SG:CMP-06 SG:CMP-07 SG:CMP-08 SG:CMP-09 SG:CMP-10 SG:CMP-11
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';

enum SgPressableState { normal, pressed, focused, disabled }

class SgPressable extends StatefulWidget {
  const SgPressable({
    super.key,
    required this.builder,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.loading = false,
    this.minWidth = 0,
    this.minHeight = 48, // SgTokens.target.min
    this.semanticLabel,
    this.semanticButton = true,
    this.semanticSelected,
    this.semanticToggled,
    this.semanticChecked,
    this.inMutuallyExclusiveGroup,
    this.borderRadius,
    this.enableFeedback = true,
  });

  final Widget Function(BuildContext context, SgPressableState state) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool loading;
  final double minWidth;
  final double minHeight;
  final String? semanticLabel;
  final bool semanticButton;
  final bool? semanticSelected;
  final bool? semanticToggled;
  final bool? semanticChecked;
  final bool? inMutuallyExclusiveGroup;
  final BorderRadius? borderRadius;
  final bool enableFeedback;

  @override
  State<SgPressable> createState() => _SgPressableState();
}

class _SgPressableState extends State<SgPressable> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.enabled && widget.onTap != null;

  bool get _interactive => _enabled && !widget.loading;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _setFocused(bool value) {
    if (_focused == value) return;
    setState(() => _focused = value);
  }

  SgPressableState get _state {
    if (!_enabled) return SgPressableState.disabled;
    if (_pressed) return SgPressableState.pressed;
    if (_focused) return SgPressableState.focused;
    return SgPressableState.normal;
  }

  @override
  void didUpdateWidget(covariant SgPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled || widget.loading) {
      _pressed = false;
      _focused = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final inner = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: _interactive ? widget.onTap : null,
        onLongPress: _interactive ? widget.onLongPress : null,
        onHighlightChanged: _interactive ? _setPressed : null,
        onFocusChange: _interactive ? _setFocused : null,
        canRequestFocus: _interactive,
        enableFeedback: widget.enableFeedback,
        focusColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        borderRadius: widget.borderRadius,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minWidth,
            minHeight: widget.minHeight,
          ),
          child: widget.builder(context, _state),
        ),
      ),
    );
    final content = Semantics(
      button: widget.semanticButton ? true : null,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: _interactive ? widget.onTap : null,
      onLongPress: _interactive ? widget.onLongPress : null,
      selected: widget.semanticSelected,
      toggled: widget.semanticToggled,
      checked: widget.semanticChecked,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
      child: widget.semanticLabel == null
          ? inner
          : ExcludeSemantics(child: inner),
    );
    if (!_enabled) {
      return Opacity(opacity: SgTokens.opacity.disabled, child: content);
    }
    return content;
  }
}

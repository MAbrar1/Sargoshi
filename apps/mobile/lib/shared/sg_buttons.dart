// @summary Buttons CMP-01 to CMP-05: primary gradient and Vault buttons, tonal and danger outline buttons, ghost buttons, icon buttons and FABs with all states and RTL support.
// SG:CMP-01 — primary button: Dawn gradient or Vault indigo, height 48, radius 14, label style, loading and disabled states.
// SG:CMP-02 — tonal button: S2 fill or danger outline, height 48, secondary actions.
// SG:CMP-03 — ghost button: 1.5 dp Line border, cancel and learn-more actions.
// SG:CMP-04 — icon button: plain, filled and toggle variants, 48 dp target, 24 dp icon, fill weight when on.
// SG:CMP-05 — FAB: default, Vault and extended, 56 by 56, radius 18, one soft shadow, Compose and Add to Vault.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_icon.dart';
import 'sg_pressable.dart';

enum SgPrimaryButtonVariant { gradient, vault }

enum SgTonalButtonVariant { standard, danger }

enum SgIconButtonVariant { plain, filled, toggle }

enum SgFabVariant { standard, vault }

class SgPrimaryButton extends StatelessWidget {
  const SgPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SgPrimaryButtonVariant.gradient,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final SgPrimaryButtonVariant variant;
  final String? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['button']!);
    final gradient = LinearGradient(
      colors: variant == SgPrimaryButtonVariant.gradient
          ? SgTokens.brand.dawnGradient
          : SgTokens.brand.vaultGradient,
    );
    return _SgFillButton(
      label: label,
      icon: icon,
      loading: loading,
      onPressed: onPressed,
      foreground: theme.onVault,
      overlayColor: theme.onVault,
      focusRing: theme.accentInk,
      radius: radius,
      keyValue: 'sg-primary-surface',
      gradient: gradient,
    );
  }
}

class SgTonalButton extends StatelessWidget {
  const SgTonalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SgTonalButtonVariant.standard,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final SgTonalButtonVariant variant;
  final String? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final danger = variant == SgTonalButtonVariant.danger;
    final radius = BorderRadius.circular(SgTokens.radius['button']!);
    return _SgFillButton(
      label: label,
      icon: icon,
      loading: loading,
      onPressed: onPressed,
      foreground: danger ? theme.danger : theme.text,
      overlayColor: theme.text,
      focusRing: theme.accentFill,
      radius: radius,
      keyValue: 'sg-tonal-surface',
      fill: theme.s2,
      border: danger
          ? Border.all(
              color: theme.danger,
              width: SgTokens.component.controlStrongBorderWidth,
            )
          : null,
    );
  }
}

class SgGhostButton extends StatelessWidget {
  const SgGhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['button']!);
    return _SgFillButton(
      label: label,
      icon: icon,
      loading: loading,
      onPressed: onPressed,
      foreground: theme.text,
      overlayColor: theme.text,
      focusRing: theme.accentFill,
      radius: radius,
      keyValue: 'sg-ghost-surface',
      border: Border.all(
        color: theme.line,
        width: SgTokens.component.controlStrongBorderWidth,
      ),
    );
  }
}

class _SgFillButton extends StatelessWidget {
  const _SgFillButton({
    required this.label,
    required this.onPressed,
    required this.foreground,
    required this.overlayColor,
    required this.focusRing,
    required this.radius,
    required this.keyValue,
    this.icon,
    this.loading = false,
    this.gradient,
    this.fill,
    this.border,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color foreground;
  final Color overlayColor;
  final Color focusRing;
  final BorderRadius radius;
  final String keyValue;
  final String? icon;
  final bool loading;
  final Gradient? gradient;
  final Color? fill;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: foreground, fontWeight: FontWeight.w600);
    return SgPressable(
      onTap: onPressed,
      loading: loading,
      semanticLabel: label,
      borderRadius: radius,
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final focused = state == SgPressableState.focused;
        return DecoratedBox(
          key: ValueKey(keyValue),
          decoration: BoxDecoration(
            color: fill,
            gradient: gradient,
            border: border,
            borderRadius: radius,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: SizedBox(
              height: SgTokens.target.min,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (pressed)
                    Positioned.fill(
                      child: ColoredBox(
                        color: overlayColor.withValues(
                          alpha: SgTokens.opacity.pressed,
                        ),
                      ),
                    ),
                  if (focused)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          key: const ValueKey('sg-focus-ring'),
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            border: Border.all(
                              color: focusRing,
                              width: SgTokens.component.focusRingWidth,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: SgTokens.space[5],
                    ),
                    child: _SgButtonContent(
                      label: label,
                      labelStyle: labelStyle,
                      icon: icon,
                      loading: loading,
                      foreground: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SgButtonContent extends StatelessWidget {
  const _SgButtonContent({
    required this.label,
    required this.labelStyle,
    required this.icon,
    required this.loading,
    required this.foreground,
  });

  final String label;
  final TextStyle? labelStyle;
  final String? icon;
  final bool loading;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final leading = loading
        ? SizedBox.square(
            key: const ValueKey('sg-button-loading'),
            dimension: SgTokens.component.buttonLoadingSize,
            child: CircularProgressIndicator(
              strokeWidth: SgTokens.component.loadingStroke,
              color: foreground,
            ),
          )
        : icon == null
        ? null
        : SgIcon(icon!, size: SgTokens.space[4], color: foreground);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[leading, SizedBox(width: SgTokens.space[1])],
        Flexible(
          child: SgBidiText(
            label,
            style: labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            direction: Directionality.of(context),
          ),
        ),
      ],
    );
  }
}

class SgIconButton extends StatelessWidget {
  const SgIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.variant = SgIconButtonVariant.plain,
    this.selected = false,
    this.enabled = true,
    this.loading = false,
  });

  final String icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final SgIconButtonVariant variant;
  final bool selected;
  final bool enabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final isToggle = variant == SgIconButtonVariant.toggle;
    final isFilled =
        variant == SgIconButtonVariant.filled || (isToggle && selected);
    final fill = variant == SgIconButtonVariant.toggle && selected
        ? theme.accentFill
        : theme.s2;
    final iconColor = isToggle && selected ? theme.onVault : theme.text;
    final overlayColor = isToggle && selected ? theme.onVault : theme.text;
    return SgPressable(
      onTap: onPressed,
      enabled: enabled,
      loading: loading,
      minWidth: SgTokens.target.min,
      minHeight: SgTokens.target.min,
      semanticLabel: semanticLabel,
      semanticSelected: isToggle ? selected : null,
      borderRadius: BorderRadius.circular(SgTokens.target.min),
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final focused = state == SgPressableState.focused;
        return SizedBox.square(
          dimension: SgTokens.target.min,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isFilled)
                Positioned.fill(
                  child: DecoratedBox(
                    key: const ValueKey('sg-icon-button-surface'),
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              if (pressed)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: overlayColor.withValues(
                          alpha: SgTokens.opacity.pressed,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              if (focused)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      key: const ValueKey('sg-focus-ring'),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.accentFill,
                          width: SgTokens.component.focusRingWidth,
                        ),
                      ),
                    ),
                  ),
                ),
              if (loading)
                SizedBox.square(
                  key: const ValueKey('sg-button-loading'),
                  dimension: SgTokens.component.buttonLoadingSize,
                  child: CircularProgressIndicator(
                    strokeWidth: SgTokens.component.loadingStroke,
                    color: iconColor,
                  ),
                )
              else
                SgIcon(
                  icon,
                  size: SgTokens.space[5],
                  color: iconColor,
                  active: isToggle && selected,
                ),
            ],
          ),
        );
      },
    );
  }
}

class SgFab extends StatelessWidget {
  const SgFab({
    super.key,
    this.icon = 'pencil-simple',
    this.label,
    this.onPressed,
    this.variant = SgFabVariant.standard,
    this.semanticLabel,
    this.loading = false,
  });

  final String icon;
  final String? label;
  final VoidCallback? onPressed;
  final SgFabVariant variant;
  final String? semanticLabel;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['fab']!);
    final fill = variant == SgFabVariant.vault ? theme.vault : theme.accentFill;
    final foreground = theme.onVault;
    final labelStyle = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: foreground, fontWeight: FontWeight.w600);
    final isExtended = label != null && label!.isNotEmpty;
    final shadow = BoxShadow(
      color: theme.scrim.withValues(alpha: SgTokens.opacity.shadow),
      blurRadius: SgTokens.space[4],
      offset: Offset(0, SgTokens.space[1] / 2),
    );
    return SgPressable(
      onTap: onPressed,
      loading: loading,
      minWidth: SgTokens.target.comfortable,
      minHeight: SgTokens.target.comfortable,
      semanticLabel: semanticLabel ?? label,
      borderRadius: radius,
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final focused = state == SgPressableState.focused;
        final content = isExtended
            ? Padding(
                padding: EdgeInsets.symmetric(horizontal: SgTokens.space[4]),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading)
                      SizedBox.square(
                        key: const ValueKey('sg-button-loading'),
                        dimension: SgTokens.component.buttonLoadingSize,
                        child: CircularProgressIndicator(
                          strokeWidth: SgTokens.component.loadingStroke,
                          color: foreground,
                        ),
                      )
                    else
                      SgIcon(icon, size: SgTokens.space[5], color: foreground),
                    SizedBox(width: SgTokens.space[2]),
                    Flexible(
                      child: SgBidiText(
                        label!,
                        style: labelStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        direction: Directionality.of(context),
                      ),
                    ),
                  ],
                ),
              )
            : loading
            ? SizedBox.square(
                key: const ValueKey('sg-button-loading'),
                dimension: SgTokens.component.buttonLoadingSize,
                child: CircularProgressIndicator(
                  strokeWidth: SgTokens.component.loadingStroke,
                  color: foreground,
                ),
              )
            : SgIcon(icon, size: SgTokens.space[5], color: foreground);
        return DecoratedBox(
          key: const ValueKey('sg-fab-surface'),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: radius,
            boxShadow: [shadow],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: SizedBox(
              height: SgTokens.target.comfortable,
              width: isExtended ? null : SgTokens.target.comfortable,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (pressed)
                    Positioned.fill(
                      child: ColoredBox(
                        color: foreground.withValues(
                          alpha: SgTokens.opacity.pressed,
                        ),
                      ),
                    ),
                  if (focused)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          key: const ValueKey('sg-focus-ring'),
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            border: Border.all(
                              color: theme.accentInk,
                              width: SgTokens.component.focusRingWidth,
                            ),
                          ),
                        ),
                      ),
                    ),
                  content,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

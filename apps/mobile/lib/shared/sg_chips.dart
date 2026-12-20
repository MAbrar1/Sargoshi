// @summary Chips CMP-06 and segmented control CMP-07: filter, assist, input and suggestion chips, and 2 to 4 option segmented controls with states and RTL support.
// SG:CMP-06 — chip: filter, assist, input and suggestion, height 32, pill radius, filter uses the accent and Vault indigo in the Vault.
// SG:CMP-07 — segmented control: 2 to 4 options, height 36, radius 18.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_icon.dart';
import 'sg_pressable.dart';

enum SgChipVariant { filter, assist, input, suggestion }

class SgChip extends StatelessWidget {
  const SgChip({
    super.key,
    required this.label,
    this.variant = SgChipVariant.filter,
    this.selected = false,
    this.onSelected,
    this.onPressed,
    this.onDeleted,
    this.icon,
    this.enabled = true,
    this.inVault = false,
    this.semanticLabel,
  });

  final String label;
  final SgChipVariant variant;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onPressed;
  final VoidCallback? onDeleted;
  final String? icon;
  final bool enabled;
  final bool inVault;
  final String? semanticLabel;

  bool get _hasAction => switch (variant) {
    SgChipVariant.filter => onSelected != null,
    SgChipVariant.assist || SgChipVariant.suggestion => onPressed != null,
    SgChipVariant.input => onDeleted != null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final isFilter = variant == SgChipVariant.filter;
    final selectedFill = inVault ? theme.vault : theme.accentFill;
    final isSelected = isFilter && selected;
    final fill = isSelected
        ? selectedFill
        : variant == SgChipVariant.suggestion
        ? theme.s1
        : theme.s2;
    final foreground = isSelected ? theme.onVault : theme.text;
    final radius = BorderRadius.circular(SgTokens.radius['chip']!);
    final ringColor = isSelected
        ? (inVault ? theme.vaultInk : theme.accentInk)
        : theme.accentFill;
    final textStyle = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: foreground, fontWeight: FontWeight.w600);
    final textScaler = MediaQuery.textScalerOf(context);
    final scaledLine = textScaler.scale(
      (textStyle?.fontSize ?? 0) * (textStyle?.height ?? 1.2),
    );
    final chipHeight =
        scaledLine + SgTokens.space[1] > SgTokens.component.chipHeight
        ? scaledLine + SgTokens.space[1]
        : SgTokens.component.chipHeight;
    final onTap = switch (variant) {
      SgChipVariant.filter =>
        onSelected == null ? null : () => onSelected!(!selected),
      SgChipVariant.assist || SgChipVariant.suggestion => onPressed,
      SgChipVariant.input => onDeleted,
    };
    return SgPressable(
      onTap: onTap,
      enabled: enabled && _hasAction,
      minWidth: SgTokens.target.min,
      semanticLabel: semanticLabel ?? label,
      semanticSelected: isFilter ? selected : null,
      borderRadius: radius,
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final focused = state == SgPressableState.focused;
        final bodyFill = pressed
            ? Color.alphaBlend(
                (isSelected ? theme.onVault : theme.text).withValues(
                  alpha: SgTokens.opacity.pressed,
                ),
                fill,
              )
            : fill;
        final border = Border.all(
          color: focused ? ringColor : (isSelected ? selectedFill : theme.line),
          width: focused
              ? SgTokens.component.focusRingWidth
              : SgTokens.component.controlBorderWidth,
        );
        return Center(
          child: SizedBox(
            key: const ValueKey('sg-chip-body'),
            height: chipHeight,
            child: DecoratedBox(
              key: focused ? const ValueKey('sg-focus-ring') : null,
              decoration: BoxDecoration(
                color: bodyFill,
                borderRadius: radius,
                border: border,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: SgTokens.space[3]),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      SgIcon(
                        icon!,
                        size: SgTokens.component.chipIcon,
                        color: foreground,
                      ),
                      SizedBox(width: SgTokens.space[1]),
                    ],
                    Flexible(
                      child: SgBidiText(
                        label,
                        style: textStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        direction: Directionality.of(context),
                      ),
                    ),
                    if (variant == SgChipVariant.input) ...[
                      SizedBox(width: SgTokens.space[1]),
                      Text(
                        '×',
                        style: textStyle?.copyWith(
                          color: isSelected ? theme.onVault : theme.text2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SgSegment<T> {
  const SgSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final String? icon;
}

class SgSegmentedControl<T> extends StatelessWidget {
  const SgSegmentedControl({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.semanticLabel,
  }) : assert(
         options.length >= 2 && options.length <= 4,
         'A segmented control takes two to four options',
       );

  final List<SgSegment<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['bubble']!);
    final selectedIndex = options.indexWhere((option) => option.value == value);
    final labelStyle = Theme.of(context).textTheme.labelMedium;
    final textScaler = MediaQuery.textScalerOf(context);
    final scaledLine = textScaler.scale(
      (labelStyle?.fontSize ?? 0) * (labelStyle?.height ?? 1.2),
    );
    final baseSegmentHeight = SgTokens.component.segmentHeight;
    final segmentHeight = scaledLine + SgTokens.space[1] > baseSegmentHeight
        ? scaledLine + SgTokens.space[1]
        : baseSegmentHeight;
    final outerHeight = segmentHeight + SgTokens.space[1] > SgTokens.target.min
        ? segmentHeight + SgTokens.space[1]
        : SgTokens.target.min;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: SizedBox(
        height: outerHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              top: (outerHeight - segmentHeight) / 2,
              bottom: (outerHeight - segmentHeight) / 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.s1,
                  borderRadius: radius,
                  border: Border.all(color: theme.line),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < options.length; i++)
                  Expanded(
                    child: SgPressable(
                      onTap: enabled && onChanged != null
                          ? () => onChanged!(options[i].value)
                          : null,
                      enabled: enabled && onChanged != null,
                      minHeight: outerHeight,
                      semanticLabel: options[i].label,
                      semanticSelected: i == selectedIndex,
                      borderRadius: radius,
                      builder: (context, state) {
                        final selected = i == selectedIndex;
                        final pressed = state == SgPressableState.pressed;
                        final focused = state == SgPressableState.focused;
                        final fill = selected
                            ? (pressed
                                  ? Color.alphaBlend(
                                      theme.onVault.withValues(
                                        alpha: SgTokens.opacity.pressed,
                                      ),
                                      theme.accentFill,
                                    )
                                  : theme.accentFill)
                            : (pressed
                                  ? Color.alphaBlend(
                                      theme.text.withValues(
                                        alpha: SgTokens.opacity.pressed,
                                      ),
                                      theme.s1,
                                    )
                                  : theme.s1);
                        final foreground = selected
                            ? theme.onVault
                            : theme.text2;
                        return Center(
                          child: Container(
                            key: ValueKey('sg-segment-$i'),
                            height: segmentHeight,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: fill,
                              borderRadius: radius,
                              border: focused
                                  ? Border.all(
                                      color: selected
                                          ? theme.accentInk
                                          : theme.accentFill,
                                      width: SgTokens.component.focusRingWidth,
                                    )
                                  : null,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: SgTokens.space[2],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (options[i].icon != null) ...[
                                  SgIcon(
                                    options[i].icon!,
                                    size: SgTokens.component.chipIcon,
                                    color: foreground,
                                  ),
                                  SizedBox(width: SgTokens.space[1]),
                                ],
                                Flexible(
                                  child: SgBidiText(
                                    options[i].label,
                                    style: labelStyle?.copyWith(
                                      color: foreground,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    direction: Directionality.of(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// @summary Identity components CMP-12 to CMP-15 and CMP-17: avatar, badge, list tile, card and rule badge with tokens, RTL and 200% text support.
// SG:CMP-12 — avatar: circle and rounded square, 24 to 96 dp, initials fallback on a stable token colour.
// SG:CMP-13 — badge: count and dot, 22 dp high, counts unread chats and excludes muted chats unless asked (NTF-13).
// SG:CMP-14 — list tile: one, two and three line variants at 56, 72 and 88 dp with leading icon or avatar and trailing action.
// SG:CMP-15 — card: surface, outlined and alert variants, radius 16, S1 fill and 5 dp severity edge for alerts.
// SG:CMP-17 — rule badge: 15 dp icon plus pill, amber warning colour, visible to both sides.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_bidi_text.dart';
import 'sg_icon.dart';
import 'sg_pressable.dart';

enum SgAvatarShape { circle, roundedSquare }

class SgAvatar extends StatelessWidget {
  SgAvatar({
    super.key,
    required this.name,
    this.size,
    this.shape = SgAvatarShape.circle,
    this.image,
    this.semanticLabel,
  }) : assert(
         size == null || SgTokens.component.avatarSizes.contains(size),
         'Avatar size must come from SgTokens.component.avatarSizes',
       );

  final String name;
  final double? size;
  final SgAvatarShape shape;
  final ImageProvider? image;
  final String? semanticLabel;

  static List<double> get allowedSizes => SgTokens.component.avatarSizes;

  static String initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    String first(String value) => String.fromCharCode(value.runes.first);
    if (parts.length == 1) return first(parts.first).toUpperCase();
    return '${first(parts.first)}${first(parts.last)}'.toUpperCase();
  }

  static Color stableFill(SgTokenTheme theme, String name) {
    var hash = 0;
    for (final rune in name.runes) {
      hash = (hash * 31 + rune) & 0x7fffffff;
    }
    final palette = [theme.accentFill, theme.vault, theme.info, theme.success];
    return palette[hash % palette.length];
  }

  static Color stableInk(SgTokenTheme theme, Color fill) {
    return ThemeData.estimateBrightnessForColor(fill) == Brightness.light
        ? theme.scrim
        : theme.onVault;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final resolvedSize = size ?? SgTokens.component.avatarSizes[3];
    final fill = stableFill(theme, name);
    final ink = stableInk(theme, fill);
    final radius = shape == SgAvatarShape.circle
        ? null
        : BorderRadius.circular(
            resolvedSize <= SgTokens.component.avatarSizes[2]
                ? SgTokens.radius['button']!
                : SgTokens.radius['card']!,
          );
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
      fontSize: resolvedSize * SgTokens.component.avatarFontFactor,
      height: 1,
    );
    final fallback = Center(
      child: Padding(
        padding: EdgeInsets.all(
          resolvedSize * SgTokens.component.avatarPaddingFactor,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SgBidiText(
            initialsFor(name),
            style: style,
            maxLines: 1,
            direction: Directionality.of(context),
          ),
        ),
      ),
    );
    final avatar = SizedBox.square(
      key: ValueKey('sg-avatar-${resolvedSize.toInt()}'),
      dimension: resolvedSize,
      child: ClipRRect(
        borderRadius: radius ?? BorderRadius.circular(resolvedSize),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            shape: shape == SgAvatarShape.circle
                ? BoxShape.circle
                : BoxShape.rectangle,
          ),
          child: image == null
              ? fallback
              : Image(
                  image: image!,
                  fit: BoxFit.cover,
                  width: resolvedSize,
                  height: resolvedSize,
                  errorBuilder: (context, error, stackTrace) => fallback,
                ),
        ),
      ),
    );
    return Semantics(
      label: semanticLabel ?? name,
      image: true,
      child: ExcludeSemantics(child: avatar),
    );
  }
}

class SgBadgeChat {
  const SgBadgeChat({required this.unread, this.muted = false});

  final bool unread;
  final bool muted;
}

enum SgBadgeVariant { count, dot }

class SgBadge extends StatelessWidget {
  const SgBadge({
    super.key,
    this.variant = SgBadgeVariant.count,
    this.count = 0,
    this.maxCount = 99,
    this.semanticLabel,
  }) : assert(count >= 0, 'Badge count cannot be negative'),
       assert(maxCount > 0, 'Badge max count must be positive');

  final SgBadgeVariant variant;
  final int count;
  final int maxCount;
  final String? semanticLabel;

  /// NTF-13: count chats with unread messages; muted chats are excluded unless asked.
  static int countChats(
    Iterable<SgBadgeChat> chats, {
    bool includeMuted = false,
  }) {
    return chats
        .where((chat) => chat.unread && (includeMuted || !chat.muted))
        .length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    if (variant == SgBadgeVariant.count && count <= 0) {
      return const SizedBox.shrink();
    }
    final label = variant == SgBadgeVariant.count
        ? (count > maxCount ? '$maxCount+' : '$count')
        : '';
    final textStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: theme.onVault, fontWeight: FontWeight.w600);
    final scaledLine = MediaQuery.textScalerOf(context)
        .scale((textStyle?.fontSize ?? 0) * (textStyle?.height ?? 1.2));
    final badgeHeight = SgTokens.component.badgeHeight;
    final pillHeight = scaledLine <= SgTokens.space[3]
        ? badgeHeight
        : scaledLine + SgTokens.space[0];
    final body = variant == SgBadgeVariant.dot
        ? SizedBox(
            key: const ValueKey('sg-badge-dot-body'),
            height: badgeHeight,
            width: badgeHeight,
            child: Center(
              child: DecoratedBox(
                key: const ValueKey('sg-badge-dot'),
                decoration: BoxDecoration(
                  color: theme.accentFill,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: SgTokens.component.badgeDot),
              ),
            ),
          )
        : Container(
            key: const ValueKey('sg-badge-body'),
            height: pillHeight,
            constraints: BoxConstraints(minWidth: badgeHeight),
            padding: EdgeInsets.symmetric(horizontal: SgTokens.space[0]),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.accentFill,
              borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
            ),
            child: Text(label, style: textStyle, maxLines: 1),
          );
    final semantics = semanticLabel ?? (label.isEmpty ? null : label);
    if (semantics == null) return body;
    return Semantics(
      label: semantics,
      child: ExcludeSemantics(child: body),
    );
  }
}

enum SgListTileVariant { oneLine, twoLine, threeLine }

class SgListTile extends StatelessWidget {
  const SgListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.supportingText,
    this.leadingIcon,
    this.leading,
    this.trailing,
    this.variant = SgListTileVariant.oneLine,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.selected = false,
    this.semanticLabel,
  }) : assert(
         leading == null || leadingIcon == null,
         'Use either a leading widget or a leading icon',
       );

  final String title;
  final String? subtitle;
  final String? supportingText;
  final String? leadingIcon;
  final Widget? leading;
  final Widget? trailing;
  final SgListTileVariant variant;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool selected;
  final String? semanticLabel;

  double get minHeight => switch (variant) {
    SgListTileVariant.oneLine => SgTokens.component.listTileOneLine,
    SgListTileVariant.twoLine => SgTokens.component.listTileTwoLine,
    SgListTileVariant.threeLine => SgTokens.component.listTileThreeLine,
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.titleSmall?.copyWith(
      color: selected ? theme.accentFill : theme.text,
      fontWeight: FontWeight.w600,
    );
    final subtitleStyle = textTheme.bodyMedium?.copyWith(color: theme.text2);
    final supportStyle = textTheme.bodySmall?.copyWith(color: theme.text2);
    final leadingWidget =
        leading ??
        (leadingIcon == null
            ? null
            : SizedBox.square(
                dimension: SgTokens.component.listTileLeading,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.s2,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SgIcon(
                      leadingIcon!,
                      size: SgTokens.space[5],
                      color: theme.text2,
                    ),
                  ),
                ),
              ));
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final hasSupporting = supportingText != null && supportingText!.isNotEmpty;
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[3],
          vertical: SgTokens.space[0],
        ),
        child: Row(
          children: [
            if (leadingWidget != null) ...[
              leadingWidget,
              SizedBox(width: SgTokens.space[2]),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    title,
                    style: titleStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
                  if (hasSubtitle)
                    SgBidiText(
                      subtitle!,
                      style: subtitleStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      direction: Directionality.of(context),
                    ),
                  if (hasSupporting)
                    SgBidiText(
                      supportingText!,
                      style: supportStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      direction: Directionality.of(context),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: SgTokens.space[2]),
              trailing!,
            ],
          ],
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return content;
    return SgPressable(
      onTap: onTap,
      onLongPress: onLongPress,
      enabled: enabled,
      semanticLabel: semanticLabel ?? title,
      semanticButton: false,
      semanticSelected: selected,
      minHeight: minHeight,
      borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
      builder: (context, state) {
        final focused = state == SgPressableState.focused;
        return Stack(
          children: [
            content,
            if (focused)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey('sg-focus-ring'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['button']!,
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
        );
      },
    );
  }
}

enum SgCardVariant { surface, outlined, alert }

enum SgCardSeverity { info, notice, warning, critical }

class SgCard extends StatelessWidget {
  const SgCard({
    super.key,
    required this.child,
    this.variant = SgCardVariant.surface,
    this.severity = SgCardSeverity.info,
    this.padding,
    this.onTap,
    this.semanticLabel,
    this.enabled = true,
  });

  final Widget child;
  final SgCardVariant variant;
  final SgCardSeverity severity;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool enabled;

  Color _severityColor(SgTokenTheme theme) => switch (severity) {
    SgCardSeverity.info => theme.info,
    SgCardSeverity.notice => theme.text2,
    SgCardSeverity.warning => theme.warning,
    SgCardSeverity.critical => theme.danger,
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['card']!);
    final outlined = variant == SgCardVariant.outlined;
    final alert = variant == SgCardVariant.alert;
    final edgeColor = _severityColor(theme);
    final surface = ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        key: const ValueKey('sg-card-surface'),
        decoration: BoxDecoration(
          color: theme.s1,
          borderRadius: radius,
          border: outlined || alert ? Border.all(color: theme.line) : null,
        ),
        child: Stack(
          children: [
            Padding(
              padding: padding ?? EdgeInsets.all(SgTokens.space[4]),
              child: child,
            ),
            if (alert)
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: SgTokens.component.cardAlertEdge,
                child: IgnorePointer(
                  child: ColoredBox(
                    key: const ValueKey('sg-card-severity-edge'),
                    color: edgeColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return surface;
    return SgPressable(
      onTap: onTap,
      enabled: enabled,
      semanticLabel: semanticLabel,
      semanticButton: false,
      borderRadius: radius,
      builder: (context, state) {
        final focused = state == SgPressableState.focused;
        return Stack(
          children: [
            surface,
            if (focused)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey('sg-focus-ring'),
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: theme.accentFill,
                        width: SgTokens.component.focusRingWidth,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class SgRuleBadge extends StatelessWidget {
  const SgRuleBadge({
    super.key,
    required this.icon,
    required this.label,
    this.semanticLabel,
  });

  final String icon;
  final String label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final captionStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: theme.warning, fontWeight: FontWeight.w600);
    final pill = Container(
      key: const ValueKey('sg-rule-badge'),
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[1],
        vertical: SgTokens.space[0],
      ),
      decoration: BoxDecoration(
        color: theme.warning.withValues(alpha: SgTokens.opacity.softTint),
        borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        border: Border.all(
          color: theme.warning.withValues(alpha: SgTokens.opacity.edgeStroke),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIcon(
            icon,
            size: SgTokens.component.ruleBadgeIcon,
            color: theme.warning,
          ),
          SizedBox(width: SgTokens.space[0]),
          Flexible(
            child: SgBidiText(
              label,
              style: captionStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              direction: Directionality.of(context),
            ),
          ),
        ],
      ),
    );
    final semantics = semanticLabel;
    if (semantics == null) return pill;
    return Semantics(
      label: semantics,
      child: ExcludeSemantics(child: pill),
    );
  }
}

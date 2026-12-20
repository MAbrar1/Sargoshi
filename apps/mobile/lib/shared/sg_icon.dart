// @summary SgIcon: the only icon widget, driven by the generated Phosphor table with RTL mirroring and accessibility labels.
// SG:ENG-05 — icon table generated from docs/spec-data/icons.csv; only listed directional icons mirror in RTL.
import 'package:material_ui/material_ui.dart';

import '../core/bidi/sg_bidi.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'generated/sargoshi_icons.g.dart';

enum SgIconStyle { regular, fill, duotone }

class SgIcon extends StatelessWidget {
  const SgIcon(
    this.name, {
    super.key,
    this.size,
    this.color,
    this.active = false,
    this.style = SgIconStyle.regular,
    this.semanticLabel,
  });

  final String name;
  final double? size;
  final Color? color;
  final bool active;
  final SgIconStyle style;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final entry = SgIcons.lookup(name);
    if (entry == null) {
      throw ArgumentError.value(
        name,
        'name',
        'Unknown icon name; use a name from docs/spec-data/icons.csv',
      );
    }
    final resolvedSize = size ?? SgTokens.space[5];
    if (resolvedSize <= 0) {
      throw ArgumentError.value(
        resolvedSize,
        'size',
        'Icon size must be positive',
      );
    }
    final resolvedStyle = style == SgIconStyle.regular && active
        ? SgIconStyle.fill
        : style;
    if (resolvedStyle == SgIconStyle.duotone &&
        (resolvedSize < 64 || resolvedSize > 96)) {
      throw ArgumentError.value(
        resolvedSize,
        'size',
        'Duotone icons are only for 64 to 96 dp empty-state art',
      );
    }
    final resolvedColor = color ?? SgTheme.of(context).text;
    final mirror = SgBidi.shouldMirrorIcon(name, Directionality.of(context));

    late final Widget icon;
    if (resolvedStyle == SgIconStyle.duotone) {
      icon = SizedBox.square(
        dimension: resolvedSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: SgTokens.opacity.duotone,
              child: Icon(
                entry.duotoneSecondary,
                size: resolvedSize,
                color: resolvedColor,
              ),
            ),
            Icon(
              entry.duotone,
              size: resolvedSize,
              color: resolvedColor,
              semanticLabel: semanticLabel,
            ),
          ],
        ),
      );
    } else {
      final data = resolvedStyle == SgIconStyle.fill
          ? entry.fill
          : entry.regular;
      icon = Icon(
        data,
        size: resolvedSize,
        color: resolvedColor,
        semanticLabel: semanticLabel,
      );
    }
    if (!mirror) return icon;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(-1, 1, 1),
      child: icon,
    );
  }
}

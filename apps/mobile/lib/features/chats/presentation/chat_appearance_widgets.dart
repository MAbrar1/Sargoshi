// @summary Chat appearance widgets for P07A-S05 (MSG-15, STE-14): a static token-only wallpaper painter, per-chat accent surface and the Wallpaper and accent sheet with live preview and reset.
// SG:MSG-15 — static wallpapers: soft gradient presets, Urdu-legibility low-contrast patterns, dim-on-dark overlay and no animation for battery-friendly static mode.
// SG:STE-14 — Per-chat wallpaper and accent with theme default reset.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_wallpapers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';

/// Static wallpaper surface painted from theme tokens only. It never animates
/// and does no disk or crypto work on the UI isolate. SG:MSG-15
class SgChatWallpaper extends StatelessWidget {
  const SgChatWallpaper({
    super.key,
    required this.wallpaperId,
    required this.child,
  });

  final String? wallpaperId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final preset = sgWallpaperById(wallpaperId);
    if (preset.kind == SgWallpaperKind.none) return child;
    final theme = SgTheme.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        key: ValueKey('sg-chat-wallpaper-${preset.id}'),
        painter: _SgWallpaperPainter(preset: preset, theme: theme),
        child: child,
      ),
    );
  }
}

class _SgWallpaperPainter extends CustomPainter {
  const _SgWallpaperPainter({required this.preset, required this.theme});

  final SgWallpaperPreset preset;
  final SgTokenTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = theme.bg);
    final accentMix = Color.lerp(theme.accentFill, theme.s2, 0.5)!;
    switch (preset.kind) {
      case SgWallpaperKind.none:
        return;
      case SgWallpaperKind.gradientBlur:
        final top = Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              accentMix.withValues(alpha: 0.5),
              accentMix.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.15, size.height * 0.1),
              radius: size.width * 0.9,
            ),
          );
        canvas.drawRect(rect, top);
        final bottom = Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              theme.s3.withValues(alpha: 0.9),
              theme.s3.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.9, size.height * 0.75),
              radius: size.width,
            ),
          );
        canvas.drawRect(rect, bottom);
      case SgWallpaperKind.urduPattern:
        final stroke = Paint()
          ..color = theme.text.withValues(alpha: 0.035)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke;
        const step = 44.0;
        for (var y = -step; y < size.height + step; y += step) {
          for (var x = -step; x < size.width + step; x += step) {
            final path = Path()
              ..moveTo(x + step / 2, y)
              ..lineTo(x + step, y + step / 2)
              ..lineTo(x + step / 2, y + step)
              ..lineTo(x, y + step / 2)
              ..close();
            canvas.drawPath(path, stroke);
          }
        }
        final dot = Paint()..color = theme.accentFill.withValues(alpha: 0.05);
        for (var y = 0.0; y < size.height + step; y += step) {
          for (var x = 0.0; x < size.width + step; x += step) {
            canvas.drawCircle(Offset(x, y), 2.5, dot);
          }
        }
      case SgWallpaperKind.plainTint:
        final base = preset.id == 'amoled_dim' ? theme.s2 : theme.accentFill;
        canvas.drawRect(
          rect,
          Paint()
            ..color = Color.lerp(
              theme.bg,
              base,
              preset.id == 'amoled_dim' ? 0.6 : 0.08,
            )!,
        );
    }
    if (preset.dimOnDark && theme.tokens.scheme == 'dark') {
      canvas.drawRect(
        rect,
        Paint()..color = theme.scrim.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(_SgWallpaperPainter oldDelegate) =>
      oldDelegate.preset.id != preset.id ||
      oldDelegate.theme.themeId != theme.themeId ||
      oldDelegate.theme.accentId != theme.accentId;
}

String _wallpaperLabel(SgLocalizations l10n, String id) => switch (id) {
  'dusk_blur' => l10n.wallpaperDuskBlur,
  'harbor_blur' => l10n.wallpaperHarborBlur,
  'parchment_grain' => l10n.wallpaperParchmentGrain,
  'sabz_motif' => l10n.wallpaperSabzMotif,
  'amoled_dim' => l10n.wallpaperAmoledDim,
  _ => l10n.appearanceDefault,
};

String _accentLabel(SgLocalizations l10n, String id) => switch (id) {
  'dawn' => l10n.appearanceAccentDawn,
  'ember' => l10n.appearanceAccentEmber,
  'saffron' => l10n.appearanceAccentSaffron,
  'rose' => l10n.appearanceAccentRose,
  'orchid' => l10n.appearanceAccentOrchid,
  'indigo' => l10n.appearanceAccentIndigo,
  'ocean' => l10n.appearanceAccentOcean,
  'teal' => l10n.appearanceAccentTeal,
  'emerald' => l10n.appearanceAccentEmerald,
  'forest' => l10n.appearanceAccentForest,
  'slate' => l10n.appearanceAccentSlate,
  _ => l10n.appearanceAccentMono,
};

/// Opens the Wallpaper and accent sheet for one chat. SG:MSG-15 STE-14
Future<void> showSgAppearanceSheet(
  BuildContext context,
  SgChatController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgAppearanceSheet(controller: controller),
  );
}

/// Wallpaper and accent picker with live preview, 12 accents and Reset.
/// SG:MSG-15 STE-14
class SgAppearanceSheet extends StatefulWidget {
  const SgAppearanceSheet({super.key, required this.controller});

  final SgChatController controller;

  @override
  State<SgAppearanceSheet> createState() => _SgAppearanceSheetState();
}

class _SgAppearanceSheetState extends State<SgAppearanceSheet> {
  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final appearance = widget.controller.appearance;
        final wallpaperId = appearance.effectiveWallpaperId;
        final accentId = appearance.effectiveAccentId;
        final resolved = SgThemeData.resolve(
          themeId: theme.themeId,
          accentId: accentId ?? theme.accentId,
        );
        Future<void> save({
          required bool perChat,
          String? wallpaper,
          String? accent,
        }) => widget.controller.setAppearance(
          perChat: perChat,
          wallpaperId: wallpaper,
          accentId: accent,
        );
        return SgBottomSheet(
          title: l10n.appearanceTitle,
          onClose: () => Navigator.of(context).maybePop(),
          closeLabel: l10n.appearanceClose,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: Column(
              key: const ValueKey('sg-appearance-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.controller.status == SgChatStatus.loading)
                  const SgSkeleton(variant: SgSkeletonVariant.listRow),
                SizedBox(
                  height: 104,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['card'] ?? 16,
                    ),
                    child: Theme(
                      data: resolved.themeData,
                      child: SgChatWallpaper(
                        key: const ValueKey('sg-appearance-preview'),
                        wallpaperId: wallpaperId,
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(SgTokens.space[2]),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: SgTokens.space[2],
                                    vertical: SgTokens.space[1],
                                  ),
                                  decoration: BoxDecoration(
                                    color: resolved.tokenTheme.vault,
                                    borderRadius: BorderRadius.circular(
                                      SgTokens.radius['bubble'] ?? 18,
                                    ),
                                  ),
                                  child: SgBidiText(
                                    l10n.appearancePerChat,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: resolved.tokenTheme.onVault,
                                        ),
                                    direction: Directionality.of(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgToggle(
                  key: const ValueKey('sg-appearance-per-chat'),
                  value: appearance.perChat,
                  explanation: l10n.appearancePerChatHint,
                  semanticLabel: l10n.ste14Label,
                  onChanged: (value) => unawaited(
                    save(
                      perChat: value,
                      wallpaper: appearance.wallpaperId,
                      accent: appearance.accentId,
                    ),
                  ),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  l10n.appearanceWallpaperTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: theme.text),
                  direction: Directionality.of(context),
                ),
                SizedBox(height: SgTokens.space[1]),
                Wrap(
                  spacing: SgTokens.space[1],
                  runSpacing: SgTokens.space[1],
                  children: [
                    for (final preset in sgWallpaperPresets)
                      SgChip(
                        key: ValueKey('sg-appearance-wallpaper-${preset.id}'),
                        label: _wallpaperLabel(l10n, preset.id),
                        variant: SgChipVariant.filter,
                        selected: wallpaperId == preset.id,
                        onSelected: (_) => unawaited(
                          save(
                            perChat: true,
                            wallpaper: preset.id,
                            accent: appearance.accentId,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  l10n.appearanceAccentTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: theme.text),
                  direction: Directionality.of(context),
                ),
                SizedBox(height: SgTokens.space[1]),
                Wrap(
                  spacing: SgTokens.space[1],
                  runSpacing: SgTokens.space[1],
                  children: [
                    _AccentSwatch(
                      key: const ValueKey('sg-appearance-accent-default'),
                      color: theme.s3,
                      selected: appearance.accentId == null,
                      label: l10n.appearanceDefault,
                      onTap: () => unawaited(
                        save(
                          perChat: true,
                          wallpaper: appearance.wallpaperId,
                        ),
                      ),
                    ),
                    for (final id in SgTokens.accents.keys)
                      _AccentSwatch(
                        key: ValueKey('sg-appearance-accent-$id'),
                        color:
                            SgTokens.accents[id]!.byTheme[theme.themeId] ??
                            SgTokens.accents[id]!.fill,
                        selected: appearance.accentId == id,
                        label: _accentLabel(l10n, id),
                        onTap: () => unawaited(
                          save(
                            perChat: true,
                            wallpaper: appearance.wallpaperId,
                            accent: id,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: SgTokens.space[3]),
                SgBidiText(
                  l10n.appearanceStaticNote,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgGhostButton(
                  key: const ValueKey('sg-appearance-reset'),
                  label: l10n.appearanceReset,
                  onPressed: () => unawaited(save(perChat: false)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    super.key,
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return SgPressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(SgTokens.radius['pill'] ?? 999),
      builder: (context, state) => Container(
        constraints: BoxConstraints(
          minWidth: SgTokens.target.min,
          minHeight: SgTokens.target.min,
        ),
        alignment: Alignment.center,
        child: Container(
          width: SgTokens.space[7],
          height: SgTokens.space[7],
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? theme.text : theme.line,
              width: selected ? 3 : 1,
            ),
          ),
        ),
      ),
    );
  }
}

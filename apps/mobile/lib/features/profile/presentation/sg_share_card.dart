// @summary Share card renderer: token-only Light, Dark and Print palettes, banner, visible photo, name, username, bio, links, pronunciation marker and real QR code for the profile URL.
// SG:ACC-22 — profile card and share card with three styles and per-field privacy.
// SG:EXP-07 — QR code and share, save and print card actions.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../data/sg_profile_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_identity.dart';
import '../../../shared/sg_icon.dart';

class SgShareCard extends StatelessWidget {
  const SgShareCard({
    super.key,
    required this.profile,
    required this.style,
    required this.audience,
  });

  final SgProfile profile;
  final SgShareCardStyle style;
  final SgShareAudience audience;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final tokens = SgTokens.themes[style.themeId]!;
    final accent = SgTokens.accents[profile.accentId] ?? SgTokens.accents['dawn']!;
    final accentColor = accent.byTheme[tokens.id] ?? accent.fill;
    final bannerColors = _bannerColors(tokens, accentColor);
    final nameVisible = sgFieldVisible(profile.nameVisibility, audience);
    final photoVisible =
        profile.photo != null && sgFieldVisible(profile.photoVisibility, audience);
    final bioVisible =
        profile.bio.trim().isNotEmpty &&
        sgFieldVisible(profile.bioVisibility, audience);
    final audioVisible =
        profile.audioPath != null &&
        profile.audioPath!.isNotEmpty &&
        sgFieldVisible(profile.audioVisibility, audience);
    final links = <SgProfileLink>[
      for (final link in profile.links)
        if (link.label.trim().isNotEmpty &&
            link.url.trim().isNotEmpty &&
            sgFieldVisible(link.visibility, audience))
          link,
    ];
    final displayName = nameVisible ? profile.displayName : '@${profile.username}';
    final avatarName = nameVisible ? profile.displayName : profile.username;
    final textTheme = Theme.of(context).textTheme;
    final qr = _QrMatrix.fromData(sgShareCardUrl(profile.username));
    return Container(
      key: const ValueKey('sg-share-card'),
      decoration: BoxDecoration(
        color: tokens.bg,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(
          color: tokens.line,
          width: SgTokens.component.controlBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            key: const ValueKey('sg-share-card-banner'),
            height: SgTokens.space[10],
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: bannerColors,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(SgTokens.space[4]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      SgAvatar(
                        key: const ValueKey('sg-share-card-avatar'),
                        name: avatarName,
                        size: SgTokens.component.avatarSizes[4],
                        image: photoVisible
                            ? MemoryImage(profile.photo!)
                            : null,
                        semanticLabel: l10n.cardPhotoAlt,
                      ),
                      SizedBox(width: SgTokens.space[3]),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SgBidiText(
                              displayName,
                              key: const ValueKey('sg-share-card-name'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                color: tokens.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: SgTokens.space[1] / 2),
                            SgBidiText(
                              '@${profile.username}',
                              key: const ValueKey('sg-share-card-username'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.text2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (bioVisible) ...<Widget>[
                    SizedBox(height: SgTokens.space[3]),
                    SgBidiText(
                      profile.bio.trim(),
                      key: const ValueKey('sg-share-card-bio'),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.text,
                      ),
                    ),
                  ],
                  if (links.isNotEmpty) ...<Widget>[
                    SizedBox(height: SgTokens.space[2]),
                    for (final link in links)
                      Padding(
                        padding: EdgeInsets.only(top: SgTokens.space[1]),
                        child: Row(
                          children: <Widget>[
                            SgIcon('link', size: SgTokens.space[3], color: accentColor),
                            SizedBox(width: SgTokens.space[1]),
                            Expanded(
                              child: SgBidiText(
                                link.label.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(width: SgTokens.space[1]),
                            Flexible(
                              child: SgBidiText(
                                link.url.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.text2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (audioVisible) ...<Widget>[
                    SizedBox(height: SgTokens.space[2]),
                    Row(
                      key: const ValueKey('sg-share-card-audio'),
                      children: <Widget>[
                        SgIcon(
                          'microphone',
                          size: SgTokens.space[4],
                          color: accentColor,
                        ),
                        SizedBox(width: SgTokens.space[1]),
                        Expanded(
                          child: SgBidiText(
                            l10n.cardSoundPronounce,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: tokens.text2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Semantics(
                        label: l10n.cardQrLabel,
                        image: true,
                        child: Container(
                          key: const ValueKey('sg-share-card-qr'),
                          width: SgTokens.space[9],
                          height: SgTokens.space[9],
                          decoration: BoxDecoration(
                            color: tokens.bg,
                            borderRadius: BorderRadius.circular(
                              SgTokens.radius['field']!,
                            ),
                            border: Border.all(color: tokens.line),
                          ),
                          child: CustomPaint(
                            painter: _SgQrPainter(
                              matrix: qr,
                              moduleColor: tokens.text,
                              background: tokens.bg,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: SgTokens.space[3]),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SgBidiText(
                              l10n.cardFindMe,
                              textAlign: TextAlign.end,
                              maxLines: 2,
                              style: textTheme.labelMedium?.copyWith(
                                color: tokens.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: SgTokens.space[1] / 2),
                            SgBidiText(
                              'sargoshi.app/u/${profile.username}',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.text2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Color> _bannerColors(SgThemeTokens tokens, Color accentColor) {
    if (style == SgShareCardStyle.print) {
      return <Color>[tokens.s3, tokens.s2];
    }
    return switch (SgProfileBanner.fromId(profile.bannerId)) {
      SgProfileBanner.dawn => SgTokens.brand.dawnGradient,
      SgProfileBanner.vault => SgTokens.brand.vaultGradient,
      SgProfileBanner.subtle => <Color>[tokens.s2, tokens.s3],
      SgProfileBanner.solid => <Color>[accentColor, accentColor],
    };
  }
}

class _QrMatrix {
  const _QrMatrix(this.size, this.modules);
  final int size;
  final List<bool> modules;

  bool at(int row, int col) => modules[row * size + col];

  factory _QrMatrix.fromData(String data) {
    final code = QrCode(
      payload: QrPayload.fromString(data),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    );
    final image = QrImage(code);
    final size = image.moduleCount;
    final modules = List<bool>.filled(size * size, false);
    for (var row = 0; row < size; row++) {
      for (var col = 0; col < size; col++) {
        modules[row * size + col] = image.isDark(row, col);
      }
    }
    return _QrMatrix(size, modules);
  }
}

class _SgQrPainter extends CustomPainter {
  const _SgQrPainter({
    required this.matrix,
    required this.moduleColor,
    required this.background,
  });

  final _QrMatrix matrix;
  final Color moduleColor;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    const quiet = 2;
    final total = matrix.size + quiet * 2;
    final cell = size.shortestSide / total;
    final paint = Paint()..color = moduleColor;
    for (var row = 0; row < matrix.size; row++) {
      for (var col = 0; col < matrix.size; col++) {
        if (!matrix.at(row, col)) continue;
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

  @override
  bool shouldRepaint(covariant _SgQrPainter oldDelegate) {
    return oldDelegate.matrix != matrix ||
        oldDelegate.moduleColor != moduleColor ||
        oldDelegate.background != background;
  }
}

/// Converts rendered card pixels into PNG bytes off the widget tree.
Future<Uint8List?> sgCapturePng(
  GlobalKey boundaryKey, {
  double pixelRatio = 2.0,
}) async {
  final object = boundaryKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return null;
  await WidgetsBinding.instance.endOfFrame;
  final image = await object.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data?.buffer.asUint8List();
}

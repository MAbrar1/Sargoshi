// SG:MSG-28 MSG-29 EXP-09 EXP-11 STE-21 STE-39 STE-40 SCR-052 SCR-205
// @summary Widgets and sheets for P07B-S05: text sticker maker and custom reactions sheet SCR-052, shared chat theme proposal sheet SCR-205, text sticker view and the Nastaliq message text widget.
// SG:MSG-28 — text sticker maker with 24 styles, live preview and saved favourites.
// SG:MSG-29 — custom reaction add, favourites and per-chat allowed sets.
// SG:EXP-09 — Nastaliq message text with Naskh fallback for small sizes.
// SG:EXP-11 — shared chat theme proposal, accept, decline, consent and switch off.
// SG:SCR-052 — Text sticker maker and custom reactions sheet.
// SG:SCR-205 — Shared chat theme proposal sheet.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expression.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_expression_controller.dart';

/// Localised label for one text sticker style. SG:MSG-28
String sgStickerStyleLabel(SgLocalizations l10n, SgTextStickerStyle style) =>
    switch (style.id) {
      'clean' => l10n.stickerStyleClean,
      'bold' => l10n.stickerStyleBold,
      'light' => l10n.stickerStyleLight,
      'italic' => l10n.stickerStyleItalic,
      'caps' => l10n.stickerStyleCaps,
      'wide' => l10n.stickerStyleWide,
      'under' => l10n.stickerStyleUnder,
      'boxed' => l10n.stickerStyleBoxed,
      'badge' => l10n.stickerStyleBadge,
      'mono' => l10n.stickerStyleMono,
      'serif' => l10n.stickerStyleSerif,
      'heavy' => l10n.stickerStyleHeavy,
      'nastaliq' => l10n.stickerStyleNastaliq,
      'nastaliqBold' => l10n.stickerStyleNastaliqBold,
      'nastaliqBoxed' => l10n.stickerStyleNastaliqBoxed,
      'nastaliqBadge' => l10n.stickerStyleNastaliqBadge,
      'naskh' => l10n.stickerStyleNaskh,
      'naskhBold' => l10n.stickerStyleNaskhBold,
      'naskhBoxed' => l10n.stickerStyleNaskhBoxed,
      'naskhBadge' => l10n.stickerStyleNaskhBadge,
      'urduWide' => l10n.stickerStyleUrduWide,
      'urduUnder' => l10n.stickerStyleUrduUnder,
      'air' => l10n.stickerStyleAir,
      'punch' => l10n.stickerStylePunch,
      _ => l10n.stickerStyleClean,
    };

/// Renders one text sticker phrase in its typographic style. Nastaliq uses the
/// optional Noto Nastaliq Urdu family with a Noto Naskh Arabic fallback.
/// SG:MSG-28
class SgTextStickerView extends StatelessWidget {
  const SgTextStickerView({
    super.key,
    required this.phrase,
    required this.styleId,
    this.fontSize = 20,
  });

  final String phrase;
  final String styleId;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final style = sgTextStickerStyleById(styleId);
    final family = switch (style.script) {
      'nastaliq' => 'NotoNastaliqUrdu',
      'naskh' => 'NotoNaskhArabic',
      _ => null,
    };
    final text = style.uppercase ? phrase.toUpperCase() : phrase;
    final content = Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.values[(style.weight ~/ 100 - 1).clamp(0, 8)],
        fontStyle: style.italic ? FontStyle.italic : FontStyle.normal,
        letterSpacing: style.letterSpacing,
        height: style.usesNastaliq ? 1.9 : null,
        fontFamily: family,
        fontFamilyFallback: family == null
            ? null
            : const <String>['NotoNaskhArabic', 'Inter'],
        color: style.stickerFill ? theme.onVault : theme.text,
        decoration: style.underline ? TextDecoration.underline : null,
        decorationColor: theme.text,
      ),
    );
    if (!style.boxed && !style.stickerFill) return content;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[1],
      ),
      decoration: BoxDecoration(
        color: style.stickerFill ? theme.accentFill : null,
        borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        border: style.boxed && !style.stickerFill
            ? Border.all(color: theme.line)
            : null,
      ),
      child: content,
    );
  }
}

/// Message text that uses Nastaliq when STE-39 asks for it. Small text uses
/// Naskh because Nastaliq needs a taller line height to stay readable.
/// SG:EXP-09
class SgNastaliqText extends StatelessWidget {
  const SgNastaliqText({
    super.key,
    required this.text,
    required this.style,
    this.baseStyle,
    this.fontSize = 16,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final SgNastaliqStyle style;
  final TextStyle? baseStyle;
  final double fontSize;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final use = sgUseNastaliqStyle(text, style, fontSize: fontSize);
    final base = baseStyle ?? Theme.of(context).textTheme.bodyMedium;
    return SgBidiText(
      text,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      style: base?.copyWith(
        fontFamily: use ? 'NotoNastaliqUrdu' : null,
        fontFamilyFallback: const <String>['NotoNastaliqUrdu', 'NotoNaskhArabic'],
        height: use ? 1.9 : base.height,
      ),
    );
  }
}

/// Opens SCR-052: text sticker maker and custom reactions. SG:MSG-28 SG:MSG-29
Future<void> showSgExpressionSheet(
  BuildContext context, {
  required SgExpressionController controller,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.9,
      child: SgBottomSheet(
        title: l10n.expressionSheetTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => _ExpressionSheetBody(controller: controller),
        ),
      ),
    ),
  );
}

class _ExpressionSheetBody extends StatefulWidget {
  const _ExpressionSheetBody({required this.controller});

  final SgExpressionController controller;

  @override
  State<_ExpressionSheetBody> createState() => _ExpressionSheetBodyState();
}

class _ExpressionSheetBodyState extends State<_ExpressionSheetBody> {
  final TextEditingController _phrase = TextEditingController();
  final TextEditingController _reaction = TextEditingController();
  String _styleId = sgTextStickerStyles.first.id;
  bool _busy = false;

  @override
  void dispose() {
    _phrase.dispose();
    _reaction.dispose();
    super.dispose();
  }

  Future<void> _saveSticker() async {
    if (_busy) return;
    _busy = true;
    final ok = await widget.controller.saveTextSticker(
      phrase: _phrase.text,
      styleId: _styleId,
    );
    _busy = false;
    if (!mounted) return;
    if (ok) {
      _phrase.clear();
      setState(() {});
    }
  }

  Future<void> _addReaction() async {
    if (_busy) return;
    _busy = true;
    final ok = await widget.controller.addReaction(emoji: _reaction.text);
    _busy = false;
    if (!mounted) return;
    if (ok) {
      _reaction.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = widget.controller;
    final padding = EdgeInsets.fromLTRB(
      SgTokens.space[3],
      0,
      SgTokens.space[3],
      SgTokens.space[3],
    );
    switch (controller.status) {
      case SgExpressionStatus.loading:
        return Padding(
          key: const ValueKey('sg-expression-loading'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SizedBox(height: 8),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        );
      case SgExpressionStatus.offline:
      case SgExpressionStatus.error:
      case SgExpressionStatus.permissionDenied:
        final offline = controller.status == SgExpressionStatus.offline;
        return Center(
          key: ValueKey(
            offline ? 'sg-expression-offline' : 'sg-expression-error',
          ),
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SgBidiText(
                  offline ? l10n.expressionOffline : l10n.expressionError,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgTonalButton(
                  key: const ValueKey('sg-expression-retry'),
                  label: l10n.editHistoryRetry,
                  onPressed: () => unawaited(controller.load()),
                ),
              ],
            ),
          ),
        );
      case SgExpressionStatus.empty:
      case SgExpressionStatus.ready:
        return SingleChildScrollView(
          key: const ValueKey('sg-expression-sheet'),
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.stickerMakerTitle,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: theme.text),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTextField(
                key: const ValueKey('sg-sticker-phrase'),
                controller: _phrase,
                hintText: l10n.stickerPhraseHint,
                semanticLabel: l10n.stickerPhraseLabel,
                maxLength: 60,
                onChanged: (_) => setState(() {}),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.stickerLivePreview,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[1]),
              Container(
                key: const ValueKey('sg-sticker-preview'),
                padding: EdgeInsets.all(SgTokens.space[3]),
                decoration: BoxDecoration(
                  color: theme.bg,
                  borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                  border: Border.all(color: theme.line),
                ),
                alignment: Alignment.center,
                child: SgTextStickerView(
                  phrase: _phrase.text.trim().isEmpty
                      ? l10n.stickerPhraseHint
                      : _phrase.text.trim(),
                  styleId: _styleId,
                ),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.stickerStyleLabel,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final style in sgTextStickerStyles)
                    KeyedSubtree(
                      key: ValueKey('sg-sticker-style-${style.id}'),
                      child: SgChip(
                        label: sgStickerStyleLabel(l10n, style),
                        selected: _styleId == style.id,
                        onSelected: (_) => setState(() => _styleId = style.id),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-sticker-save'),
                label: l10n.stickerSave,
                onPressed: _busy ? null : () => unawaited(_saveSticker()),
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.stickerFavourites,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[1]),
              if (controller.stickers.isEmpty)
                SgBidiText(
                  l10n.stickerEmpty,
                  key: const ValueKey('sg-sticker-empty'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                )
              else
                Column(
                  key: const ValueKey('sg-sticker-list'),
                  children: [
                    for (final sticker in controller.stickers)
                      Container(
                        key: ValueKey('sg-sticker-${sticker.id}'),
                        margin: EdgeInsets.only(bottom: SgTokens.space[1]),
                        padding: EdgeInsets.all(SgTokens.space[1]),
                        decoration: BoxDecoration(
                          color: theme.bg,
                          borderRadius: BorderRadius.circular(
                            SgTokens.radius['card']!,
                          ),
                          border: Border.all(color: theme.line),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: SgTextStickerView(
                                phrase: sticker.phrase,
                                styleId: sticker.styleId,
                                fontSize: 16,
                              ),
                            ),
                            SgIconButton(
                              key: ValueKey('sg-sticker-fav-${sticker.id}'),
                              icon: 'star',
                              semanticLabel: l10n.stickerFavourite,
                              onPressed: () => unawaited(
                                controller.toggleStickerFavourite(sticker),
                              ),
                            ),
                            SgIconButton(
                              key: ValueKey('sg-sticker-delete-${sticker.id}'),
                              icon: 'trash',
                              semanticLabel: l10n.scheduledDelete,
                              onPressed: () => unawaited(
                                controller.deleteSticker(sticker.id),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.reactionsTitle,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: theme.text),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTextField(
                key: const ValueKey('sg-reaction-input'),
                controller: _reaction,
                hintText: l10n.reactionAddHint,
                semanticLabel: l10n.reactionAddLabel,
                maxLength: 16,
                onChanged: (_) => setState(() {}),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTonalButton(
                key: const ValueKey('sg-reaction-add'),
                label: l10n.reactionAddButton,
                onPressed: _busy ? null : () => unawaited(_addReaction()),
              ),
              SgBidiText(
                controller.allowedReactions.isEmpty
                    ? l10n.reactionAllowedAll
                    : l10n.reactionAllowed(
                        controller.allowedReactions.join(' '),
                      ),
                key: const ValueKey('sg-reaction-allowed'),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[1]),
              if (controller.reactions.isEmpty)
                SgBidiText(
                  l10n.reactionEmpty,
                  key: const ValueKey('sg-reaction-empty'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                )
              else
                Column(
                  key: const ValueKey('sg-reaction-list'),
                  children: [
                    for (final reaction in controller.reactions)
                      Row(
                        key: ValueKey('sg-reaction-${reaction.id}'),
                        children: [
                          Expanded(
                            child: SgBidiText(
                              reaction.stickerId == null
                                  ? reaction.emoji
                                  : '${reaction.emoji} ${reaction.stickerId}',
                              style: Theme.of(
                                context,
                              ).textTheme.bodyLarge?.copyWith(color: theme.text),
                            ),
                          ),
                          SgIconButton(
                            key: ValueKey('sg-reaction-fav-${reaction.id}'),
                            icon: 'star',
                            semanticLabel: l10n.stickerFavourite,
                            onPressed: () => unawaited(
                              controller.toggleReactionFavourite(reaction),
                            ),
                          ),
                          SgIconButton(
                            key: ValueKey('sg-reaction-del-${reaction.id}'),
                            icon: 'trash',
                            semanticLabel: l10n.scheduledDelete,
                            onPressed: () => unawaited(
                              controller.deleteReaction(reaction.id),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
            ],
          ),
        );
    }
  }
}

/// Opens SCR-205: shared chat theme proposal and consent. SG:EXP-11
Future<void> showSgSharedThemeSheet(
  BuildContext context, {
  required SgExpressionController controller,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.85,
      child: SgBottomSheet(
        title: l10n.sharedThemeTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => _SharedThemeBody(controller: controller),
        ),
      ),
    ),
  );
}

class _SharedThemeBody extends StatefulWidget {
  const _SharedThemeBody({required this.controller});

  final SgExpressionController controller;

  @override
  State<_SharedThemeBody> createState() => _SharedThemeBodyState();
}

class _SharedThemeBodyState extends State<_SharedThemeBody> {
  String _wallpaper = sgSharedThemeWallpapers[1];
  String _accent = sgSharedThemeAccents[0];
  String _bubble = sgSharedThemeBubbleStyles[0];
  bool _busy = false;

  Future<void> _propose() async {
    if (_busy) return;
    _busy = true;
    await widget.controller.proposeTheme(
      wallpaper: _wallpaper,
      accent: _accent,
      bubbleStyle: _bubble,
    );
    _busy = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = widget.controller;
    final padding = EdgeInsets.fromLTRB(
      SgTokens.space[3],
      0,
      SgTokens.space[3],
      SgTokens.space[3],
    );
    Widget sectionLabel(String text) => Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
      child: SgBidiText(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: theme.text2),
      ),
    );
    switch (controller.status) {
      case SgExpressionStatus.loading:
        return Padding(
          key: const ValueKey('sg-shared-theme-loading'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SizedBox(height: 8),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        );
      case SgExpressionStatus.offline:
      case SgExpressionStatus.error:
      case SgExpressionStatus.permissionDenied:
        final offline = controller.status == SgExpressionStatus.offline;
        return Center(
          key: ValueKey(
            offline ? 'sg-shared-theme-offline' : 'sg-shared-theme-error',
          ),
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SgBidiText(
                  offline ? l10n.sharedThemeOffline : l10n.sharedThemeError,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgTonalButton(
                  key: const ValueKey('sg-shared-theme-retry'),
                  label: l10n.editHistoryRetry,
                  onPressed: () => unawaited(controller.load()),
                ),
              ],
            ),
          ),
        );
      case SgExpressionStatus.empty:
      case SgExpressionStatus.ready:
        final active = controller.activeTheme;
        final proposal = controller.proposal;
        return SingleChildScrollView(
          key: const ValueKey('sg-shared-theme-sheet'),
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.sharedThemeBody,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[2]),
              sectionLabel(l10n.sharedThemeConsentLabel),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final consent in SgSharedThemeConsent.values)
                    KeyedSubtree(
                      key: ValueKey(
                        'sg-theme-consent-${consent.wireValue}',
                      ),
                      child: SgChip(
                        label: switch (consent) {
                          SgSharedThemeConsent.ask =>
                            l10n.sharedThemeConsentAsk,
                          SgSharedThemeConsent.autoAcceptContacts =>
                            l10n.sharedThemeConsentAuto,
                          SgSharedThemeConsent.off =>
                            l10n.sharedThemeConsentOff,
                        },
                        selected: controller.themeConsent == consent,
                        onSelected: (_) =>
                            unawaited(controller.setThemeConsent(consent)),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              if (active != null)
                Container(
                  key: const ValueKey('sg-shared-theme-active'),
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  decoration: BoxDecoration(
                    color: theme.s1,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['card']!,
                    ),
                    border: Border.all(color: theme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SgBidiText(
                        l10n.sharedThemeActive(
                          active.wallpaper,
                          active.accent,
                          active.bubbleStyle,
                        ),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: theme.text),
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      SgGhostButton(
                        key: const ValueKey('sg-shared-theme-off'),
                        label: l10n.sharedThemeSwitchOff,
                        onPressed: () =>
                            unawaited(controller.switchOffTheme()),
                      ),
                    ],
                  ),
                )
              else
                SgBidiText(
                  l10n.sharedThemeOff,
                  key: const ValueKey('sg-shared-theme-off-state'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                ),
              SizedBox(height: SgTokens.space[2]),
              if (proposal != null && proposal.isPending) ...[
                Container(
                  key: const ValueKey('sg-theme-pending'),
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  decoration: BoxDecoration(
                    color: theme.s1,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['card']!,
                    ),
                    border: Border.all(color: theme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SgBidiText(
                        proposal.proposedBySelf
                            ? l10n.sharedThemeWaitingOther
                            : l10n.sharedThemeAskedYou,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: theme.text),
                      ),
                      if (!proposal.proposedBySelf) ...[
                        SizedBox(height: SgTokens.space[1]),
                        Row(
                          children: [
                            Expanded(
                              child: SgPrimaryButton(
                                key: const ValueKey('sg-theme-accept'),
                                label: l10n.sharedThemeAccept,
                                onPressed: () => unawaited(
                                  controller.decideProposal(proposal, true),
                                ),
                              ),
                            ),
                            SizedBox(width: SgTokens.space[1]),
                            Expanded(
                              child: SgGhostButton(
                                key: const ValueKey('sg-theme-decline'),
                                label: l10n.sharedThemeDecline,
                                onPressed: () => unawaited(
                                  controller.decideProposal(proposal, false),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: SgTokens.space[2]),
              ] else if (proposal != null) ...[
                SgBidiText(
                  proposal.isAccepted
                      ? l10n.sharedThemeAccepted
                      : l10n.sharedThemeDeclined,
                  key: ValueKey(
                    proposal.isAccepted
                        ? 'sg-shared-theme-accepted'
                        : 'sg-shared-theme-declined',
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                ),
                SizedBox(height: SgTokens.space[2]),
              ],
              sectionLabel(l10n.sharedThemeWallpaperLabel),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final wallpaper in sgSharedThemeWallpapers)
                    KeyedSubtree(
                      key: ValueKey('sg-theme-wallpaper-$wallpaper'),
                      child: SgChip(
                        label: wallpaper,
                        selected: _wallpaper == wallpaper,
                        onSelected: (_) =>
                            setState(() => _wallpaper = wallpaper),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[1]),
              sectionLabel(l10n.sharedThemeAccentLabel),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final accent in sgSharedThemeAccents)
                    KeyedSubtree(
                      key: ValueKey('sg-theme-accent-$accent'),
                      child: SgChip(
                        label: accent,
                        selected: _accent == accent,
                        onSelected: (_) => setState(() => _accent = accent),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[1]),
              sectionLabel(l10n.sharedThemeBubbleLabel),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final bubble in sgSharedThemeBubbleStyles)
                    KeyedSubtree(
                      key: ValueKey('sg-theme-bubble-$bubble'),
                      child: SgChip(
                        label: bubble,
                        selected: _bubble == bubble,
                        onSelected: (_) => setState(() => _bubble = bubble),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-theme-propose'),
                label: l10n.sharedThemePropose,
                onPressed: _busy ? null : () => unawaited(_propose()),
              ),
            ],
          ),
        );
    }
  }
}

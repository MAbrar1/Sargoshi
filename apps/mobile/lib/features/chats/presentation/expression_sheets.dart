// @summary Expression sheets for P07B-S05: SCR-052 text sticker maker and custom reactions sheet, SCR-205 shared chat theme proposal sheet and the STE-39 Nastaliq style settings section, with loading, empty, error, offline and permission states.
// SG:SCR-052 — Text sticker maker and custom reactions sheet.
// SG:SCR-205 — Shared chat theme proposal sheet.
// SG:MSG-28 — 24 text sticker styles including Nastaliq and Naskh with live preview and saved favourites.
// SG:MSG-29 — Custom reactions: any emoji or sticker with animated previews, favourites and per-chat allowed sets.
// SG:EXP-11 — Shared chat theme proposal with consent, accept, decline and switch off by either side.
// SG:EXP-09 SG:STE-39 — Nastaliq message style global and per-chat setting.
// SG:STE-21 — Custom reactions setting metadata.
// SG:STE-40 — Shared chat theme consent setting metadata.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expressions.dart';
import '../../../data/sg_expressions_repository.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_wallpapers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_expressions_controller.dart';
import 'chat_list_widgets.dart';
import 'expression_widgets.dart';
import 'reaction_picker_sheet.dart';

typedef SgStickerSender =
    Future<void> Function(String phrase, String styleId);

/// Opens the SCR-052 text sticker maker and custom reactions sheet.
/// SG:SCR-052
Future<void> showSgExpressionsSheet(
  BuildContext context, {
  required SgExpressionsBackend backend,
  required String chatId,
  SgStickerSender? onSendSticker,
  SgReactionCatalogLoader? loader,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SgExpressionsSheet(
      backend: backend,
      chatId: chatId,
      onSendSticker: onSendSticker,
      loader: loader,
    ),
  );
}

class SgExpressionsSheet extends StatefulWidget {
  const SgExpressionsSheet({
    super.key,
    required this.backend,
    required this.chatId,
    this.onSendSticker,
    this.loader,
  });

  final SgExpressionsBackend backend;
  final String chatId;
  final SgStickerSender? onSendSticker;
  final SgReactionCatalogLoader? loader;

  @override
  State<SgExpressionsSheet> createState() => _SgExpressionsSheetState();
}

class _SgExpressionsSheetState extends State<SgExpressionsSheet> {
  final TextEditingController _phrase = TextEditingController();
  SgExpressionsStatus _status = SgExpressionsStatus.loading;
  List<SgTextSticker> _stickers = const <SgTextSticker>[];
  List<String> _favourites = sgDefaultReactionFavourites;
  List<String>? _allowed;
  List<String> _catalog = const <String>[];
  String _styleId = sgTextStickerStyles.first.id;
  String? _previewReaction;
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _phrase.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _status = SgExpressionsStatus.loading;
      _message = null;
    });
    try {
      final stickers = await widget.backend.loadTextStickers();
      final favourites = await widget.backend.loadReactionFavourites();
      final allowed = await widget.backend.loadAllowedReactions(widget.chatId);
      final loader = widget.loader;
      final catalog = loader == null
          ? sgEmojiCatalog
          : await loader();
      if (!mounted) return;
      setState(() {
        _stickers = stickers;
        _favourites = List<String>.of(favourites);
        _allowed = allowed == null ? null : List<String>.of(allowed);
        _catalog = catalog.map((item) => item.emoji).toList(growable: false);
        _status = SgExpressionsStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _status = sgExpressionsIsOffline(error)
            ? SgExpressionsStatus.offline
            : SgExpressionsStatus.error;
      });
    }
  }

  Future<void> _saveSticker({bool send = false}) async {
    final l10n = SgLocalizations.of(context);
    final phrase = _phrase.text.trim();
    if (phrase.isEmpty) {
      setState(() => _message = l10n.expressionsStickerPhraseRequired);
      return;
    }
    setState(() => _busy = true);
    try {
      if (send) {
        final sender = widget.onSendSticker;
        if (sender != null) {
          await sender(phrase, _styleId);
        } else {
          await widget.backend.saveTextSticker(
            phrase: phrase,
            styleId: _styleId,
            favourite: true,
            nowMs: DateTime.now().millisecondsSinceEpoch,
          );
        }
        if (mounted) Navigator.of(context).maybePop();
        return;
      }
      await widget.backend.saveTextSticker(
        phrase: phrase,
        styleId: _styleId,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      final stickers = await widget.backend.loadTextStickers();
      if (!mounted) return;
      setState(() {
        _stickers = stickers;
        _busy = false;
        _message = l10n.expressionsStickerSaved;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.expressionsError;
      });
    }
  }

  Future<void> _toggleStickerFavourite(SgTextSticker sticker) async {
    setState(() => _busy = true);
    try {
      await widget.backend.setTextStickerFavourite(
        sticker.id,
        !sticker.favourite,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      final stickers = await widget.backend.loadTextStickers();
      if (!mounted) return;
      setState(() {
        _stickers = stickers;
        _busy = false;
      });
    } on Object {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteSticker(SgTextSticker sticker) async {
    setState(() => _busy = true);
    try {
      await widget.backend.deleteTextSticker(sticker.id);
      final stickers = await widget.backend.loadTextStickers();
      if (!mounted) return;
      setState(() {
        _stickers = stickers;
        _busy = false;
      });
    } on Object {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendSavedSticker(SgTextSticker sticker) async {
    final sender = widget.onSendSticker;
    if (sender == null) return;
    await sender(sticker.phrase, sticker.styleId);
    if (mounted) Navigator.of(context).maybePop();
  }

  void _toggleReaction(String reaction) {
    setState(() {
      _previewReaction = reaction;
      final valid = sgIsStickerReaction(reaction)
          ? reaction
          : (sgNormalizeReaction(reaction) ?? '');
      if (valid.isEmpty) return;
      if (_favourites.contains(valid)) {
        _favourites.remove(valid);
      } else if (_favourites.length < 32) {
        _favourites.add(valid);
      }
    });
  }

  Future<void> _saveFavourites() async {
    final l10n = SgLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await widget.backend.saveReactionFavourites(
        _favourites,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.expressionsReactionSaved;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.expressionsError;
      });
    }
  }

  Future<void> _setAllowed(List<String>? reactions) async {
    setState(() => _busy = true);
    try {
      await widget.backend.saveAllowedReactions(widget.chatId, reactions);
      final allowed = await widget.backend.loadAllowedReactions(widget.chatId);
      if (!mounted) return;
      setState(() {
        _allowed = allowed == null ? null : List<String>.of(allowed);
        _busy = false;
      });
    } on Object {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggleAllowed(String reaction) {
    final current = List<String>.of(_allowed ?? _favourites);
    if (current.contains(reaction)) {
      current.remove(reaction);
    } else {
      current.add(reaction);
    }
    unawaited(_setAllowed(current));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return SgBottomSheet(
      key: const ValueKey('sg-expressions-sheet'),
      title: l10n.expressionsSheetTitle,
      child: _body(context, l10n, theme),
    );
  }

  Widget _body(
    BuildContext context,
    SgLocalizations l10n,
    SgTokenTheme theme,
  ) {
    switch (_status) {
      case SgExpressionsStatus.loading:
        return Padding(
          key: const ValueKey('sg-expressions-loading'),
          padding: sgExpressionPadding(),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.card),
              SizedBox(height: 8),
              SgSkeleton(variant: SgSkeletonVariant.card),
            ],
          ),
        );
      case SgExpressionsStatus.offline:
        return SgChatStatePanel(
          key: const ValueKey('sg-expressions-offline'),
          title: l10n.expressionsOffline,
          actionLabel: l10n.expressionsRetry,
          actionKey: const ValueKey('sg-expressions-retry'),
          onAction: () => unawaited(_load()),
        );
      case SgExpressionsStatus.permissionDenied:
      case SgExpressionsStatus.error:
        return SgChatStatePanel(
          key: const ValueKey('sg-expressions-error'),
          title: l10n.expressionsError,
          actionLabel: l10n.expressionsRetry,
          actionKey: const ValueKey('sg-expressions-retry'),
          onAction: () => unawaited(_load()),
        );
      case SgExpressionsStatus.empty:
      case SgExpressionsStatus.ready:
        break;
    }
    final favouriteStickers = _stickers
        .where((sticker) => sticker.favourite)
        .toList(growable: false);
    final allowedSet = _allowed;
    final allowedChoices = <String>{
      ..._favourites,
      for (final sticker in _stickers) sgStickerReactionToken(sticker.id),
    }.toList(growable: false);
    return SingleChildScrollView(
      key: const ValueKey('sg-expressions-content'),
      padding: EdgeInsets.only(bottom: SgTokens.space[3]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SgBidiText(
            l10n.expressionsStickerSection,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: theme.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgTextField(
            key: const ValueKey('sg-sticker-phrase'),
            controller: _phrase,
            hintText: l10n.expressionsStickerPhraseHint,
            maxLength: sgTextStickerMaxChars,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.expressionsStickerPreview,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.text2),
          ),
          SizedBox(height: SgTokens.space[1]),
          Container(
            key: const ValueKey('sg-sticker-preview'),
            width: double.infinity,
            padding: EdgeInsets.all(SgTokens.space[2]),
            decoration: BoxDecoration(
              color: theme.bg,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(color: theme.line),
            ),
            child: SgStickerText(
              phrase: _phrase.text.trim().isEmpty
                  ? l10n.expressionsStickerSection
                  : _phrase.text.trim(),
              styleId: _styleId,
            ),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.expressionsStickerStyle,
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
                SgPressable(
                  key: ValueKey('sg-sticker-style-${style.id}'),
                  semanticLabel: style.id,
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['chip']!,
                  ),
                  onTap: () => setState(() => _styleId = style.id),
                  builder: (context, state) => Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: SgTokens.space[1],
                      vertical: SgTokens.space[0],
                    ),
                    decoration: BoxDecoration(
                      color: _styleId == style.id ? theme.s2 : theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['chip']!,
                      ),
                      border: Border.all(
                        color: _styleId == style.id
                            ? theme.accentFill
                            : theme.line,
                        width: _styleId == style.id ? 2 : 1,
                      ),
                    ),
                    child: SgStickerText(
                      phrase: sgContainsArabicScript(_phrase.text)
                          ? 'اب'
                          : 'Aa',
                      styleId: style.id,
                      fontSize: 16,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: [
              SgPrimaryButton(
                key: const ValueKey('sg-sticker-save'),
                label: l10n.expressionsStickerSave,
                loading: _busy,
                onPressed: _busy ? null : () => unawaited(_saveSticker()),
              ),
              SgTonalButton(
                key: const ValueKey('sg-sticker-send'),
                label: l10n.expressionsStickerSend,
                icon: 'paper-plane-tilt',
                onPressed: _busy ? null : () => unawaited(_saveSticker(send: true)),
              ),
            ],
          ),
          if (_message != null) ...[
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              _message!,
              key: const ValueKey('sg-expressions-message'),
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: theme.text2),
            ),
          ],
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(
            l10n.expressionsStickerFavourites,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: theme.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          if (_stickers.isEmpty)
            SgBidiText(
              l10n.expressionsStickerEmpty,
              key: const ValueKey('sg-sticker-empty'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: theme.text2),
            )
          else
            Column(
              key: const ValueKey('sg-sticker-list'),
              children: [
                for (final sticker in _stickers)
                  Padding(
                    key: ValueKey('sg-sticker-${sticker.id}'),
                    padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                    child: Container(
                      padding: EdgeInsets.all(SgTokens.space[1]),
                      decoration: BoxDecoration(
                        color: theme.s1,
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['card']!,
                        ),
                        border: Border.all(color: theme.line),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SgStickerText(
                              phrase: sticker.phrase,
                              styleId: sticker.styleId,
                              fontSize: 20,
                              textAlign: TextAlign.start,
                            ),
                          ),
                          SgIconButton(
                            key: ValueKey('sg-sticker-fav-${sticker.id}'),
                            icon: 'star',
                            semanticLabel: sticker.favourite
                                ? l10n.expressionsStickerUnfavourite
                                : l10n.expressionsStickerFavourite,
                            selected: sticker.favourite,
                            onPressed: _busy
                                ? null
                                : () => unawaited(
                                    _toggleStickerFavourite(sticker),
                                  ),
                          ),
                          if (widget.onSendSticker != null)
                            SgIconButton(
                              key: ValueKey('sg-sticker-use-${sticker.id}'),
                              icon: 'paper-plane-tilt',
                              semanticLabel: l10n.expressionsStickerSend,
                              onPressed: _busy
                                  ? null
                                  : () => unawaited(
                                      _sendSavedSticker(sticker),
                                    ),
                            ),
                          SgIconButton(
                            key: ValueKey('sg-sticker-delete-${sticker.id}'),
                            icon: 'trash',
                            semanticLabel: l10n.expressionsStickerDelete,
                            onPressed: _busy
                                ? null
                                : () => unawaited(_deleteSticker(sticker)),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (favouriteStickers.isEmpty)
                  SgBidiText(
                    l10n.expressionsStickerEmpty,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.text2),
                  ),
              ],
            ),
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(
            l10n.expressionsReactionsSection,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: theme.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.expressionsReactionsHint,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.expressionsReactionFavourites,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.text2),
          ),
          Wrap(
            key: const ValueKey('sg-reaction-favourites'),
            spacing: SgTokens.space[0],
            runSpacing: SgTokens.space[0],
            children: [
              for (final reaction in _favourites)
                SgChip(
                  key: ValueKey('sg-reaction-fav-$reaction'),
                  label: sgReactionDisplayText(
                    reaction,
                    <String, SgTextSticker>{
                      for (final sticker in _stickers) sticker.id: sticker,
                    },
                  ),
                  selected: allowedSet == null || allowedSet.contains(reaction),
                  onSelected: (_) => _toggleReaction(reaction),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          Center(
            child: AnimatedSwitcher(
              key: const ValueKey('sg-reaction-preview'),
              duration: SgTokens.motion.standard,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Container(
                key: ValueKey('sg-reaction-preview-${_previewReaction ?? 'none'}'),
                padding: EdgeInsets.symmetric(
                  horizontal: SgTokens.space[2],
                  vertical: SgTokens.space[1],
                ),
                decoration: BoxDecoration(
                  color: theme.s2,
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['chip']!,
                  ),
                ),
                child: SgBidiText(
                  _previewReaction == null
                      ? l10n.expressionsStickerPreview
                      : (_previewReaction!.startsWith('sticker:')
                            ? sgReactionDisplayText(
                                _previewReaction!,
                                <String, SgTextSticker>{
                                  for (final sticker in _stickers)
                                    sticker.id: sticker,
                                },
                              )
                            : _previewReaction!),
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: theme.text),
                ),
              ),
            ),
          ),
          SizedBox(height: SgTokens.space[1]),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: SgTokens.space[10]),
            child: SingleChildScrollView(
              child: Wrap(
                key: const ValueKey('sg-reaction-catalog'),
                spacing: SgTokens.space[0],
                runSpacing: SgTokens.space[0],
                children: [
                  for (final emoji in _catalog)
                    SgChip(
                      key: ValueKey('sg-reaction-pick-$emoji'),
                      label: emoji,
                      selected: _favourites.contains(emoji),
                      onSelected: (_) => _toggleReaction(emoji),
                    ),
                  for (final sticker in _stickers)
                    SgChip(
                      key: ValueKey('sg-reaction-sticker-${sticker.id}'),
                      label: sgReactionDisplayText(
                        sgStickerReactionToken(sticker.id),
                        <String, SgTextSticker>{sticker.id: sticker},
                      ),
                      selected: _favourites.contains(
                        sgStickerReactionToken(sticker.id),
                      ),
                      onSelected: (_) =>
                          _toggleReaction(sgStickerReactionToken(sticker.id)),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgPrimaryButton(
            key: const ValueKey('sg-reaction-save-favourites'),
            label: l10n.expressionsStickerSave,
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_saveFavourites()),
          ),
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(
            l10n.expressionsReactionAllowed,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: theme.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: [
              for (final reaction in allowedChoices)
                SgChip(
                  key: ValueKey('sg-reaction-allowed-$reaction'),
                  label: sgReactionDisplayText(
                    reaction,
                    <String, SgTextSticker>{
                      for (final sticker in _stickers) sticker.id: sticker,
                    },
                  ),
                  selected: allowedSet != null && allowedSet.contains(reaction),
                  onSelected: _busy ? null : (_) => _toggleAllowed(reaction),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: [
              SgTonalButton(
                key: const ValueKey('sg-reaction-allowed-default'),
                label: l10n.expressionsReactionAllowedDefault,
                onPressed: _busy
                    ? null
                    : () => unawaited(
                        _setAllowed(sgDefaultReactionFavourites),
                      ),
              ),
              SgTonalButton(
                key: const ValueKey('sg-reaction-allowed-clear'),
                label: l10n.expressionsReactionAllowedClear,
                onPressed: _busy ? null : () => unawaited(_setAllowed(null)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens the SCR-205 shared chat theme proposal sheet. SG:SCR-205
Future<void> showSgSharedThemeSheet(
  BuildContext context, {
  required SgExpressionsBackend backend,
  required String chatId,
  Future<void> Function()? onThemeChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SgSharedThemeSheet(
      backend: backend,
      chatId: chatId,
      onThemeChanged: onThemeChanged,
    ),
  );
}

class SgSharedThemeSheet extends StatefulWidget {
  const SgSharedThemeSheet({
    super.key,
    required this.backend,
    required this.chatId,
    this.onThemeChanged,
  });

  final SgExpressionsBackend backend;
  final String chatId;
  final Future<void> Function()? onThemeChanged;

  @override
  State<SgSharedThemeSheet> createState() => _SgSharedThemeSheetState();
}

class _SgSharedThemeSheetState extends State<SgSharedThemeSheet> {
  SgExpressionsStatus _status = SgExpressionsStatus.loading;
  String _mode = sgSharedThemeAsk;
  bool _globalScope = false;
  List<SgSharedThemeProposal> _proposals = const <SgSharedThemeProposal>[];
  SgSharedThemeProposal? _active;
  String _wallpaperId = sgWallpaperDefaultId;
  String _accentId = SgTokens.accents.keys.first;
  String _bubbleStyle = sgBubbleStyleToWire(SgChatBubbleStyle.rounded);
  bool _appearancePerChat = false;
  String? _message;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _status = SgExpressionsStatus.loading;
      _message = null;
    });
    try {
      final mode = await widget.backend.sharedThemeModeFor(
        _globalScope ? '' : widget.chatId,
      );
      final proposals = await widget.backend.loadThemeProposals(widget.chatId);
      final active = await widget.backend.activeSharedTheme(widget.chatId);
      final appearance = await widget.backend.loadAppearance(widget.chatId);
      if (!mounted) return;
      setState(() {
        _mode = mode;
        _proposals = proposals;
        _active = active;
        _appearancePerChat = appearance.perChat;
        if (appearance.perChat) {
          _wallpaperId = appearance.effectiveWallpaperId;
          _accentId = appearance.effectiveAccentId ?? _accentId;
          _bubbleStyle = appearance.effectiveBubbleStyleId;
        }
        _status = SgExpressionsStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _status = sgExpressionsIsOffline(error)
            ? SgExpressionsStatus.offline
            : SgExpressionsStatus.error;
      });
    }
  }

  Future<void> _applyMode(String mode) async {
    setState(() => _busy = true);
    try {
      await widget.backend.saveSharedThemeMode(
        chatId: _globalScope ? null : widget.chatId,
        mode: mode,
      );
      final stored = await widget.backend.sharedThemeModeFor(
        _globalScope ? '' : widget.chatId,
      );
      if (!mounted) return;
      setState(() {
        _mode = stored;
        _busy = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = SgLocalizations.of(context).sharedThemeError;
      });
    }
  }

  Future<void> _propose() async {
    final l10n = SgLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await widget.backend.proposeSharedTheme(
        chatId: widget.chatId,
        wallpaperId: _wallpaperId,
        accentId: _accentId,
        bubbleStyle: sgBubbleStyleFromWire(_bubbleStyle),
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await _load();
    } on SgSharedThemeOffError {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _mode = sgSharedThemeOff;
        _message = l10n.sharedThemeOffMode;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.sharedThemeError;
      });
    }
  }

  Future<void> _decide(SgSharedThemeProposal proposal, bool accept) async {
    final l10n = SgLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await widget.backend.decideSharedTheme(
        proposal.id,
        accept: accept,
        decider: 'self',
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      await widget.onThemeChanged?.call();
      if (!mounted) return;
      setState(() => _busy = false);
      setState(() => _message = accept ? l10n.sharedThemeSaved : l10n.sharedThemeDeclinedMsg);
      await _load();
    } on SgThemeNotDeciderError {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.sharedThemeNotDecider;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.sharedThemeError;
      });
    }
  }

  Future<void> _switchOff() async {
    final l10n = SgLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await widget.backend.switchOffSharedTheme(
        widget.chatId,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      await widget.onThemeChanged?.call();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.sharedThemeSwitchedOff;
      });
      await _load();
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = l10n.sharedThemeError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return SgBottomSheet(
      key: const ValueKey('sg-shared-theme-sheet'),
      title: l10n.sharedThemeTitle,
      child: _body(context, l10n, theme),
    );
  }

  Widget _body(
    BuildContext context,
    SgLocalizations l10n,
    SgTokenTheme theme,
  ) {
    switch (_status) {
      case SgExpressionsStatus.loading:
        return Padding(
          key: const ValueKey('sg-shared-theme-loading'),
          padding: sgExpressionPadding(),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.card),
              SizedBox(height: 8),
              SgSkeleton(variant: SgSkeletonVariant.card),
            ],
          ),
        );
      case SgExpressionsStatus.offline:
        return SgChatStatePanel(
          key: const ValueKey('sg-shared-theme-offline'),
          title: l10n.scheduledOffline,
          actionLabel: l10n.sharedThemeRetry,
          actionKey: const ValueKey('sg-shared-theme-retry'),
          onAction: () => unawaited(_load()),
        );
      case SgExpressionsStatus.permissionDenied:
      case SgExpressionsStatus.error:
        return SgChatStatePanel(
          key: const ValueKey('sg-shared-theme-error'),
          title: l10n.sharedThemeError,
          actionLabel: l10n.sharedThemeRetry,
          actionKey: const ValueKey('sg-shared-theme-retry'),
          onAction: () => unawaited(_load()),
        );
      case SgExpressionsStatus.empty:
      case SgExpressionsStatus.ready:
        break;
    }
    SgSharedThemeProposal? incoming;
    for (final proposal in _proposals) {
      if (proposal.isPending && proposal.proposedBy == 'other') {
        incoming = proposal;
        break;
      }
    }
    return SingleChildScrollView(
      key: const ValueKey('sg-shared-theme-content'),
      padding: EdgeInsets.only(bottom: SgTokens.space[3]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SgBidiText(
            l10n.sharedThemeIntro,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            l10n.sharedThemeMode,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: theme.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[1],
            children: [
              SgChip(
                key: const ValueKey('sg-theme-scope-chat'),
                label: l10n.chatFontScopeChat,
                selected: !_globalScope,
                onSelected: _busy
                    ? null
                    : (_) {
                        setState(() => _globalScope = false);
                        unawaited(_load());
                      },
              ),
              SgChip(
                key: const ValueKey('sg-theme-scope-global'),
                label: l10n.chatFontScopeGlobal,
                selected: _globalScope,
                onSelected: _busy
                    ? null
                    : (_) {
                        setState(() => _globalScope = true);
                        unawaited(_load());
                      },
              ),
            ],
          ),
          Wrap(
            spacing: SgTokens.space[1],
            children: [
              SgChip(
                key: const ValueKey('sg-theme-mode-ask'),
                label: l10n.sharedThemeModeAsk,
                selected: _mode == sgSharedThemeAsk,
                onSelected: _busy ? null : (_) => unawaited(_applyMode(sgSharedThemeAsk)),
              ),
              SgChip(
                key: const ValueKey('sg-theme-mode-auto'),
                label: l10n.sharedThemeModeAuto,
                selected: _mode == sgSharedThemeAutoContacts,
                onSelected: _busy ? null : (_) => unawaited(_applyMode(sgSharedThemeAutoContacts)),
              ),
              SgChip(
                key: const ValueKey('sg-theme-mode-off'),
                label: l10n.sharedThemeModeOff,
                selected: _mode == sgSharedThemeOff,
                onSelected: _busy ? null : (_) => unawaited(_applyMode(sgSharedThemeOff)),
              ),
            ],
          ),
          if (_mode == sgSharedThemeOff)
            Padding(
              key: const ValueKey('sg-theme-off-banner'),
              padding: EdgeInsets.only(top: SgTokens.space[1]),
              child: SgBanner(
                message: l10n.sharedThemeOffMode,
                icon: 'lock-key',
              ),
            ),
          if (incoming != null) ...[
            SizedBox(height: SgTokens.space[2]),
            Container(
              key: const ValueKey('sg-theme-incoming'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              decoration: BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                border: Border.all(color: theme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    l10n.sharedThemeIncoming,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: theme.text),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgBidiText(
                    '${_wallpaperLabel(l10n, incoming.wallpaperId)} · ${_accentLabel(incoming.accentId)} · ${_bubbleLabel(l10n, incoming.bubbleStyle)}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    children: [
                      SgPrimaryButton(
                        key: const ValueKey('sg-theme-accept'),
                        label: l10n.sharedThemeAccept,
                        onPressed: _busy
                            ? null
                            : () => unawaited(_decide(incoming!, true)),
                      ),
                      SgTonalButton(
                        key: const ValueKey('sg-theme-decline'),
                        label: l10n.sharedThemeDecline,
                        onPressed: _busy
                            ? null
                            : () => unawaited(_decide(incoming!, false)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (_active != null)
            Padding(
              key: const ValueKey('sg-theme-active'),
              padding: EdgeInsets.only(top: SgTokens.space[2]),
              child: SgBidiText(
                '${_wallpaperLabel(l10n, _active!.wallpaperId)} · ${_accentLabel(_active!.accentId)} · ${_bubbleLabel(l10n, _active!.bubbleStyle)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
              ),
            ),
          if (_active == null && _proposals.any((item) => item.isPending && item.proposedBy == 'self'))
            Padding(
              key: const ValueKey('sg-theme-pending'),
              padding: EdgeInsets.only(top: SgTokens.space[2]),
              child: SgBidiText(
                l10n.sharedThemePending,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
              ),
            ),
          if (_mode != sgSharedThemeOff) ...[
            SizedBox(height: SgTokens.space[3]),
            SgBidiText(
              l10n.sharedThemeWallpaper,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
            Wrap(
              spacing: SgTokens.space[1],
              runSpacing: SgTokens.space[1],
              children: [
                for (final preset in sgWallpaperPresets)
                  SgChip(
                    key: ValueKey('sg-theme-wallpaper-${preset.id}'),
                    label: _wallpaperLabel(l10n, preset.id),
                    selected: _wallpaperId == preset.id,
                    onSelected: (_) => setState(() => _wallpaperId = preset.id),
                  ),
              ],
            ),
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              l10n.sharedThemeAccent,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
            Wrap(
              spacing: SgTokens.space[1],
              runSpacing: SgTokens.space[1],
              children: [
                for (final entry in SgTokens.accents.values)
                  SgChip(
                    key: ValueKey('sg-theme-accent-${entry.id}'),
                    label: _accentLabel(entry.id),
                    selected: _accentId == entry.id,
                    onSelected: (_) => setState(() => _accentId = entry.id),
                  ),
              ],
            ),
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              l10n.sharedThemeBubbleStyle,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
            Wrap(
              spacing: SgTokens.space[1],
              children: [
                for (final style in SgChatBubbleStyle.values)
                  SgChip(
                    key: ValueKey(
                      'sg-theme-bubble-${sgBubbleStyleToWire(style)}',
                    ),
                    label: _bubbleLabel(l10n, sgBubbleStyleToWire(style)),
                    selected: _bubbleStyle == sgBubbleStyleToWire(style),
                    onSelected: (_) => setState(
                      () => _bubbleStyle = sgBubbleStyleToWire(style),
                    ),
                  ),
              ],
            ),
            SizedBox(height: SgTokens.space[2]),
            SgPrimaryButton(
              key: const ValueKey('sg-theme-propose'),
              label: l10n.sharedThemePropose,
              loading: _busy,
              onPressed: _busy ? null : () => unawaited(_propose()),
            ),
          ],
          if (_active != null || _appearancePerChat) ...[
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const ValueKey('sg-theme-switch-off'),
              label: l10n.sharedThemeSwitchOff,
              onPressed: _busy ? null : () => unawaited(_switchOff()),
            ),
          ],
          if (_message != null) ...[
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              _message!,
              key: const ValueKey('sg-shared-theme-message'),
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: theme.text2),
            ),
          ],
        ],
      ),
    );
  }

  String _wallpaperLabel(SgLocalizations l10n, String id) => switch (id) {
    'dusk_blur' => l10n.wallpaperDuskBlur,
    'harbor_blur' => l10n.wallpaperHarborBlur,
    'parchment_grain' => l10n.wallpaperParchmentGrain,
    'sabz_motif' => l10n.wallpaperSabzMotif,
    'amoled_dim' => l10n.wallpaperAmoledDim,
    _ => l10n.appearanceDefault,
  };

  String _accentLabel(String id) => switch (id) {
    'dawn' => 'Dawn',
    'ember' => 'Ember',
    'saffron' => 'Saffron',
    'rose' => 'Rose',
    'orchid' => 'Orchid',
    'indigo' => 'Indigo',
    'ocean' => 'Ocean',
    'teal' => 'Teal',
    'emerald' => 'Emerald',
    'forest' => 'Forest',
    _ => SgTokens.accents[id]?.name ?? id,
  };

  String _bubbleLabel(SgLocalizations l10n, String wire) =>
      switch (sgBubbleStyleFromWire(wire)) {
        SgChatBubbleStyle.rounded => l10n.sharedThemeBubbleRounded,
        SgChatBubbleStyle.compact => l10n.sharedThemeBubbleCompact,
        SgChatBubbleStyle.pill => l10n.sharedThemeBubblePill,
      };
}

/// Nastaliq message style section shown in the chat settings sheet: global
/// and per-chat pickers (STE-39). SG:EXP-09 STE-39
class SgNastaliqSettingsSection extends StatefulWidget {
  const SgNastaliqSettingsSection({
    super.key,
    required this.backend,
    required this.chatId,
    this.onChatStyleChanged,
  });

  final SgExpressionsBackend backend;
  final String chatId;
  final ValueChanged<SgNastaliqStyle>? onChatStyleChanged;

  @override
  State<SgNastaliqSettingsSection> createState() =>
      _SgNastaliqSettingsSectionState();
}

class _SgNastaliqSettingsSectionState extends State<SgNastaliqSettingsSection> {
  SgNastaliqStyle _global = SgNastaliqStyle.off;
  SgNastaliqStyle _chat = SgNastaliqStyle.off;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final global = await widget.backend.nastaliqStyleFor('');
      final chat = await widget.backend.nastaliqStyleFor(widget.chatId);
      if (!mounted) return;
      setState(() {
        _global = global;
        _chat = chat;
        _ready = true;
        _error = null;
      });
    } on Object {
      if (mounted) setState(() => _error = 'error');
    }
  }

  Future<void> _setGlobal(SgNastaliqStyle style) async {
    setState(() => _global = style);
    try {
      await widget.backend.saveNastaliqStyle(style: style);
    } on Object {
      if (mounted) setState(() => _error = 'error');
    }
  }

  Future<void> _setChat(SgNastaliqStyle style) async {
    setState(() => _chat = style);
    try {
      await widget.backend.saveNastaliqStyle(
        chatId: widget.chatId,
        style: style,
      );
      widget.onChatStyleChanged?.call(style);
    } on Object {
      if (mounted) setState(() => _error = 'error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    if (_error != null) {
      return Padding(
        key: const ValueKey('sg-nastaliq-error'),
        padding: EdgeInsets.symmetric(vertical: SgTokens.space[1]),
        child: SgBidiText(
          l10n.expressionsError,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: theme.text2),
        ),
      );
    }
    if (!_ready) {
      return const Padding(
        key: ValueKey('sg-nastaliq-loading'),
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SgSkeleton(variant: SgSkeletonVariant.listRow),
      );
    }
    return Column(
      key: const ValueKey('sg-nastaliq-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SgBidiText(
          l10n.chatFontNastaliq,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: theme.text),
        ),
        SizedBox(height: SgTokens.space[1]),
        SgBidiText(
          l10n.chatFontScopeGlobal,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: theme.text2),
        ),
        SgNastaliqPicker(
          key: const ValueKey('sg-nastaliq-global'),
          value: _global,
          onChanged: (style) => unawaited(_setGlobal(style)),
        ),
        SizedBox(height: SgTokens.space[1]),
        SgBidiText(
          l10n.chatFontScopeChat,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: theme.text2),
        ),
        SgNastaliqPicker(
          key: const ValueKey('sg-nastaliq-chat'),
          value: _chat,
          onChanged: (style) => unawaited(_setChat(style)),
        ),
        SizedBox(height: SgTokens.space[1]),
        SgBidiText(
          l10n.nastaliqFallbackNote,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: theme.text2),
        ),
      ],
    );
  }
}

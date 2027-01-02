// @summary Reaction picker sheet SCR-027: quick bar of six favourites, full emoji picker with meaning search in English, Urdu and Roman Urdu, recents and all states.
// SG:SCR-027 — reaction picker sheet with search by meaning, recents and quick favourites.
// SG:MSG-02 — double-tap reactions with a quick bar and mention-independent meaning search.
// SG:EXP-05 — sticker meaning search, emoji recents and skin-tone memory in the picker.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_emoji_search.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_messaging.dart';
import '../../../shared/sg_pressable.dart';

typedef SgReactionCatalogLoader = Future<List<SgEmojiMeaning>> Function();

Future<String?> showSgReactionPickerSheet(
  BuildContext context, {
  String? chosenEmoji,
  List<String> recents = const <String>[],
  SgReactionCatalogLoader? loader,
  SgEmojiPrefsStore? prefs,
  List<SgStickerMeaning> stickers = const <SgStickerMeaning>[],
  List<String> favourites = const <String>[],
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgReactionPickerSheet(
      chosenEmoji: chosenEmoji,
      recents: recents,
      loader: loader,
      prefs: prefs,
      stickers: stickers,
      favourites: favourites,
    ),
  );
}

class SgReactionPickerSheet extends StatefulWidget {
  const SgReactionPickerSheet({
    super.key,
    this.chosenEmoji,
    this.recents = const <String>[],
    this.loader,
    this.prefs,
    this.stickers = const <SgStickerMeaning>[],
    this.favourites = const <String>[],
  });

  final String? chosenEmoji;
  final List<String> recents;
  final SgReactionCatalogLoader? loader;

  /// Optional persisted recents and skin tone. SG:EXP-05
  final SgEmojiPrefsStore? prefs;

  /// Sticker meanings from installed packs. Empty until sticker packs arrive.
  /// SG:EXP-05
  final List<SgStickerMeaning> stickers;

  /// Custom reaction favourites from MSG-29. Empty keeps the default quick bar.
  final List<String> favourites;

  @override
  State<SgReactionPickerSheet> createState() => _SgReactionPickerSheetState();
}

class _SgReactionPickerSheetState extends State<SgReactionPickerSheet> {
  final TextEditingController _search = TextEditingController();
  List<SgEmojiMeaning> _catalog = const <SgEmojiMeaning>[];
  bool _loading = true;
  Object? _error;
  List<String> _recents = const <String>[];
  SgEmojiSkinTone _skinTone = SgEmojiSkinTone.defaultTone;

  @override
  void initState() {
    super.initState();
    _recents = List<String>.of(widget.recents);
    unawaited(_loadPrefs());
    unawaited(_load());
  }

  /// Loads remembered recents and skin tone without blocking the picker.
  /// SG:EXP-05
  Future<void> _loadPrefs() async {
    final prefs = widget.prefs;
    if (prefs == null) return;
    try {
      final storedRecents = await prefs.loadRecents();
      final storedTone = await prefs.loadSkinTone();
      if (!mounted) return;
      setState(() {
        if (storedRecents.isNotEmpty) _recents = storedRecents;
        _skinTone = storedTone;
      });
    } on Object {
      // Stored preferences are best effort; the picker still works.
    }
  }

  Future<void> _selectSkinTone(SgEmojiSkinTone tone) async {
    setState(() => _skinTone = tone);
    final prefs = widget.prefs;
    if (prefs == null) return;
    try {
      await prefs.saveSkinTone(tone);
    } on Object {
      // The remembered tone is best effort.
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loader = widget.loader;
      final catalog = loader == null
          ? sgEmojiCatalog
          : await loader();
      if (!mounted) return;
      setState(() {
        _catalog = List<SgEmojiMeaning>.of(catalog);
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _pick(String emoji) {
    final toned = sgApplySkinTone(emoji, _skinTone);
    final next = sgRecordEmojiRecent(_recents, toned);
    _recents = next;
    final prefs = widget.prefs;
    if (prefs != null) {
      unawaited(prefs.saveRecents(next).catchError((Object _) {}));
    }
    Navigator.of(context).pop(toned);
  }

  Widget _emojiCell(String emoji, {Key? key, String? display}) {
    final theme = SgTheme.of(context);
    final chosen = widget.chosenEmoji == emoji;
    final shown = display ?? emoji;
    return SizedBox.square(
      dimension: SgTokens.target.min,
      child: SgPressable(
        key: key ?? ValueKey('sg-reaction-emoji-$emoji'),
        onTap: () => _pick(emoji),
        semanticLabel: emoji,
        borderRadius: BorderRadius.circular(SgTokens.target.min),
        builder: (context, state) {
          final pressed = state == SgPressableState.pressed;
          return Center(
            child: Container(
              width: SgTokens.component.reactionVisual,
              height: SgTokens.component.reactionVisual,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: pressed
                    ? theme.s3
                    : chosen
                    ? theme.accentFill.withValues(
                        alpha: SgTokens.opacity.softTint,
                      )
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: chosen
                    ? Border.all(
                        color: theme.accentFill,
                        width: SgTokens.component.focusRingWidth,
                      )
                    : null,
              ),
              child: Text(
                shown,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: SgTokens.space[4],
                  color: theme.text,
                ),
                textDirection: TextDirection.ltr,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _strip(List<String> emojis, {required String keyPrefix}) => Wrap(
    spacing: SgTokens.space[0],
    runSpacing: SgTokens.space[0],
    children: [
      for (final emoji in emojis)
        _emojiCell(emoji, key: ValueKey('$keyPrefix-$emoji')),
    ],
  );

  Widget _sectionTitle(String text) => Padding(
    padding: EdgeInsets.only(
      top: SgTokens.space[2],
      bottom: SgTokens.space[0],
    ),
    child: SgBidiText(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: SgTheme.of(context).text2,
        fontWeight: FontWeight.w600,
      ),
      direction: Directionality.of(context),
    ),
  );

  Widget _body(SgLocalizations l10n) {
    final theme = SgTheme.of(context);
    if (_loading) {
      return Padding(
        key: const ValueKey('sg-reaction-loading'),
        padding: EdgeInsets.symmetric(vertical: SgTokens.space[2]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SgSkeleton(variant: SgSkeletonVariant.listRow),
            SgSkeleton(variant: SgSkeletonVariant.listRow),
          ],
        ),
      );
    }
    final error = _error;
    if (error != null) {
      return Padding(
        key: const ValueKey('sg-reaction-error'),
        padding: EdgeInsets.symmetric(vertical: SgTokens.space[3]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgBidiText(
              l10n.reactionError,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: theme.text,
              ),
              textAlign: TextAlign.center,
              direction: Directionality.of(context),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgGhostButton(
              key: const ValueKey('sg-reaction-retry'),
              label: l10n.reactionRetry,
              onPressed: _load,
            ),
          ],
        ),
      );
    }
    final results = sgSearchEmojisIn(_catalog, _search.text);
    return Column(
      key: const ValueKey('sg-reaction-picker-body'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(l10n.reactionQuickFavourites),
        SgReactionBar(
          key: const ValueKey('sg-reaction-quick'),
          emojis: widget.favourites.isEmpty
              ? sgQuickReactionEmojis
              : widget.favourites.take(6).toList(growable: false),
          chosenEmoji: widget.chosenEmoji,
          semanticLabel: l10n.reactionQuickFavourites,
          onReact: _pick,
        ),
        if (_recents.isNotEmpty) ...[
          _sectionTitle(l10n.reactionRecents),
          Semantics(
            label: l10n.reactionRecents,
            container: true,
            child: _strip(_recents, keyPrefix: 'sg-reaction-recent'),
          ),
        ],
        SizedBox(height: SgTokens.space[1]),
        _skinToneRow(l10n),
        SizedBox(height: SgTokens.space[1]),
        TextField(
          key: const ValueKey('sg-reaction-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: theme.text),
          cursorColor: theme.accentFill,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: theme.s2,
            hintText: l10n.reactionSearchHint,
            hintStyle: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: theme.text2),
            prefixIcon: Padding(
              padding: EdgeInsets.all(SgTokens.space[1]),
              child: SgIcon(
                'magnifying-glass',
                size: SgTokens.space[5],
                color: theme.text2,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: SgTokens.space[2],
              vertical: SgTokens.space[1],
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
              borderSide: BorderSide(color: theme.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
              borderSide: BorderSide(color: theme.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
              borderSide: BorderSide(
                color: theme.accentFill,
                width: SgTokens.component.focusRingWidth,
              ),
            ),
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        if (results.isEmpty)
          Padding(
            key: const ValueKey('sg-reaction-empty'),
            padding: EdgeInsets.symmetric(vertical: SgTokens.space[3]),
            child: SgBidiText(
              l10n.reactionSearchEmpty,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: theme.text2),
              textAlign: TextAlign.center,
              direction: Directionality.of(context),
            ),
          )
        else
          Wrap(
            key: const ValueKey('sg-reaction-grid'),
            spacing: SgTokens.space[0],
            runSpacing: SgTokens.space[0],
            children: [
              for (final entry in results)
                _emojiCell(
                  entry.emoji,
                  key: ValueKey('sg-reaction-result-${entry.emoji}'),
                  display: sgApplySkinTone(entry.emoji, _skinTone),
                ),
            ],
          ),
        SizedBox(height: SgTokens.space[2]),
        _stickerSection(l10n),
      ],
    );
  }

  /// Six skin-tone choices; the remembered one is saved when picked.
  /// SG:EXP-05
  Widget _skinToneRow(SgLocalizations l10n) {
    final theme = SgTheme.of(context);
    String labelFor(SgEmojiSkinTone tone) => switch (tone) {
      SgEmojiSkinTone.defaultTone => l10n.skinToneDefault,
      SgEmojiSkinTone.light => l10n.skinToneLight,
      SgEmojiSkinTone.mediumLight => l10n.skinToneMediumLight,
      SgEmojiSkinTone.medium => l10n.skinToneMedium,
      SgEmojiSkinTone.mediumDark => l10n.skinToneMediumDark,
      SgEmojiSkinTone.dark => l10n.skinToneDark,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(l10n.skinToneLabel),
        Wrap(
          key: const ValueKey('sg-skin-tone-row'),
          spacing: SgTokens.space[0],
          children: [
            for (final tone in SgEmojiSkinTone.values)
              Semantics(
                selected: _skinTone == tone,
                button: true,
                label: '${l10n.skinToneLabel}: ${labelFor(tone)}',
                child: SgPressable(
                  key: ValueKey('sg-skin-tone-${tone.wireValue}'),
                  semanticLabel: labelFor(tone),
                  onTap: () => unawaited(_selectSkinTone(tone)),
                  borderRadius: BorderRadius.circular(SgTokens.target.min),
                  builder: (context, state) {
                    final selected = _skinTone == tone;
                    return Container(
                      width: SgTokens.target.min,
                      height: SgTokens.target.min,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? theme.accentFill.withValues(
                                alpha: SgTokens.opacity.softTint,
                              )
                            : Colors.transparent,
                        border: selected
                            ? Border.all(
                                color: theme.accentFill,
                                width: SgTokens.component.focusRingWidth,
                              )
                            : null,
                      ),
                      child: Text(
                        sgApplySkinTone('👍', tone),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: theme.text),
                        textDirection: TextDirection.ltr,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Sticker results by meaning. Sticker packs arrive in P08; until then the
  /// section shows an honest empty state. SG:EXP-05
  Widget _stickerSection(SgLocalizations l10n) {
    final theme = SgTheme.of(context);
    final stickers = sgSearchStickersIn(widget.stickers, _search.text);
    return Column(
      key: const ValueKey('sg-sticker-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(l10n.stickerSection),
        if (stickers.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: SgTokens.space[2]),
            child: SgBidiText(
              l10n.stickerEmpty,
              key: const ValueKey('sg-sticker-empty'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: theme.text2),
              direction: Directionality.of(context),
            ),
          )
        else
          Wrap(
            key: const ValueKey('sg-sticker-results'),
            spacing: SgTokens.space[0],
            runSpacing: SgTokens.space[0],
            children: [
              for (final sticker in stickers)
                SizedBox.square(
                  dimension: SgTokens.target.min,
                  child: SgPressable(
                    key: ValueKey('sg-sticker-${sticker.id}'),
                    semanticLabel: sticker.romanUrdu.isEmpty
                        ? sticker.english.join(', ')
                        : sticker.romanUrdu.first,
                    onTap: () {
                      final prefs = widget.prefs;
                      if (prefs != null) {
                        final next = sgRecordEmojiRecent(
                          _recents,
                          sticker.preview,
                        );
                        unawaited(
                          prefs.saveRecents(next).catchError((Object _) {}),
                        );
                      }
                      Navigator.of(context).pop(sticker.preview);
                    },
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['button']!,
                    ),
                    builder: (context, state) => Center(
                      child: Text(
                        sticker.preview,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontSize: SgTokens.space[4]),
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgBottomSheet(
      title: l10n.reactionPickerTitle,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.reactionClose,
      semanticLabel: l10n.reactionPickerTitle,
      child: SingleChildScrollView(
        key: const ValueKey('sg-reaction-picker'),
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[3],
          0,
          SgTokens.space[3],
          SgTokens.space[3],
        ),
        child: _body(l10n),
      ),
    );
  }
}

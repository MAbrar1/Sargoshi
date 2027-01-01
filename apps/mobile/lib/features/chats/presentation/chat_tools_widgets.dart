// @summary Chat tool widgets for P07A-S03 and P07A-S04: rich text view, receipt glyph and timeline sheet, link preview card, typing indicator, quote block, contact card bubble, silent-send sheet, quote selection sheet and contact picker.
// SG:MSG-06 — single compact receipt glyph with a long-press timeline sheet.
// SG:MSG-07 SG:MSG-33 — animated typing dots with the person name, max two names in groups.
// SG:MSG-08 — link preview card, collapsed unsafe card and loading state.
// SG:MSG-19 — contact card bubble with QR image and chosen fields.
// SG:MSG-20 — rich text spans: bold, italic, monospace, strikethrough, quote and spoiler.
// SG:MSG-21 — silent send quick toggle sheet.
// SG:MSG-14 — quote selection sheet and quote block with the original context link.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_conversation_signals.dart';
import '../../../data/sg_message_tools.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../../../shared/sg_qr.dart';
import '../application/sg_chat_controller.dart';

/// Renders rich text spans with revealable spoilers. SG:MSG-20
class SgRichTextView extends StatefulWidget {
  const SgRichTextView({
    super.key,
    required this.text,
    required this.style,
    this.enabled = true,
    this.color,
  });

  final String text;
  final TextStyle? style;
  final bool enabled;
  final Color? color;

  @override
  State<SgRichTextView> createState() => _SgRichTextViewState();
}

class _SgRichTextViewState extends State<SgRichTextView> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final base = widget.style ?? Theme.of(context).textTheme.bodyMedium;
    final blocks = sgParseRichText(widget.text, enabled: widget.enabled);
    final hasSpoiler = blocks.any(
      (block) => block.spans.any(
        (span) => span.styles.contains(SgInlineStyle.spoiler),
      ),
    );
    final children = <Widget>[];
    for (final block in blocks) {
      final spans = <InlineSpan>[];
      for (final span in block.spans) {
        var spanStyle = base;
        if (span.styles.contains(SgInlineStyle.bold)) {
          spanStyle = spanStyle?.copyWith(fontWeight: FontWeight.w700);
        }
        if (span.styles.contains(SgInlineStyle.italic)) {
          spanStyle = spanStyle?.copyWith(fontStyle: FontStyle.italic);
        }
        if (span.styles.contains(SgInlineStyle.monospace)) {
          spanStyle = spanStyle?.copyWith(fontFamily: 'monospace');
        }
        if (span.styles.contains(SgInlineStyle.strikethrough)) {
          spanStyle = spanStyle?.copyWith(
            decoration: TextDecoration.lineThrough,
          );
        }
        if (span.styles.contains(SgInlineStyle.spoiler) && !_revealed) {
          spans.add(
            TextSpan(
              text: '••••',
              style: spanStyle?.copyWith(color: theme.text2),
            ),
          );
        } else {
          spans.add(TextSpan(text: span.text, style: spanStyle));
        }
      }
      final paragraph = Text.rich(
        TextSpan(children: spans),
        textDirection: Directionality.of(context),
      );
      children.add(
        block.quote
            ? Container(
                key: ValueKey('sg-rich-quote-${children.length}'),
                margin: EdgeInsets.symmetric(vertical: SgTokens.space[0]),
                padding: EdgeInsetsDirectional.only(
                  start: SgTokens.space[2],
                ),
                decoration: BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(
                      color: theme.accentFill,
                      width: SgTokens.component.composerContextBar,
                    ),
                  ),
                ),
                child: paragraph,
              )
            : paragraph,
      );
    }
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
    if (!hasSpoiler) return content;
    final l10n = SgLocalizations.of(context);
    final actionLabel = _revealed
        ? l10n.richSpoilerHide
        : l10n.richSpoilerReveal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        content,
        SgPressable(
          key: const ValueKey('sg-rich-spoiler-toggle'),
          semanticLabel: actionLabel,
          minHeight: SgTokens.target.min,
          onTap: () => setState(() => _revealed = !_revealed),
          builder: (context, state) => Text(
            actionLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: theme.accentFill,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Icon and colour for one receipt glyph. SG:MSG-06
(String, String) _glyphVisual(
  SgLocalizations l10n,
  SgReceiptGlyph glyph,
) => switch (glyph) {
  SgReceiptGlyph.undo => ('clock-countdown', l10n.chatStatusUndo),
  SgReceiptGlyph.pending => ('clock-countdown', l10n.chatStatusPending),
  SgReceiptGlyph.sent => ('seal-check', l10n.chatStatusSent),
  SgReceiptGlyph.delivered => ('cloud-check', l10n.chatStatusDelivered),
  SgReceiptGlyph.read => ('list-checks', l10n.chatStatusRead),
  SgReceiptGlyph.failed => ('shield-warning', l10n.chatStatusFailed),
  SgReceiptGlyph.cancelled => ('shield-warning', l10n.chatStatusCancelled),
};

/// Single compact receipt glyph. Long-press opens the timeline. SG:MSG-06
class SgReceiptGlyphView extends StatelessWidget {
  const SgReceiptGlyphView({
    super.key,
    required this.glyph,
    required this.onLongPress,
  });

  final SgReceiptGlyph glyph;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final visual = _glyphVisual(l10n, glyph);
    final failed =
        glyph == SgReceiptGlyph.failed || glyph == SgReceiptGlyph.cancelled;
    return Semantics(
      label: visual.$2,
      button: true,
      child: GestureDetector(
        key: ValueKey('sg-receipt-glyph-${glyph.name}'),
        behavior: HitTestBehavior.opaque,
        onLongPress: onLongPress,
        child: Padding(
          padding: EdgeInsets.all(SgTokens.space[0]),
          child: SgIcon(
            visual.$1,
            size: SgTokens.component.bubbleIcon,
            color: failed ? theme.danger : theme.text2,
          ),
        ),
      ),
    );
  }
}

String sgReceiptLabel(SgLocalizations l10n, SgReceiptLabel label) =>
    switch (label) {
      SgReceiptLabel.sent => l10n.chatReceiptSent,
      SgReceiptLabel.delivered => l10n.chatReceiptDelivered,
      SgReceiptLabel.read => l10n.chatReceiptRead,
    };

/// Long-press receipt timeline sheet. SG:MSG-06
Future<void> showSgReceiptTimeline(
  BuildContext context, {
  required SgTimelineEntry entry,
  required SgSignalSettings settings,
}) {
  final l10n = SgLocalizations.of(context);
  final theme = SgTheme.of(context);
  final localizations = MaterialLocalizations.of(context);
  final events = sgReceiptTimeline(
    sentAtMs: entry.timeMs,
    deliveredAtMs: entry.deliveredAtMs,
    readAtMs: entry.readAtMs,
  );
  String time(int ms) => localizations.formatTimeOfDay(
    TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(ms)),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: l10n.chatDeliveryTimelineTitle,
      onClose: () => Navigator.of(sheetContext).pop(),
      closeLabel: l10n.chatMenuClose,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[3],
          0,
          SgTokens.space[3],
          SgTokens.space[3],
        ),
        child: Column(
          key: const ValueKey('sg-receipt-timeline'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final event in events)
              Padding(
                padding: EdgeInsets.symmetric(vertical: SgTokens.space[1]),
                child: Row(
                  children: [
                    Expanded(
                      child: SgBidiText(
                        sgReceiptLabel(l10n, event.label),
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: theme.text),
                      ),
                    ),
                    SgBidiText(
                      time(event.atMs),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    ),
                  ],
                ),
              ),
            if (!settings.showDelivered || !settings.showRead)
              Padding(
                padding: EdgeInsets.only(top: SgTokens.space[2]),
                child: SgBidiText(
                  l10n.chatReceiptNotShown,
                  key: const ValueKey('sg-receipt-hidden-note'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Link preview card with loading, unsafe collapsed and expanded states. SG:MSG-08
class SgLinkPreviewCard extends StatefulWidget {
  const SgLinkPreviewCard({
    super.key,
    required this.messageId,
    required this.url,
    required this.preview,
    required this.loading,
  });

  final String messageId;
  final String url;
  final SgLinkPreview? preview;
  final bool loading;

  @override
  State<SgLinkPreviewCard> createState() => _SgLinkPreviewCardState();
}

class _SgLinkPreviewCardState extends State<SgLinkPreviewCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final preview = widget.preview;
    if (widget.loading && preview == null) {
      return Padding(
        key: ValueKey('sg-link-preview-loading-${widget.messageId}'),
        padding: EdgeInsets.only(bottom: SgTokens.space[0]),
        child: SgSkeleton(variant: SgSkeletonVariant.card),
      );
    }
    if (preview == null) return const SizedBox.shrink();
    if (preview.unsafe && !_expanded) {
      return Padding(
        padding: EdgeInsets.only(bottom: SgTokens.space[0]),
        child: SgPressable(
          key: ValueKey('sg-link-preview-unsafe-${widget.messageId}'),
          semanticLabel: l10n.chatLinkPreviewUnsafe,
          onTap: () => setState(() => _expanded = true),
          borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
          builder: (context, state) {
            final pressed = state == SgPressableState.pressed;
            return Container(
              padding: EdgeInsets.all(SgTokens.space[2]),
              decoration: BoxDecoration(
                color: pressed ? theme.s3 : theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
                border: Border.all(color: theme.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SgIcon(
                    'shield-warning',
                    size: SgTokens.space[4],
                    color: theme.warning,
                  ),
                  SizedBox(width: SgTokens.space[1]),
                  Flexible(
                    child: SgBidiText(
                      l10n.chatLinkPreviewUnsafe,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }
    final safeUrl = sgStripTrackingParams(widget.url);
    return Padding(
      key: ValueKey('sg-link-preview-${widget.messageId}'),
      padding: EdgeInsets.only(bottom: SgTokens.space[0]),
      child: Container(
        padding: EdgeInsets.all(SgTokens.space[2]),
        decoration: BoxDecoration(
          color: theme.s1,
          borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
          border: Border.all(color: theme.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (preview.title.isNotEmpty)
              SgBidiText(
                preview.title,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            if (preview.description.isNotEmpty)
              SgBidiText(
                preview.description,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            SgBidiText(
              preview.unsafe ? safeUrl : (preview.site.isEmpty ? safeUrl : preview.site),
              key: ValueKey('sg-link-preview-site-${widget.messageId}'),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated typing and activity indicator bar. SG:MSG-07 SG:MSG-33
class SgTypingIndicatorBar extends StatefulWidget {
  const SgTypingIndicatorBar({
    super.key,
    required this.activities,
    required this.l10n,
  });

  final List<SgActiveActivity> activities;
  final SgLocalizations l10n;

  @override
  State<SgTypingIndicatorBar> createState() => _SgTypingIndicatorBarState();
}

class _SgTypingIndicatorBarState extends State<SgTypingIndicatorBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SgTokens.motion.standard,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.activities.isEmpty) return const SizedBox.shrink();
    final theme = SgTheme.of(context);
    final label = sgActivityLabel(widget.l10n, widget.activities);
    return Semantics(
      liveRegion: true,
      label: label,
      child: Container(
        key: const ValueKey('sg-typing-indicator'),
        width: double.infinity,
        color: theme.s1,
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[3],
          vertical: SgTokens.space[1],
        ),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: EdgeInsets.only(right: SgTokens.space[0]),
                      child: Opacity(
                        opacity: 0.3 + 0.7 * _dotPhase(i),
                        child: Container(
                          width: SgTokens.space[1],
                          height: SgTokens.space[1],
                          decoration: BoxDecoration(
                            color: theme.accentFill,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: SgTokens.space[1]),
            Expanded(
              child: SgBidiText(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _dotPhase(int index) {
    final value = (_controller.value + index / 3) % 1.0;
    return value < 0.5 ? value * 2 : (1 - value) * 2;
  }
}

/// Builds the activity line with at most two person names. SG:MSG-07 SG:MSG-33
String sgActivityLabel(
  SgLocalizations l10n,
  List<SgActiveActivity> activities,
) {
  if (activities.isEmpty) return '';
  final kind = activities.first.kind;
  final names = <String>[];
  for (final activity in activities) {
    if (activity.kind != kind) continue;
    if (!names.contains(activity.actor)) names.add(activity.actor);
  }
  if (names.isEmpty) return '';
  final extra = names.length > 2 ? names.length - 2 : 0;
  final first = names.first;
  final second = names.length > 1 ? names[1] : '';
  if (extra > 0) {
    return switch (kind) {
      SgActivityKind.typing => l10n.chatTypingMany(first, second, extra),
      SgActivityKind.recording =>
        l10n.chatRecordingMany(first, second, extra),
      SgActivityKind.choosingMedia =>
        l10n.chatChoosingMany(first, second, extra),
    };
  }
  if (names.length == 2) {
    return switch (kind) {
      SgActivityKind.typing => l10n.chatTypingTwo(first, second),
      SgActivityKind.recording => l10n.chatRecordingTwo(first, second),
      SgActivityKind.choosingMedia => l10n.chatChoosingTwo(first, second),
    };
  }
  return switch (kind) {
    SgActivityKind.typing => l10n.chatTypingOne(first),
    SgActivityKind.recording => l10n.chatRecordingOne(first),
    SgActivityKind.choosingMedia => l10n.chatChoosingOne(first),
  };
}

/// Quote block attached to a message. SG:MSG-14
class SgQuoteBlockView extends StatelessWidget {
  const SgQuoteBlockView({
    super.key,
    required this.messageId,
    required this.quoteText,
    required this.quoteChatId,
    required this.quoteMessageId,
  });

  final String messageId;
  final String quoteText;
  final String? quoteChatId;
  final String? quoteMessageId;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Container(
      key: ValueKey('sg-message-quote-$messageId'),
      margin: EdgeInsets.only(bottom: SgTokens.space[0]),
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[1],
      ),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        border: BorderDirectional(
          start: BorderSide(
            color: theme.accentFill,
            width: SgTokens.component.composerContextBar,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgIcon(
                'arrow-bend-up-right',
                size: SgTokens.component.bubbleIcon,
                color: theme.accentFill,
              ),
              SizedBox(width: SgTokens.space[0]),
              SgBidiText(
                l10n.chatQuoteLabel,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
              ),
            ],
          ),
          SgBidiText(
            quoteText,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            direction: Directionality.of(context),
          ),
          if (quoteMessageId != null)
            SgBidiText(
              '${l10n.chatQuoteLinkLabel}: ${quoteChatId ?? ''}/$quoteMessageId',
              key: ValueKey('sg-message-quote-link-$messageId'),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

/// Contact card message bubble with QR code. SG:MSG-19
class SgContactCardBubble extends ConsumerWidget {
  const SgContactCardBubble({
    super.key,
    required this.messageId,
    required this.rawBody,
  });

  final String messageId;
  final String rawBody;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final card = SgContactCard.decode(rawBody);
    if (card == null) {
      return SgBidiText(rawBody, key: ValueKey('sg-contact-card-raw-$messageId'));
    }
    return Container(
      key: ValueKey('sg-contact-card-$messageId'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgQrCode(
            key: ValueKey('sg-contact-qr-$messageId'),
            payload: card.qrPayload,
            size: SgTokens.space[9],
          ),
          SizedBox(width: SgTokens.space[2]),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SgBidiText(
                  l10n.chatContactCard,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
                ),
                if (card.showDisplayName && (card.displayName ?? '').isNotEmpty)
                  SgBidiText(
                    card.displayName!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                if (card.showUsername)
                  SgBidiText(
                    '@${card.username}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                  ),
                if (card.showBio && (card.bio ?? '').isNotEmpty)
                  SgBidiText(
                    card.bio!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                SgBidiText(
                  l10n.contactCardScan,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: theme.text2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Silent send quick toggle opened by long-pressing the send button. SG:MSG-21
Future<void> showSgSilentSendSheet(
  BuildContext context,
  SgChatController controller,
) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: l10n.silentSendTitle,
      onClose: () => Navigator.of(sheetContext).pop(),
      closeLabel: l10n.chatMenuClose,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[3],
          0,
          SgTokens.space[3],
          SgTokens.space[3],
        ),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Column(
            key: const ValueKey('sg-silent-send-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgToggle(
                key: const ValueKey('sg-silent-send-toggle'),
                value: controller.silentNext,
                explanation: l10n.silentSendLabel,
                semanticLabel: l10n.silentSendLabel,
                onChanged: controller.setSilentNext,
              ),
              SizedBox(height: SgTokens.space[2]),
              SgToggle(
                key: const ValueKey('sg-silent-send-remember'),
                value: controller.signals.silentSend,
                explanation: l10n.silentSendRemember,
                semanticLabel: l10n.silentSendRemember,
                onChanged: (value) =>
                    controller.setSilentSendRemembered(value),
              ),
              SizedBox(height: SgTokens.space[3]),
              SgTonalButton(
                key: const ValueKey('sg-silent-send-done'),
                label: l10n.chatMenuClose,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Selects part of a message to quote with long-press-drag handles. SG:MSG-14
Future<String?> showSgQuoteSelectionSheet(
  BuildContext context, {
  required SgTimelineEntry entry,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _QuoteSelectionSheet(entry: entry),
  );
}

class _QuoteSelectionSheet extends StatefulWidget {
  const _QuoteSelectionSheet({required this.entry});

  final SgTimelineEntry entry;

  @override
  State<_QuoteSelectionSheet> createState() => _QuoteSelectionSheetState();
}

class _QuoteSelectionSheetState extends State<_QuoteSelectionSheet> {
  String _selected = '';

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final text = sgPlainTextOf(widget.entry.text);
    return SgBottomSheet(
      title: l10n.chatQuoteSelectionTitle,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.chatMenuClose,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-quote-selection-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.chatQuoteSelectionHint,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[2]),
              Container(
                padding: EdgeInsets.all(SgTokens.space[2]),
                decoration: BoxDecoration(
                  color: theme.s1,
                  borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                  border: Border.all(color: theme.line),
                ),
                child: SelectionArea(
                  onSelectionChanged: (content) {
                    setState(() => _selected = content?.plainText ?? '');
                  },
                  child: Text(
                    text,
                    key: const ValueKey('sg-quote-source-text'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                ),
              ),
              SizedBox(height: SgTokens.space[3]),
              Row(
                children: [
                  Expanded(
                    child: SgGhostButton(
                      key: const ValueKey('sg-quote-cancel'),
                      label: l10n.chatQuoteCancel,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  SizedBox(width: SgTokens.space[2]),
                  Expanded(
                    child: SgTonalButton(
                      key: const ValueKey('sg-quote-confirm'),
                      label: l10n.chatQuoteAction,
                      onPressed: _selected.trim().isEmpty
                          ? null
                          : () => Navigator.of(context).pop(_selected.trim()),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One saved contact offered for a contact card. SG:MSG-19
class SgContactChoice {
  const SgContactChoice({
    required this.username,
    required this.displayName,
    this.bio = '',
  });

  final String username;
  final String displayName;
  final String bio;
}

/// Picks a saved contact and the fields to show. SG:MSG-19
Future<SgContactCard?> showSgContactPickerSheet(
  BuildContext context, {
  required List<SgContactChoice> contacts,
}) {
  return showModalBottomSheet<SgContactCard>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _ContactPickerSheet(contacts: contacts),
  );
}

class _ContactPickerSheet extends StatefulWidget {
  const _ContactPickerSheet({required this.contacts});

  final List<SgContactChoice> contacts;

  @override
  State<_ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<_ContactPickerSheet> {
  int _index = 0;
  bool _showName = true;
  bool _showUsername = true;
  bool _showBio = false;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final contact = widget.contacts.isEmpty ? null : widget.contacts[_index];
    return SgBottomSheet(
      title: l10n.contactShareTitle,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.chatMenuClose,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: contact == null
              ? Column(
                  key: const ValueKey('sg-contact-picker-empty'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SgBidiText(
                      l10n.contactShareEmpty,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgGhostButton(
                      key: const ValueKey('sg-contact-picker-close'),
                      label: l10n.chatMenuClose,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                )
              : Column(
                  key: const ValueKey('sg-contact-picker-sheet'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < widget.contacts.length; i++)
                      SgPressable(
                        key: ValueKey(
                          'sg-contact-choice-${widget.contacts[i].username}',
                        ),
                        semanticLabel: widget.contacts[i].displayName,
                        onTap: () => setState(() => _index = i),
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['button']!,
                        ),
                        builder: (context, state) {
                          final selected = i == _index;
                          return Container(
                            constraints: BoxConstraints(
                              minHeight: SgTokens.target.min,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: SgTokens.space[2],
                            ),
                            decoration: BoxDecoration(
                              color: selected ? theme.s2 : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                SgTokens.radius['button']!,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SgBidiText(
                                    '${widget.contacts[i].displayName} (@${widget.contacts[i].username})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: theme.text),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (selected)
                                  SgIcon(
                                    'seal-check',
                                    size: SgTokens.space[5],
                                    color: theme.accentFill,
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    SizedBox(height: SgTokens.space[2]),
                    SgBidiText(
                      l10n.contactShareFields,
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: theme.text2),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-contact-show-name'),
                      value: _showName,
                      explanation: l10n.contactShareName,
                      semanticLabel: l10n.contactShareName,
                      onChanged: (value) => setState(() => _showName = value),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-contact-show-username'),
                      value: _showUsername,
                      explanation: l10n.contactShareUsername,
                      semanticLabel: l10n.contactShareUsername,
                      onChanged: (value) =>
                          setState(() => _showUsername = value),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-contact-show-bio'),
                      value: _showBio,
                      explanation: l10n.contactShareBio,
                      semanticLabel: l10n.contactShareBio,
                      onChanged: (value) => setState(() => _showBio = value),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgTonalButton(
                      key: const ValueKey('sg-contact-send'),
                      label: l10n.contactShareSend,
                      onPressed: () => Navigator.of(context).pop(
                        SgContactCard(
                          username: contact.username,
                          displayName: contact.displayName,
                          bio: contact.bio,
                          showDisplayName: _showName,
                          showUsername: _showUsername,
                          showBio: _showBio,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

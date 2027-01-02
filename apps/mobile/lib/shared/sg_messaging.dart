// @summary Chat components CMP-16 and CMP-18 to CMP-22: bubbles, reaction bar, composer, top app bar, bottom navigation and navigation rail.
// SG:CMP-16 — chat bubble: incoming, outgoing, whisper and system variants, radius 18, 14 by 10 padding, time inside bottom right.
// SG:CMP-18 — reaction bar: quick bar 44 high inside 48 targets and full picker; double-tap chooses the quick emoji.
// SG:CMP-19 — composer: text, voice, edit and reply variants, minimum 56 high, six-line growth and reorderable quick actions (SET-07).
// SG:PRF-06 — the composer reports every text edit through onChanged so the composer journal can save it within 300 ms.
// SG:CMP-20 — top app bar: standard, large, Vault and search variants, 64 or 112 high, collapses on scroll.
// SG:CMP-21 — bottom navigation: four destinations, 80 high, labels always shown.
// SG:CMP-22 — navigation rail: four to six destinations, 72 wide, labels shown when expanded.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../data/sg_quick_tools.dart';
import 'sg_bidi_text.dart';
import 'sg_buttons.dart';
import 'sg_icon.dart';
import 'sg_inputs.dart';
import 'sg_pressable.dart';

enum SgChatBubbleKind { incoming, outgoing, whisper, system }

class SgChatBubble extends StatelessWidget {
  const SgChatBubble({
    super.key,
    required this.text,
    required this.time,
    this.kind = SgChatBubbleKind.incoming,
    this.maxWidth,
    this.whisperLabel,
    this.badgeIcon = 'eye-slash',
    this.semanticLabel,
    this.body,
    this.bubbleStyle = 'rounded',
  });

  /// Bubble style from the shared chat theme: rounded, compact or pill.
  /// SG:EXP-11
  final String bubbleStyle;

  /// Rich body that replaces the plain [text] when provided. SG:MSG-20
  final Widget? body;
  final String text;
  final String time;
  final SgChatBubbleKind kind;
  final double? maxWidth;
  final String? whisperLabel;
  final String badgeIcon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isOutgoing = kind == SgChatBubbleKind.outgoing;
    final isWhisper = kind == SgChatBubbleKind.whisper;
    final isSystem = kind == SgChatBubbleKind.system;
    final foreground = isOutgoing
        ? theme.onVault
        : isSystem
        ? theme.text2
        : theme.onBubbleIn;
    final bodyStyle = (isSystem ? textTheme.bodySmall : textTheme.bodyMedium)
        ?.copyWith(color: foreground);
    final timeStyle = textTheme.labelSmall?.copyWith(
      color: isOutgoing
          ? theme.onVault.withValues(alpha: SgTokens.opacity.metaOnFill)
          : theme.text2,
      fontWeight: FontWeight.w600,
    );
    final bubbleColor = isSystem ? theme.s2 : theme.bubbleIn;
    final decoration = BoxDecoration(
      color: isOutgoing ? null : bubbleColor,
      gradient: isOutgoing
          ? LinearGradient(colors: [SgTokens.brand.ember, SgTokens.brand.rose])
          : null,
      borderRadius: BorderRadius.circular(
        bubbleStyle == 'pill'
            ? SgTokens.radius['chip']!
            : bubbleStyle == 'compact'
            ? SgTokens.radius['button']!
            : SgTokens.radius['bubble']!,
      ),
    );
    final badge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SgIcon(
          badgeIcon,
          size: SgTokens.component.bubbleIcon,
          color: theme.text2,
        ),
        if (whisperLabel != null && whisperLabel!.isNotEmpty) ...[
          SizedBox(width: SgTokens.space[0]),
          Flexible(
            child: SgBidiText(
              whisperLabel!,
              style: textTheme.bodySmall?.copyWith(color: theme.text2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              direction: Directionality.of(context),
            ),
          ),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final capWidth = maxWidth ?? SgTokens.component.bubbleMaxWidth;
        final fraction = isWhisper
            ? SgTokens.component.bubbleWhisperFraction
            : SgTokens.component.bubbleOutgoingFraction;
        final cap = constraints.maxWidth.isFinite
            ? math.min(constraints.maxWidth * fraction, capWidth)
            : capWidth;
        final content = IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: isSystem
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.stretch,
            children: [
              if (isWhisper)
                Padding(
                  padding: EdgeInsets.only(bottom: SgTokens.space[0]),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: badge,
                  ),
                ),
              body ??
                  SgBidiText(
                    text,
                    style: bodyStyle,
                    textAlign: isSystem ? TextAlign.center : TextAlign.start,
                    direction: Directionality.of(context),
                  ),
              SizedBox(height: SgTokens.space[0] / 2),
              Align(
                alignment: isSystem
                    ? Alignment.center
                    : AlignmentDirectional.bottomEnd,
                child: SgBidiText(
                  time,
                  style: timeStyle,
                  maxLines: 1,
                  direction: Directionality.of(context),
                ),
              ),
            ],
          ),
        );
        final bubble = Container(
          key: ValueKey('sg-bubble-${kind.name}'),
          constraints: BoxConstraints(maxWidth: cap),
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.component.bubblePaddingX,
            vertical: SgTokens.component.bubblePaddingY,
          ),
          decoration: decoration,
          child: content,
        );
        final aligned = Align(
          alignment: isSystem
              ? Alignment.center
              : isOutgoing
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: bubble,
        );
        final result = isWhisper
            ? Opacity(
                opacity: SgTokens.component.bubbleWhisperOpacity,
                child: aligned,
              )
            : aligned;
        final semantics = semanticLabel;
        if (semantics == null) return result;
        return Semantics(label: semantics, child: result);
      },
    );
  }
}

enum SgReactionBarVariant { quick, full }

class SgReactionBar extends StatefulWidget {
  const SgReactionBar({
    super.key,
    required this.emojis,
    required this.onReact,
    this.variant = SgReactionBarVariant.quick,
    this.chosenEmoji,
    this.onChoose,
    this.semanticLabel,
  }) : assert(emojis.length > 0, 'A reaction bar needs at least one emoji');

  final List<String> emojis;
  final ValueChanged<String> onReact;
  final SgReactionBarVariant variant;
  final String? chosenEmoji;
  final ValueChanged<String>? onChoose;
  final String? semanticLabel;

  @override
  State<SgReactionBar> createState() => _SgReactionBarState();
}

class _SgReactionBarState extends State<SgReactionBar> {
  String? _lastEmoji;
  DateTime? _lastDown;
  String? _suppressReact;
  Timer? _suppressTimer;

  @override
  void dispose() {
    _suppressTimer?.cancel();
    super.dispose();
  }

  void _handleDown(String emoji) {
    final now = DateTime.now();
    final window = Duration(
      milliseconds: SgTokens.component.reactionDoubleTapMs.round(),
    );
    final isDouble =
        _lastEmoji == emoji &&
        _lastDown != null &&
        now.difference(_lastDown!) <= window;
    if (isDouble) {
      _suppressTimer?.cancel();
      _suppressReact = emoji;
      (widget.onChoose ?? widget.onReact)(emoji);
      _lastEmoji = null;
      _lastDown = null;
      _suppressTimer = Timer(window, () {
        if (mounted && _suppressReact == emoji) _suppressReact = null;
      });
    } else {
      _lastEmoji = emoji;
      _lastDown = now;
    }
  }

  void _handleTap(String emoji) {
    if (_suppressReact == emoji) {
      _suppressTimer?.cancel();
      _suppressReact = null;
      return;
    }
    widget.onReact(emoji);
  }

  Widget _cell(String emoji) {
    final theme = SgTheme.of(context);
    final chosen = widget.chosenEmoji == emoji;
    return Listener(
      onPointerDown: (_) => _handleDown(emoji),
      child: SizedBox.square(
        dimension: SgTokens.target.min,
        child: SgPressable(
          onTap: () => _handleTap(emoji),
          semanticLabel: emoji,
          borderRadius: BorderRadius.circular(SgTokens.target.min),
          builder: (context, state) {
            final pressed = state == SgPressableState.pressed;
            final focused = state == SgPressableState.focused;
            return Center(
              child: AnimatedContainer(
                duration: SgTokens.motion.micro,
                curve: Curves.easeOut,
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
                  border: Border.all(
                    color: focused
                        ? theme.accentFill
                        : chosen
                        ? theme.accentFill
                        : Colors.transparent,
                    width: SgTokens.component.focusRingWidth,
                  ),
                ),
                child: Text(
                  emoji,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    if (widget.variant == SgReactionBarVariant.full) {
      final wrap = Wrap(
        key: const ValueKey('sg-reaction-full'),
        spacing: SgTokens.space[0],
        runSpacing: SgTokens.space[0],
        children: [for (final emoji in widget.emojis) _cell(emoji)],
      );
      final semantics = widget.semanticLabel;
      return semantics == null
          ? wrap
          : Semantics(label: semantics, container: true, child: wrap);
    }
    final row = SizedBox(
      height: SgTokens.target.min,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            top: SgTokens.space[0] / 2,
            bottom: SgTokens.space[0] / 2,
            child: DecoratedBox(
              key: const ValueKey('sg-reaction-bar-body'),
              decoration: BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
                border: Border.all(color: theme.line),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (final emoji in widget.emojis) _cell(emoji)],
            ),
          ),
        ],
      ),
    );
    final semantics = widget.semanticLabel;
    return semantics == null
        ? row
        : Semantics(label: semantics, container: true, child: row);
  }
}

class SgComposerQuickAction {
  const SgComposerQuickAction({
    required this.id,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String id;
  final String icon;
  final String semanticLabel;
  final VoidCallback onPressed;
}

enum SgComposerVariant { text, voice, edit, reply }

class SgComposer extends StatefulWidget {
  const SgComposer({
    super.key,
    this.variant = SgComposerVariant.text,
    this.controller,
    this.hintText,
    required this.onSend,
    required this.sendLabel,
    this.onCancel,
    this.cancelLabel,
    this.contextLabel,
    this.contextText,
    this.onAttach,
    this.attachLabel,
    this.attachIcon = 'paperclip',
    this.onRecord,
    this.recordLabel,
    this.recording = false,
    this.quickActions = const [],
    this.onQuickActionsReordered,
    this.maxLines = 6,
    this.autofocus = false,
    this.onChanged,
    this.undoProgress,
    this.onUndo,
    this.undoLabel,
    this.onSendLongPress,
    this.onWhisperSend,
    this.whisperPreviewLabel,
    this.whisperArmedLabel,
    this.whisperHint,
  }) : assert(
         (undoProgress == null) == (onUndo == null),
         'Undo countdown needs a callback and progress',
       ),
       assert(
         maxLines >= 1 && maxLines <= 6,
         'The composer grows to six lines',
       ),
       assert(
         variant != SgComposerVariant.voice ||
             (onRecord != null && recordLabel != null),
         'The voice composer needs a record callback and label',
       );

  final SgComposerVariant variant;
  final TextEditingController? controller;
  final String? hintText;
  final ValueChanged<String> onSend;
  final String sendLabel;
  final VoidCallback? onCancel;
  final String? cancelLabel;
  final String? contextLabel;
  final String? contextText;
  final VoidCallback? onAttach;
  final String? attachLabel;
  final String attachIcon;
  final VoidCallback? onRecord;
  final String? recordLabel;
  final bool recording;
  final List<SgComposerQuickAction> quickActions;
  final ValueChanged<List<SgComposerQuickAction>>? onQuickActionsReordered;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  /// 0..1 remaining undo window shown as a circular countdown in the send
  /// button itself; null shows the normal send button. SG:MSG-18
  final double? undoProgress;
  final VoidCallback? onUndo;
  final String? undoLabel;

  /// Long-press on the send button opens the silent-send quick toggle. SG:MSG-21
  final VoidCallback? onSendLongPress;

  /// Hold send and slide up to send as Whisper. SG:MSG-17
  final ValueChanged<String>? onWhisperSend;
  final String? whisperPreviewLabel;
  final String? whisperArmedLabel;
  final String? whisperHint;

  @override
  State<SgComposer> createState() => _SgComposerState();
}

class _SgComposerState extends State<SgComposer> {
  late final TextEditingController _internalController =
      TextEditingController();
  late List<SgComposerQuickAction> _actions;
  bool _ownsController = false;
  SgWhisperGestureState _whisper = const SgWhisperGestureState();
  int _hapticStep = 0;

  TextEditingController get _controller =>
      widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _actions = List.of(widget.quickActions);
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant SgComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onTextChanged);
      if (_ownsController) _internalController.removeListener(_onTextChanged);
      _ownsController = widget.controller == null;
      _controller.addListener(_onTextChanged);
    }
    if (oldWidget.quickActions != widget.quickActions) {
      _actions = List.of(widget.quickActions);
    }
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (_ownsController) _internalController.dispose();
    super.dispose();
  }

  void _reorderItem(int oldIndex, int newIndex) {
    setState(() {
      final item = _actions.removeAt(oldIndex);
      _actions.insert(newIndex, item);
    });
    widget.onQuickActionsReordered?.call(List.unmodifiable(_actions));
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    if (_ownsController) _internalController.clear();
  }

  /// Hold send and slide up: tracks the upward drag, plays rising haptics on
  /// each step and fires Whisper on release when armed. A release without a
  /// slide still runs the silent-send sheet. SG:MSG-17
  void _onWhisperStart(LongPressStartDetails details) {
    if (widget.undoProgress != null) return;
    setState(() {
      _whisper = const SgWhisperGestureState(active: true);
      _hapticStep = 0;
    });
  }

  void _onWhisperMove(LongPressMoveUpdateDetails details) {
    if (!_whisper.active) return;
    final up = -details.offsetFromOrigin.dy;
    final next = _whisper.copyWith(dy: up < 0 ? 0 : up);
    final step = next.hapticStep;
    if (step != _hapticStep) {
      _hapticStep = step;
      unawaited(sgWhisperHapticStep(step));
    }
    setState(() => _whisper = next);
  }

  void _onWhisperEnd(LongPressEndDetails details) {
    if (!_whisper.active) return;
    final armed = _whisper.armed;
    setState(() {
      _whisper = const SgWhisperGestureState();
      _hapticStep = 0;
    });
    final text = _controller.text.trim();
    if (armed && text.isNotEmpty && widget.onWhisperSend != null) {
      if (_ownsController) _internalController.clear();
      widget.onWhisperSend!(text);
      return;
    }
    widget.onSendLongPress?.call();
  }

  void _onWhisperCancel() {
    if (!_whisper.active) return;
    setState(() {
      _whisper = const SgWhisperGestureState();
      _hapticStep = 0;
    });
  }

  /// Faded Whisper preview shown above the composer while sliding up. SG:MSG-17
  Widget _whisperPreview() {
    if (!_whisper.active) return const SizedBox.shrink();
    final theme = SgTheme.of(context);
    final text = _controller.text.trim();
    final opacity =
        (SgTokens.component.bubbleWhisperOpacity *
                (1 - _whisper.progress * 0.45))
            .clamp(0.25, 1.0)
            .toDouble();
    return Container(
      key: const ValueKey('sg-whisper-preview'),
      width: double.infinity,
      margin: EdgeInsets.only(bottom: SgTokens.space[1]),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(SgTokens.radius['bubble']!),
        border: Border.all(
          color: _whisper.armed ? theme.accentFill : theme.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SgBidiText(
            _whisper.armed
                ? (widget.whisperArmedLabel ?? '')
                : (widget.whisperPreviewLabel ?? ''),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: theme.accentFill),
          ),
          if (text.isNotEmpty)
            Opacity(
              opacity: opacity,
              child: SgBidiText(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: theme.text),
              ),
            )
          else if (widget.whisperHint != null)
            SgBidiText(
              widget.whisperHint!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: theme.text2),
            ),
        ],
      ),
    );
  }

  Widget _quickActionsBar() {
    if (_actions.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      key: const ValueKey('sg-composer-quick-actions'),
      height: SgTokens.component.composerQuickActionHeight,
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        buildDefaultDragHandles: false,
        onReorderItem: _reorderItem,
        itemCount: _actions.length,
        itemBuilder: (context, index) {
          final action = _actions[index];
          return ReorderableDelayedDragStartListener(
            key: ValueKey('sg-quick-${action.id}'),
            index: index,
            child: SgIconButton(
              icon: action.icon,
              semanticLabel: action.semanticLabel,
              onPressed: action.onPressed,
            ),
          );
        },
      ),
    );
  }

  Widget _contextPreview() {
    if (widget.variant != SgComposerVariant.edit &&
        widget.variant != SgComposerVariant.reply) {
      return const SizedBox.shrink();
    }
    if ((widget.contextText == null || widget.contextText!.isEmpty) &&
        (widget.contextLabel == null || widget.contextLabel!.isEmpty)) {
      return const SizedBox.shrink();
    }
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(SgTokens.radius['button']!);
    return Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          key: const ValueKey('sg-composer-context'),
          decoration: BoxDecoration(
            color: theme.s1,
            border: BorderDirectional(
              start: BorderSide(
                color: theme.accentFill,
                width: SgTokens.component.composerContextBar,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[2],
                    vertical: SgTokens.space[1],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.contextLabel != null &&
                          widget.contextLabel!.isNotEmpty)
                        SgBidiText(
                          widget.contextLabel!,
                          style: textTheme.labelSmall?.copyWith(
                            color: theme.accentFill,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (widget.contextText != null &&
                          widget.contextText!.isNotEmpty)
                        SgBidiText(
                          widget.contextText!,
                          style: textTheme.bodySmall?.copyWith(
                            color: theme.text2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              if (widget.onCancel != null)
                SgPressable(
                  onTap: widget.onCancel,
                  semanticLabel: widget.cancelLabel,
                  borderRadius: BorderRadius.circular(SgTokens.target.min),
                  builder: (context, state) {
                    final focused = state == SgPressableState.focused;
                    return SizedBox.square(
                      dimension: SgTokens.target.min,
                      child: Center(
                        child: DecoratedBox(
                          key: focused ? const ValueKey('sg-focus-ring') : null,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: focused
                                ? Border.all(
                                    color: theme.accentFill,
                                    width: SgTokens.component.focusRingWidth,
                                  )
                                : null,
                          ),
                          child: SizedBox.square(
                            dimension: SgTokens.space[6],
                            child: Center(
                              child: Text(
                                '×',
                                style: textTheme.titleLarge?.copyWith(
                                  color: theme.text2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputRow() {
    final theme = SgTheme.of(context);
    final radius = BorderRadius.circular(SgTokens.radius['button']!);
    final textStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: theme.text);
    final undoing = widget.undoProgress != null;
    final canSend = undoing || _controller.text.trim().isNotEmpty;
    final sendIcon = widget.variant == SgComposerVariant.edit
        ? 'pencil-simple'
        : 'paper-plane-tilt';
    final field = TextField(
      key: const ValueKey('sg-composer-input'),
      controller: _controller,
      autofocus: widget.autofocus,
      minLines: 1,
      maxLines: widget.maxLines,
      keyboardType: TextInputType.multiline,
      onChanged: widget.onChanged,
      style: textStyle,
      cursorColor: theme.accentFill,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: theme.s2,
        hintText: widget.hintText,
        hintStyle: textStyle?.copyWith(color: theme.text2),
        contentPadding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[3],
          vertical: SgTokens.space[1],
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: theme.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: theme.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(
            color: theme.accentFill,
            width: SgTokens.component.focusRingWidth,
          ),
        ),
      ),
    );
    final sendButton = SgPressable(
      key: const ValueKey('sg-composer-send-target'),
      onTap: canSend ? (undoing ? widget.onUndo : _handleSend) : null,
      semanticLabel: undoing
          ? (widget.undoLabel ?? widget.sendLabel)
          : widget.sendLabel,
      minWidth: SgTokens.target.min,
      minHeight: SgTokens.target.min,
      borderRadius: BorderRadius.circular(SgTokens.target.min),
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final focused = state == SgPressableState.focused;
        return Center(
          child: SizedBox.square(
            key: const ValueKey('sg-composer-send-visual'),
            dimension: SgTokens.component.composerSendVisual,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: SgTokens.brand.dawnGradient),
                shape: BoxShape.circle,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (pressed)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.onVault.withValues(
                            alpha: SgTokens.opacity.pressed,
                          ),
                          shape: BoxShape.circle,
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
                              color: theme.accentInk,
                              width: SgTokens.component.focusRingWidth,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (undoing)
                    SizedBox.square(
                      key: const ValueKey('sg-composer-undo-ring'),
                      dimension: SgTokens.component.composerSendVisual,
                      child: CircularProgressIndicator(
                        value: widget.undoProgress,
                        strokeWidth: SgTokens.component.focusRingWidth,
                        color: theme.onVault,
                        backgroundColor: theme.onVault.withValues(
                          alpha: SgTokens.opacity.metaOnFill,
                        ),
                      ),
                    )
                  else
                    SgIcon(
                      sendIcon,
                      size: SgTokens.space[5],
                      color: theme.onVault,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    final hasGesture =
        widget.onSendLongPress != null || widget.onWhisperSend != null;
    final sendTarget = !hasGesture
        ? sendButton
        : GestureDetector(
            key: const ValueKey('sg-composer-send-long-press'),
            // Hold send and slide up for Whisper; a still long-press opens the
            // silent send sheet even before typing starts. SG:MSG-17 SG:MSG-21
            onLongPressStart: undoing ? null : _onWhisperStart,
            onLongPressMoveUpdate: undoing ? null : _onWhisperMove,
            onLongPressEnd: undoing ? null : _onWhisperEnd,
            onLongPressCancel: _onWhisperCancel,
            child: sendButton,
          );
    final attach = widget.attachLabel != null && widget.onAttach != null
        ? SgIconButton(
            icon: widget.attachIcon,
            semanticLabel: widget.attachLabel!,
            onPressed: widget.onAttach,
          )
        : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: field),
        SizedBox(width: SgTokens.space[0]),
        if (attach != null) ...[attach, SizedBox(width: SgTokens.space[0])],
        sendTarget,
      ],
    );
  }

  Widget _voiceRow() {
    final theme = SgTheme.of(context);
    return Row(
      children: [
        SgIconButton(
          key: const ValueKey('sg-composer-record'),
          icon: 'microphone',
          semanticLabel: widget.recordLabel!,
          variant: widget.recording
              ? SgIconButtonVariant.filled
              : SgIconButtonVariant.plain,
          selected: widget.recording,
          onPressed: widget.onRecord,
        ),
        SizedBox(width: SgTokens.space[2]),
        Expanded(
          child: SgBidiText(
            widget.hintText ?? widget.recordLabel!,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: theme.text2),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            direction: Directionality.of(context),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return DecoratedBox(
      key: const ValueKey('sg-composer-body'),
      decoration: BoxDecoration(
        color: theme.bg,
        border: Border(top: BorderSide(color: theme.line)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[2],
          vertical: SgTokens.space[0],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _contextPreview(),
            _whisperPreview(),
            _quickActionsBar(),
            widget.variant == SgComposerVariant.voice
                ? _voiceRow()
                : _inputRow(),
          ],
        ),
      ),
    );
  }
}

class SgTopBarAction {
  const SgTopBarAction({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.selected = false,
  });

  final String icon;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool selected;
}

enum SgTopAppBarVariant { standard, large, vault, search }

class SgTopAppBar extends StatefulWidget {
  const SgTopAppBar({
    super.key,
    this.variant = SgTopAppBarVariant.standard,
    this.title,
    this.subtitle,
    this.leadingWidget,
    this.leadingAction,
    this.actions = const [],
    this.controller,
    this.searchController,
    this.searchHintText,
    this.searchSemanticLabel,
    this.onSearchChanged,
    this.searchPrefixIcon = 'magnifying-glass',
    this.showDivider = true,
  }) : assert(
         variant == SgTopAppBarVariant.search || title != null,
         'A top app bar needs a title unless it is the search variant',
       ),
       assert(
         variant != SgTopAppBarVariant.search || searchHintText != null,
         'The search top app bar needs a hint',
       );

  final SgTopAppBarVariant variant;
  final String? title;
  final String? subtitle;
  final Widget? leadingWidget;
  final SgTopBarAction? leadingAction;
  final List<SgTopBarAction> actions;
  final ScrollController? controller;
  final TextEditingController? searchController;
  final String? searchHintText;
  final String? searchSemanticLabel;
  final ValueChanged<String>? onSearchChanged;
  final String searchPrefixIcon;
  final bool showDivider;

  @override
  State<SgTopAppBar> createState() => _SgTopAppBarState();
}

class _SgTopAppBarState extends State<SgTopAppBar> {
  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant SgTopAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onScroll);
      widget.controller?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (mounted) setState(() {});
  }

  double get _collapseProgress {
    if (widget.variant != SgTopAppBarVariant.large) return 0;
    final controller = widget.controller;
    if (controller == null || !controller.hasClients) return 0;
    return (controller.offset / SgTokens.component.topBarCollapseRange).clamp(
      0.0,
      1.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isVault = widget.variant == SgTopAppBarVariant.vault;
    final isLarge = widget.variant == SgTopAppBarVariant.large;
    final isSearch = widget.variant == SgTopAppBarVariant.search;
    final foreground = isVault ? theme.onVault : theme.text;
    final background = isVault ? theme.vault : theme.s1;
    final progress = _collapseProgress;
    final collapsedBase = SgTokens.component.topBarHeight;
    final expandedBase = SgTokens.component.topBarLargeHeight;
    final animatedBase = isLarge
        ? expandedBase - (expandedBase - collapsedBase) * progress
        : collapsedBase;
    final textScaler = MediaQuery.textScalerOf(context);
    final titleLarge = isLarge && progress < 0.5;
    final titleStyle =
        (titleLarge ? textTheme.headlineSmall : textTheme.titleSmall)?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        );
    final subtitleStyle = textTheme.bodySmall?.copyWith(
      color: isVault
          ? theme.onVault.withValues(alpha: SgTokens.opacity.metaOnFill)
          : theme.text2,
    );
    final titleLine = textScaler.scale(
      (titleStyle?.fontSize ?? 0) * (titleStyle?.height ?? 1.2),
    );
    final subtitleLine = widget.subtitle == null
        ? 0.0
        : textScaler.scale(
            (subtitleStyle?.fontSize ?? 0) * (subtitleStyle?.height ?? 1.2),
          );
    final contentHeight = isSearch
        ? SgTokens.target.min + SgTokens.space[1]
        : titleLine + subtitleLine + SgTokens.space[2] * 2;
    final barHeight = math.max(animatedBase, contentHeight);

    Widget actionButton(SgTopBarAction action, {String? keyName}) {
      return SgPressable(
        key: keyName == null ? null : ValueKey(keyName),
        onTap: action.onPressed,
        semanticLabel: action.semanticLabel,
        semanticSelected: action.selected,
        borderRadius: BorderRadius.circular(SgTokens.target.min),
        builder: (context, state) {
          final focused = state == SgPressableState.focused;
          final pressed = state == SgPressableState.pressed;
          return SizedBox.square(
            dimension: SgTokens.target.min,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (pressed)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: foreground.withValues(
                          alpha: SgTokens.opacity.pressed,
                        ),
                        shape: BoxShape.circle,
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
                            color: isVault ? theme.onVault : theme.accentFill,
                            width: SgTokens.component.focusRingWidth,
                          ),
                        ),
                      ),
                    ),
                  ),
                SgIcon(
                  action.icon,
                  size: SgTokens.space[5],
                  color: foreground,
                  active: action.selected,
                ),
              ],
            ),
          );
        },
      );
    }

    final titleWidget = isSearch
        ? SgTextField(
            variant: SgTextFieldVariant.search,
            controller: widget.searchController,
            hintText: widget.searchHintText,
            semanticLabel: widget.searchSemanticLabel,
            onChanged: widget.onSearchChanged,
            prefixIcon: widget.searchPrefixIcon,
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SgBidiText(
                widget.title!,
                style: titleStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                direction: Directionality.of(context),
              ),
              if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                SgBidiText(
                  widget.subtitle!,
                  style: subtitleStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  direction: Directionality.of(context),
                ),
            ],
          );
    final leadingWidget =
        widget.leadingWidget ??
        (widget.leadingAction == null
            ? null
            : actionButton(
                widget.leadingAction!,
                keyName: 'sg-top-bar-leading',
              ));
    return Container(
      key: const ValueKey('sg-top-app-bar'),
      height: barHeight,
      decoration: BoxDecoration(
        color: background,
        border: widget.showDivider
            ? Border(
                bottom: BorderSide(
                  color: isVault ? theme.vaultInk : theme.line,
                ),
              )
            : null,
      ),
      padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
      child: Row(
        children: [
          if (leadingWidget != null) ...[
            leadingWidget,
            SizedBox(width: SgTokens.space[0]),
          ],
          Expanded(child: titleWidget),
          if (widget.actions.isNotEmpty) SizedBox(width: SgTokens.space[1]),
          for (var i = 0; i < widget.actions.length; i++)
            actionButton(widget.actions[i], keyName: 'sg-top-bar-action-$i'),
        ],
      ),
    );
  }
}

class SgNavigationDestination {
  const SgNavigationDestination({required this.icon, required this.label});

  final String icon;
  final String label;
}

class _SgNavIndicator extends StatelessWidget {
  const _SgNavIndicator({
    required this.icon,
    required this.selected,
    required this.foreground,
    this.indicatorKey,
  });

  final String icon;
  final bool selected;
  final Color foreground;
  final Key? indicatorKey;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Container(
      key: selected ? indicatorKey : null,
      width: SgTokens.component.navIndicatorWidth,
      height: SgTokens.component.navIndicatorHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected
            ? theme.accentFill.withValues(alpha: SgTokens.opacity.selectedTint)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
      ),
      child: SgIcon(
        icon,
        size: SgTokens.space[5],
        color: selected ? theme.accentFill : foreground,
        active: selected,
      ),
    );
  }
}

class SgBottomNavigation extends StatelessWidget {
  const SgBottomNavigation({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
    this.semanticLabel,
  }) : assert(
         destinations.length == 4,
         'Bottom navigation takes exactly four destinations',
       ),
       assert(
         currentIndex >= 0 && currentIndex < destinations.length,
         'Current index must point to a destination',
       );

  final List<SgNavigationDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    final bar = ConstrainedBox(
      key: const ValueKey('sg-bottom-navigation'),
      constraints: BoxConstraints(
        minHeight: SgTokens.component.bottomNavHeight,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.s1,
          border: Border(top: BorderSide(color: theme.line)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: SgTokens.space[1]),
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: SgPressable(
                    key: ValueKey('sg-nav-destination-$i'),
                    onTap: () => onSelected(i),
                    minHeight:
                        SgTokens.component.bottomNavHeight -
                        SgTokens.space[1] * 2,
                    semanticLabel: destinations[i].label,
                    semanticSelected: i == currentIndex,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['button']!,
                    ),
                    builder: (context, state) {
                      final selected = i == currentIndex;
                      final focused = state == SgPressableState.focused;
                      final content = Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _SgNavIndicator(
                            icon: destinations[i].icon,
                            selected: selected,
                            foreground: theme.text2,
                            indicatorKey: ValueKey('sg-bottom-nav-pill-$i'),
                          ),
                          SizedBox(height: SgTokens.space[0]),
                          SgBidiText(
                            destinations[i].label,
                            style: labelStyle?.copyWith(
                              color: selected ? theme.text : theme.text2,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            direction: Directionality.of(context),
                          ),
                        ],
                      );
                      if (!focused) return content;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          content,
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
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final semantics = semanticLabel;
    if (semantics == null) return bar;
    return Semantics(label: semantics, container: true, child: bar);
  }
}

class SgNavigationRail extends StatelessWidget {
  const SgNavigationRail({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
    this.expanded = false,
    this.semanticLabel,
  }) : assert(
         destinations.length >= 4 && destinations.length <= 6,
         'Navigation rail takes four to six destinations',
       ),
       assert(
         currentIndex >= 0 && currentIndex < destinations.length,
         'Current index must point to a destination',
       );

  final List<SgNavigationDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final bool expanded;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    final width = expanded
        ? SgTokens.component.navRailExpandedWidth
        : SgTokens.component.navRailWidth;
    final rail = SizedBox(
      key: const ValueKey('sg-navigation-rail'),
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.s1,
          border: BorderDirectional(end: BorderSide(color: theme.line)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[1],
            vertical: SgTokens.space[1],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < destinations.length; i++)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: SgTokens.space[0]),
                  child: SizedBox(
                    width: expanded
                        ? width - SgTokens.space[1] * 2
                        : SgTokens.target.comfortable,
                    child: SgPressable(
                      key: ValueKey('sg-rail-destination-$i'),
                      onTap: () => onSelected(i),
                      minHeight: SgTokens.target.comfortable,
                      semanticLabel: destinations[i].label,
                      semanticSelected: i == currentIndex,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['button']!,
                      ),
                      builder: (context, state) {
                        final selected = i == currentIndex;
                        final focused = state == SgPressableState.focused;
                        final content = Row(
                          mainAxisSize: expanded
                              ? MainAxisSize.max
                              : MainAxisSize.min,
                          mainAxisAlignment: expanded
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.center,
                          children: [
                            _SgNavIndicator(
                              icon: destinations[i].icon,
                              selected: selected,
                              foreground: theme.text2,
                              indicatorKey: ValueKey('sg-rail-pill-$i'),
                            ),
                            if (expanded) ...[
                              SizedBox(width: SgTokens.space[1]),
                              Expanded(
                                child: SgBidiText(
                                  destinations[i].label,
                                  style: labelStyle?.copyWith(
                                    color: selected ? theme.text : theme.text2,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  direction: Directionality.of(context),
                                ),
                              ),
                            ],
                          ],
                        );
                        final child = !expanded
                            ? Tooltip(
                                message: destinations[i].label,
                                child: content,
                              )
                            : content;
                        if (!focused) return child;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            child,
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
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final semantics = semanticLabel;
    if (semantics == null) return rail;
    return Semantics(label: semantics, container: true, child: rail);
  }
}

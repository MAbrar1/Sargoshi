// @summary Forward picker sheet for P07A-S04 (SCR-028): multi-select chats with search and Space filters, recipient preview, rule checks and blocked-chat handling.
// SG:MSG-04 — forward picker supports multi-select across chats, search and Spaces, with a recipient preview and rule checks before send.
// SG:MSG-14 — forwarded messages keep the original quote context.
// SG:SCR-028 — forward picker sheet.
// SG:MSG-35 — Forward as new (hide origin), the Forwarded many times label and the pause before sending highly forwarded content.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_message_tools.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_quick_tools.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';

/// Forward picker sheet content. SG:MSG-04 SG:SCR-028
class SgForwardPickerSheet extends StatefulWidget {
  const SgForwardPickerSheet({
    super.key,
    required this.chats,
    required this.controller,
    required this.entry,
    required this.l10n,
    this.maxRecipients = 5,
    this.loading = false,
    this.loadError = false,
    this.onSent,
  });

  final List<SgChatSummary> chats;
  final SgChatController controller;
  final SgTimelineEntry entry;
  final SgLocalizations l10n;
  final int maxRecipients;
  final bool loading;
  final bool loadError;
  final void Function(int count)? onSent;

  @override
  State<SgForwardPickerSheet> createState() => _SgForwardPickerSheetState();
}

class _SgForwardPickerSheetState extends State<SgForwardPickerSheet> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _selected = <String>{};
  String _query = '';
  String? _spaceId;
  bool _sending = false;
  bool _forwardAsNew = false;
  bool _pauseOn = SgForwardManyPauseSetting.defaultValue;
  Duration _pauseRemaining = Duration.zero;
  Timer? _pauseTimer;
  Set<String> _ruleBlocked = <String>{};

  bool get _highlyForwarded =>
      widget.entry.forwardCount >= sgForwardManyThreshold &&
      !widget.entry.originHidden;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    _pauseOn = await sgReadForwardManyPause(widget.controller.bridge);
    try {
      final blocked = await widget.controller.backend.chatsBlockingForwarding(
        widget.chats.map((chat) => chat.chatId),
      );
      _ruleBlocked = blocked;
    } on Object {
      _ruleBlocked = <String>{};
    }
    if (!mounted) return;
    if (_highlyForwarded && _pauseOn) {
      _startPause();
    }
    setState(() {});
  }

  /// Short real pause before sending highly forwarded content (STE-41). SG:MSG-35
  void _startPause() {
    _pauseRemaining = sgForwardManyPause;
    _pauseTimer?.cancel();
    _pauseTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = _pauseRemaining - const Duration(milliseconds: 100);
      setState(() {
        _pauseRemaining = next.isNegative ? Duration.zero : next;
      });
      if (_pauseRemaining == Duration.zero) timer.cancel();
    });
  }

  @override
  void dispose() {
    _pauseTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  List<SgChatSummary> _visibleChats() {
    final query = _query.trim().toLowerCase();
    return widget.chats
        .where((chat) {
          if (_spaceId != null && chat.spaceId != _spaceId) return false;
          if (query.isEmpty) return true;
          return chat.displayTitle.toLowerCase().contains(query) ||
              chat.chatId.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  Set<String> _blockedChats() => <String>{
    for (final chat in widget.chats)
      if (chat.forwardBlocked || _ruleBlocked.contains(chat.chatId))
        chat.chatId,
  };

  bool _isBlocked(SgChatSummary chat) =>
      chat.forwardBlocked || _ruleBlocked.contains(chat.chatId);

  SgForwardDecision _decision() => sgCheckForwardRules(
    targetChatIds: _selected.toList(growable: false),
    blockedChatIds: _blockedChats(),
    maxRecipients: widget.maxRecipients,
  );

  Future<void> _send() async {
    if (_sending || _pauseRemaining > Duration.zero) return;
    final decision = _decision();
    if (!decision.allowed) return;
    setState(() => _sending = true);
    final count = await widget.controller.forwardEntry(
      widget.entry,
      _selected.toList(growable: false),
      forwardAsNew: _forwardAsNew,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    widget.onSent?.call(count);
    if (widget.onSent == null) Navigator.of(context).pop(count);
  }

  Widget _preview(BuildContext context) {
    final l10n = widget.l10n;
    final theme = SgTheme.of(context);
    final entry = widget.entry;
    final text = entry.kind == SgMessageKind.contact
        ? l10n.chatContactCard
        : sgPlainTextOf(entry.text);
    return Container(
      key: const ValueKey('sg-forward-preview'),
      margin: EdgeInsets.only(bottom: SgTokens.space[2]),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_highlyForwarded) ...[
            SgBidiText(
              l10n.forwardedManyTimes,
              key: const ValueKey('sg-forward-many-label'),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: theme.warning),
            ),
            SizedBox(height: SgTokens.space[0]),
          ],
          SgBidiText(
            l10n.forwardPreviewTitle,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: theme.accentFill),
          ),
          SgBidiText(
            l10n.forwardPreviewLabel,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: theme.text2),
          ),
          SgBidiText(
            text,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: theme.text),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          if (entry.quoteText != null)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[1]),
              child: SgBidiText(
                '${l10n.chatQuoteLabel}: ${entry.quoteText}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: theme.text2),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  String? _ruleError(SgForwardDecision decision) {
    final l10n = widget.l10n;
    return switch (decision.reason) {
      SgForwardBlockReason.noTargets => l10n.forwardNoTargets,
      SgForwardBlockReason.tooManyRecipients => l10n.forwardTooMany(
        widget.maxRecipients,
      ),
      SgForwardBlockReason.blockedTarget => l10n.forwardBlockedTarget(
        decision.blockedTargets.join(', '),
      ),
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final theme = SgTheme.of(context);
    final chats = _visibleChats();
    final spaces = <String>{for (final chat in widget.chats) chat.spaceId};
    final decision = _decision();
    final ruleError = _ruleError(decision);
    if (widget.loading) {
      return Padding(
        key: const ValueKey('sg-forward-loading'),
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: const Column(
          children: [
            SgSkeleton(variant: SgSkeletonVariant.listRow),
            SgSkeleton(variant: SgSkeletonVariant.listRow),
          ],
        ),
      );
    }
    if (widget.loadError) {
      return Center(
        child: Padding(
          key: const ValueKey('sg-forward-error'),
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgIcon(
                'shield-warning',
                size: SgTokens.component.emptyIconDefault,
                color: theme.warning,
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.forwardError,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: theme.text),
              ),
            ],
          ),
        ),
      );
    }
    if (widget.chats.isEmpty) {
      return Center(
        child: Padding(
          key: const ValueKey('sg-forward-empty'),
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgIcon(
                'chat-circle-dots',
                size: SgTokens.component.emptyIconDefault,
                color: theme.accentFill,
                style: SgIconStyle.duotone,
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.forwardEmptyTitle,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: theme.text),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.forwardEmptyBody,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: theme.text2),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      key: const ValueKey('sg-forward-picker'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _preview(context),
        SgToggle(
          key: const ValueKey('sg-forward-as-new'),
          semanticLabel: l10n.forwardAsNew,
          explanation: l10n.forwardAsNew,
          value: _forwardAsNew,
          onChanged: (value) => setState(() => _forwardAsNew = value),
        ),
        if (_highlyForwarded && _pauseOn && _pauseRemaining > Duration.zero)
          Padding(
            padding: EdgeInsets.only(top: SgTokens.space[1]),
            child: SgBanner(
              key: const ValueKey('sg-forward-many-pause'),
              variant: SgBannerVariant.warning,
              message:
                  '${l10n.forwardManyPauseBody} ${l10n.forwardManyPauseWait}',
            ),
          ),
        SizedBox(height: SgTokens.space[1]),
        SgTextField(
          key: const ValueKey('sg-forward-search'),
          controller: _search,
          hintText: l10n.forwardPickerSearch,
          prefixIcon: 'magnifying-glass',
          semanticLabel: l10n.forwardPickerSearch,
          onChanged: (value) => setState(() => _query = value),
        ),
        SizedBox(height: SgTokens.space[1]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SgChip(
                key: const ValueKey('sg-forward-space-all'),
                label: l10n.chatsAll,
                variant: SgChipVariant.filter,
                selected: _spaceId == null,
                onSelected: (_) => setState(() => _spaceId = null),
              ),
              for (final space in spaces) ...[
                SizedBox(width: SgTokens.space[1]),
                SgChip(
                  key: ValueKey('sg-forward-space-$space'),
                  label: space,
                  variant: SgChipVariant.filter,
                  selected: _spaceId == space,
                  onSelected: (_) => setState(() => _spaceId = space),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[1]),
        if (chats.isEmpty)
          Expanded(
            child: Center(
              key: const ValueKey('sg-forward-no-match'),
              child: SgBidiText(
                l10n.searchEmptyTitle,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: theme.text2),
              ),
            ),
          )
        else
          ListView.builder(
            key: const ValueKey('sg-forward-list'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: chats.length,
              itemBuilder: (context, index) {
                final chat = chats[index];
                final selected = _selected.contains(chat.chatId);
                final blocked = _isBlocked(chat);
                return SgPressable(
                  key: ValueKey('sg-forward-chat-${chat.chatId}'),
                  semanticLabel: chat.displayTitle,
                  onTap: blocked
                      ? null
                      : () => setState(() {
                          if (selected) {
                            _selected.remove(chat.chatId);
                          } else {
                            _selected.add(chat.chatId);
                          }
                        }),
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['button']!,
                  ),
                  builder: (context, state) {
                    final pressed = state == SgPressableState.pressed;
                    return Container(
                      constraints: BoxConstraints(
                        minHeight: SgTokens.target.min,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: SgTokens.space[2],
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? theme.s2
                            : pressed
                            ? theme.s2
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['button']!,
                        ),
                      ),
                      child: Row(
                        children: [
                          SgIcon(
                            selected ? 'seal-check' : 'circle-dashed',
                            size: SgTokens.space[5],
                            color: blocked
                                ? theme.text2
                                : selected
                                ? theme.accentFill
                                : theme.text2,
                          ),
                          SizedBox(width: SgTokens.space[2]),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SgBidiText(
                                  chat.displayTitle,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: blocked
                                            ? theme.text2
                                            : theme.text,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (blocked)
                                  SgBidiText(
                                    l10n.forwardBlockedChat,
                                    key: ValueKey(
                                      'sg-forward-blocked-${chat.chatId}',
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: theme.warning),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
        if (ruleError != null)
          Padding(
            padding: EdgeInsets.only(top: SgTokens.space[1]),
            child: SgBanner(
              key: const ValueKey('sg-forward-rule-error'),
              variant: SgBannerVariant.warning,
              message: ruleError,
            ),
          ),
        SizedBox(height: SgTokens.space[2]),
        Row(
          children: [
            Expanded(
              child: SgBidiText(
                l10n.forwardRecipientCount(_selected.length),
                key: const ValueKey('sg-forward-count'),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: theme.text2),
              ),
            ),
            SgTonalButton(
              key: const ValueKey('sg-forward-send'),
              label: l10n.forwardSend,
              onPressed:
                  (_sending ||
                      !decision.allowed ||
                      _pauseRemaining > Duration.zero)
                  ? null
                  : _send,
            ),
          ],
        ),
      ],
    );
  }
}

/// Opens the forward picker sheet SCR-028. SG:MSG-04 SG:SCR-028
Future<void> showSgForwardPickerSheet(
  BuildContext context, {
  required SgChatController controller,
  required SgTimelineEntry entry,
  required List<SgChatSummary> chats,
  int maxRecipients = 5,
}) async {
  final l10n = SgLocalizations.of(context);
  final count = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.85,
      child: SgBottomSheet(
        title: l10n.forwardPickerTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: SgForwardPickerSheet(
            chats: chats,
            controller: controller,
            entry: entry,
            l10n: l10n,
            maxRecipients: maxRecipients,
          ),
        ),
      ),
    ),
  );
  if (count != null && count > 0 && context.mounted) {
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(l10n.forwardRecipientCount(count))));
  }
}

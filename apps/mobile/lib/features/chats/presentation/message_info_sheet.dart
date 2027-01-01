// @summary Message info sheet SCR-033 for P07A-S05 (MSG-13, STE-15): compact sent, delivered and read timeline with per-member times up to 50 members and counts only above 50, with loading, empty, error with retry, offline, permission denied and disabled states.
// SG:MSG-13 — compact timeline and per-person times for groups up to 50 members; counts only above 50.
// SG:SCR-033 — message info sheet.
// SG:STE-15 — Message info setting hides the action when Off.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_conversation_signals.dart' show SgReceiptLabel;
import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_message_info.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_transport.dart'
    show SgPermanentSendError, SgTransientSendError;
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_chat_controller.dart';

/// Opens the Message info sheet SCR-033 for one message. SG:MSG-13 SCR-033
Future<void> showSgMessageInfo(
  BuildContext context, {
  required SgTimelineEntry entry,
  required SgChatController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) =>
        SgMessageInfoSheet(entry: entry, controller: controller),
  );
}

enum _InfoFailure { offline, permission, error }

_InfoFailure _failureFor(Object error) {
  if (error is SgGatewayHttpException) {
    if (error.offline) return _InfoFailure.offline;
    if (error.statusCode == 401 || error.statusCode == 403) {
      return _InfoFailure.permission;
    }
    return _InfoFailure.error;
  }
  if (error is SgTransientSendError) return _InfoFailure.offline;
  if (error is SgPermanentSendError &&
      (error.statusCode == 401 || error.statusCode == 403)) {
    return _InfoFailure.permission;
  }
  return _InfoFailure.error;
}

/// Message info sheet SCR-033. SG:MSG-13 SCR-033 STE-15
class SgMessageInfoSheet extends StatefulWidget {
  const SgMessageInfoSheet({
    super.key,
    required this.entry,
    required this.controller,
  });

  final SgTimelineEntry entry;
  final SgChatController controller;

  @override
  State<SgMessageInfoSheet> createState() => _SgMessageInfoSheetState();
}

class _SgMessageInfoSheetState extends State<SgMessageInfoSheet> {
  late Future<SgMessageInfo> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.controller.loadMessageInfo(widget.entry);
  }

  void _retry() {
    setState(_load);
  }

  String _time(BuildContext context, int atMs) {
    final local = DateTime.fromMillisecondsSinceEpoch(atMs);
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(local);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '$date, $time';
  }

  String _eventLabel(SgLocalizations l10n, SgReceiptLabel label) =>
      switch (label) {
        SgReceiptLabel.sent => l10n.chatReceiptSent,
        SgReceiptLabel.delivered => l10n.chatReceiptDelivered,
        SgReceiptLabel.read => l10n.chatReceiptRead,
      };

  String _eventIcon(SgReceiptLabel label) => switch (label) {
    SgReceiptLabel.sent => 'paper-plane-tilt',
    SgReceiptLabel.delivered => 'seal-check',
    SgReceiptLabel.read => 'binoculars',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return SgBottomSheet(
      title: l10n.msgInfoTitle,
      onClose: () => Navigator.of(context).maybePop(),
      closeLabel: l10n.msgInfoClose,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          if (!widget.controller.messageInfoEnabled) {
            return Padding(
              key: const ValueKey('sg-msg-info-disabled'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              child: SgBidiText(
                l10n.msgInfoDisabled,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            );
          }
          return SingleChildScrollView(
            key: const ValueKey('sg-msg-info-sheet'),
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: FutureBuilder<SgMessageInfo>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return Semantics(
                    key: const ValueKey('sg-msg-info-loading'),
                    label: l10n.msgInfoLoading,
                    child: const Column(
                      children: [
                        SgSkeleton(variant: SgSkeletonVariant.listRow),
                        SgSkeleton(variant: SgSkeletonVariant.listRow),
                        SgSkeleton(variant: SgSkeletonVariant.listRow),
                      ],
                    ),
                  );
                }
                final error = snapshot.error;
                if (error != null) {
                  final failure = _failureFor(error);
                  final message = switch (failure) {
                    _InfoFailure.offline => l10n.msgInfoOffline,
                    _InfoFailure.permission => l10n.msgInfoPermission,
                    _InfoFailure.error => l10n.msgInfoError,
                  };
                  final key = switch (failure) {
                    _InfoFailure.offline => 'sg-msg-info-offline',
                    _InfoFailure.permission => 'sg-msg-info-permission',
                    _InfoFailure.error => 'sg-msg-info-error',
                  };
                  return Column(
                    key: ValueKey(key),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          SgIcon(
                            'shield-warning',
                            size: SgTokens.space[5],
                            color: failure == _InfoFailure.error
                                ? theme.danger
                                : theme.warning,
                          ),
                          SizedBox(width: SgTokens.space[1]),
                          Expanded(
                            child: SgBidiText(
                              message,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: theme.text),
                              direction: Directionality.of(context),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: SgTokens.space[2]),
                      SgTonalButton(
                        key: const ValueKey('sg-msg-info-retry'),
                        label: l10n.msgInfoRetry,
                        onPressed: _retry,
                      ),
                    ],
                  );
                }
                final info = snapshot.data ?? SgMessageInfo.empty(widget.entry.id);
                if (info.isEmpty) {
                  return Padding(
                    key: const ValueKey('sg-msg-info-empty'),
                    padding: EdgeInsets.symmetric(vertical: SgTokens.space[3]),
                    child: SgEmptyState(
                      variant: SgEmptyStateVariant.chat,
                      title: l10n.msgInfoEmpty,
                      message: l10n.msgInfoEmpty,
                    ),
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SgBidiText(
                      l10n.msgInfoCounts(
                        info.deliveredCount,
                        info.totalMembers,
                        info.readCount,
                      ),
                      key: const ValueKey('sg-msg-info-counts'),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                      direction: Directionality.of(context),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgBidiText(
                      l10n.msgInfoTimelineTitle,
                      style: Theme.of(
                        context,
                      ).textTheme.titleSmall?.copyWith(color: theme.text),
                      direction: Directionality.of(context),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    for (final event in info.timeline)
                      Padding(
                        key: ValueKey('sg-msg-info-event-${event.label.name}'),
                        padding: EdgeInsets.symmetric(
                          vertical: SgTokens.space[0],
                        ),
                        child: Row(
                          children: [
                            SgIcon(
                              _eventIcon(event.label),
                              size: SgTokens.component.bubbleIcon,
                              color: theme.accentFill,
                            ),
                            SizedBox(width: SgTokens.space[1]),
                            Expanded(
                              flex: 3,
                              child: SgBidiText(
                                _eventLabel(l10n, event.label),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: theme.text),
                                direction: Directionality.of(context),
                              ),
                            ),
                            SizedBox(width: SgTokens.space[1]),
                            Flexible(
                              flex: 2,
                              child: SgBidiText(
                                _time(context, event.atMs),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: theme.text2),
                                direction: Directionality.of(context),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                      ),
                    SizedBox(height: SgTokens.space[2]),
                    if (info.listVisible) ...[
                      SgBidiText(
                        l10n.msgInfoMembersTitle,
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: theme.text),
                        direction: Directionality.of(context),
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      for (final member in info.members)
                        Padding(
                          key: ValueKey(
                            'sg-msg-info-member-${member.memberId}',
                          ),
                          padding: EdgeInsets.symmetric(
                            vertical: SgTokens.space[0],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: SgBidiText(
                                  member.memberId,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: theme.text),
                                  direction: Directionality.of(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: SgTokens.space[1]),
                              if (member.deliveredAtMs == null)
                                Flexible(
                                  child: SgBidiText(
                                    l10n.msgInfoMemberPending,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: theme.text2),
                                    direction: Directionality.of(context),
                                    textAlign: TextAlign.end,
                                  ),
                                )
                              else
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      SgBidiText(
                                        l10n.msgInfoMemberDelivered(
                                          _time(context, member.deliveredAtMs!),
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: theme.text2),
                                        direction: Directionality.of(context),
                                        textAlign: TextAlign.end,
                                      ),
                                      if (member.readAtMs != null)
                                        SgBidiText(
                                          l10n.msgInfoMemberRead(
                                            _time(context, member.readAtMs!),
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(color: theme.text2),
                                          direction: Directionality.of(context),
                                          textAlign: TextAlign.end,
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ] else
                      SgBidiText(
                        l10n.msgInfoCountsOnly(info.totalMembers),
                        key: const ValueKey('sg-msg-info-counts-only'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: theme.text2),
                        direction: Directionality.of(context),
                      ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

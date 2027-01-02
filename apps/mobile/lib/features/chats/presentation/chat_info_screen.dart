// @summary Chat info screen SCR-031 at /chats/{chatId}/info: chat title, persona, labels, pinned messages sheet and links to the media gallery.
// SG:SCR-031 — Chat info screen at /chats/{chatId}/info.
// SG:ORG-06 — pinned messages count with the full list sheet and unpin.
// SG:PER-01 — shows the persona assigned to this chat.
// SG:ORG-08 — shows the labels assigned to this chat.
// SG:STE-31 — shows the Spaces of this chat and lets the user change them.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_organisation_controller.dart';
import '../application/sg_organisation_providers.dart';
import '../application/sg_spaces_controller.dart';
import 'chat_list_widgets.dart';
import 'organisation_widgets.dart';
import 'spaces_widgets.dart';

class SgChatInfoScreen extends ConsumerWidget {
  const SgChatInfoScreen({
    super.key,
    required this.chatId,
    this.controller,
  });

  final String chatId;
  final SgChatInfoController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacesController = ref
        .watch(sgSpacesControllerProvider)
        .asData
        ?.value;
    if (controller != null) {
      return _ChatInfoBody(
        chatId: chatId,
        controller: controller!,
        spacesController: spacesController,
      );
    }
    final async = ref.watch(sgChatInfoControllerProvider(chatId));
    return async.when(
      loading: () => _ChatInfoScaffold(
        chatId: chatId,
        child: const _ChatInfoLoading(),
      ),
      error: (error, stack) => _ChatInfoScaffold(
        chatId: chatId,
        child: SgChatStatePanel(
          key: const ValueKey('sg-info-error'),
          title: SgLocalizations.of(context).chatInfoError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ChatInfoScaffold(
            chatId: chatId,
            child: SgChatStatePanel(
              key: const ValueKey('sg-info-permission'),
              title: SgLocalizations.of(context).chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _ChatInfoBody(
          chatId: chatId,
          controller: controller,
          spacesController: spacesController,
        );
      },
    );
  }
}

class _ChatInfoLoading extends StatelessWidget {
  const _ChatInfoLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-info-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.card),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _ChatInfoScaffold extends StatelessWidget {
  const _ChatInfoScaffold({required this.chatId, required this.child});

  final String chatId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-info-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.chatInfoTitle),
        actions: [
          SgIconButton(
            key: const ValueKey('sg-info-media-link'),
            icon: 'image',
            semanticLabel: l10n.mediaTitle,
            onPressed: () =>
                Navigator.of(context).pushNamed('/chats/$chatId/media'),
          ),
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

class _ChatInfoBody extends StatelessWidget {
  const _ChatInfoBody({
    required this.chatId,
    required this.controller,
    this.spacesController,
  });

  final String chatId;
  final SgChatInfoController controller;
  final SgSpacesController? spacesController;

  Future<void> _openPinned(BuildContext context, SgChatInfoData data) async {
    final l10n = SgLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.pinnedOpenList,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final pinned = controller.data?.pinned ?? data.pinned;
            final theme = SgTheme.of(context);
            return Column(
              key: const ValueKey('sg-info-pinned-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pinned.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(SgTokens.space[4]),
                    child: SgBidiText(
                      l10n.pinnedEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                    ),
                  )
                else
                  for (final item in pinned)
                    Padding(
                      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                      child: Row(
                        children: [
                          Expanded(
                            child: SgBidiText(
                              item.body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              direction: Directionality.of(context),
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(color: theme.text),
                            ),
                          ),
                          SgIconButton(
                            key: ValueKey('sg-info-unpin-${item.messageId}'),
                            icon: 'push-pin',
                            variant: SgIconButtonVariant.toggle,
                            selected: true,
                            semanticLabel: l10n.pinnedUnpin,
                            onPressed: controller.busy
                                ? null
                                : () => unawaited(
                                    controller.unpin(item.messageId),
                                  ),
                          ),
                        ],
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        if (status == SgOrgStatus.loading) {
          return _ChatInfoScaffold(
            chatId: chatId,
            child: const _ChatInfoLoading(),
          );
        }
        if (status != SgOrgStatus.ready || controller.data == null) {
          final offline = status == SgOrgStatus.offline;
          final denied = status == SgOrgStatus.permissionDenied;
          return _ChatInfoScaffold(
            chatId: chatId,
            child: SgChatStatePanel(
              key: ValueKey(
                offline
                    ? 'sg-info-offline'
                    : denied
                    ? 'sg-info-permission'
                    : 'sg-info-error',
              ),
              title: offline
                  ? l10n.chatsOffline
                  : denied
                  ? l10n.chatsPermissionDenied
                  : l10n.chatInfoError,
              icon: denied ? 'lock-key' : 'chat-circle-dots',
              actionLabel: denied ? null : l10n.chatsRetry,
              onAction: denied ? null : () => unawaited(controller.refresh()),
            ),
          );
        }
        final data = controller.data!;
        final sectionStyle = Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: theme.text2);
        final valueStyle = Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: theme.text);
        return _ChatInfoScaffold(
          chatId: chatId,
          child: ListView(
            key: const ValueKey('sg-info-list'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            children: [
              Container(
                padding: EdgeInsets.all(SgTokens.space[3]),
                decoration: BoxDecoration(
                  color: theme.s1,
                  borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                  border: Border.all(color: theme.line),
                ),
                child: Row(
                  children: [
                    SgIcon(
                      'chat-circle-dots',
                      size: SgTokens.space[7],
                      color: theme.accentFill,
                    ),
                    SizedBox(width: SgTokens.space[3]),
                    Expanded(
                      child: SgBidiText(
                        data.displayTitle,
                        key: const ValueKey('sg-info-title'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: theme.text,
                              fontWeight: FontWeight.w600,
                            ),
                        direction: Directionality.of(context),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(l10n.chatInfoPersona, style: sectionStyle),
              SizedBox(height: SgTokens.space[1]),
              Row(
                key: const ValueKey('sg-info-persona'),
                children: [
                  SgIcon(
                    'mask-happy',
                    size: SgTokens.space[5],
                    color: theme.accentFill,
                  ),
                  SizedBox(width: SgTokens.space[1]),
                  Expanded(
                    child: SgBidiText(
                      data.persona == null
                          ? l10n.personaSpeakingAsSelf
                          : l10n.personaSpeakingAs(data.persona!.name),
                      style: valueStyle,
                      direction: Directionality.of(context),
                    ),
                  ),
                ],
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(l10n.labelsTitle, style: sectionStyle),
              SizedBox(height: SgTokens.space[1]),
              Row(
                key: const ValueKey('sg-info-labels'),
                children: [
                  SgLabelDots(
                    colors: data.labels
                        .map((label) => label.color)
                        .toList(growable: false),
                  ),
                  if (data.labels.isNotEmpty) SizedBox(width: SgTokens.space[1]),
                  Expanded(
                    child: SgBidiText(
                      sgLabelNamesText(l10n, data.labels),
                      style: valueStyle,
                      direction: Directionality.of(context),
                    ),
                  ),
                ],
              ),
              if (spacesController != null) ...<Widget>[
                SizedBox(height: SgTokens.space[3]),
                SgChatSpacesSection(
                  chatId: chatId,
                  spacesController: spacesController!,
                ),
              ],
              SizedBox(height: SgTokens.space[3]),
              SgTonalButton(
                key: const ValueKey('sg-info-pinned'),
                label: l10n.pinnedCount(data.pinned.length),
                icon: 'push-pin',
                onPressed: () => unawaited(_openPinned(context, data)),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTonalButton(
                key: const ValueKey('sg-info-media'),
                label: l10n.mediaGalleryCount(data.mediaCount),
                icon: 'image',
                onPressed: () =>
                    Navigator.of(context).pushNamed('/chats/$chatId/media'),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.chatInfoStarredCount(data.starredCount),
                key: const ValueKey('sg-info-starred-count'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

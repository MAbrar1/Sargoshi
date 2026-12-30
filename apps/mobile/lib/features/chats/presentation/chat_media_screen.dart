// @summary Chat media gallery screen SCR-032 at /chats/{chatId}/media: cached link preview images and media message kinds for one chat with loading, empty, error, offline and permission states.
// SG:SCR-032 — chat media gallery screen at /chats/{chatId}/media.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_icon.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';
import 'org_shared.dart';

class SgChatMediaScreen extends ConsumerWidget {
  const SgChatMediaScreen({super.key, required this.chatId, this.controller});

  final String chatId;
  final SgOrganisationController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _MediaBody(chatId: chatId, controller: controller!);
    }
    final tag = 'media:$chatId';
    final async = ref.watch(sgOrganisationControllerProvider(tag));
    return async.when(
      loading: () => SgOrgScaffold(
        screenKey: const ValueKey('sg-chatmedia-screen'),
        title: l10n.chatMediaTitle,
        child: const SgOrgLoading(),
      ),
      error: (error, stack) => SgOrgScaffold(
        screenKey: const ValueKey('sg-chatmedia-screen'),
        title: l10n.chatMediaTitle,
        child: SgChatStatePanel(
          title: l10n.orgError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgOrganisationControllerProvider(tag)),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return SgOrgScaffold(
            screenKey: const ValueKey('sg-chatmedia-screen'),
            title: l10n.chatMediaTitle,
            child: SgChatStatePanel(
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _MediaBody(chatId: chatId, controller: controller);
      },
    );
  }
}

class _MediaBody extends StatelessWidget {
  const _MediaBody({required this.chatId, required this.controller});

  final String chatId;
  final SgOrganisationController controller;

  String _host(String url) {
    final uri = Uri.tryParse(url);
    return uri?.host.isNotEmpty == true ? uri!.host : url;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SgOrgScaffold(
          screenKey: const ValueKey('sg-chatmedia-screen'),
          title: l10n.chatMediaTitle,
          child: SgOrgStateContent(
            status: controller.status,
            onRetry: () => unawaited(controller.loadMedia(chatId)),
            emptyTitle: l10n.chatMediaEmptyTitle,
            emptyBody: l10n.chatMediaEmptyBody,
            emptyIcon: 'image-square',
            readyBuilder: (context) => ListView.builder(
              key: const ValueKey('sg-chatmedia-list'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              itemCount: controller.media.length,
              itemBuilder: (context, index) {
                final item = controller.media[index];
                return _MediaRow(
                  item: item,
                  host: item.url.isEmpty ? '' : _host(item.url),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _MediaRow extends StatelessWidget {
  const _MediaRow({required this.item, required this.host});

  final SgMediaItem item;
  final String host;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    final icon = switch (item.kind) {
      'voice' => 'microphone',
      'file' => 'file-text',
      _ => 'image-square',
    };
    return Container(
      key: ValueKey('sg-media-item-${item.messageId}'),
      margin: EdgeInsets.only(bottom: SgTokens.space[1]),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Row(
        children: [
          Container(
            width: SgTokens.space[8],
            height: SgTokens.space[8],
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.s2,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
            child: SgIcon(icon, size: SgTokens.space[5], color: theme.accentFill),
          ),
          SizedBox(width: SgTokens.space[2]),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SgBidiText(
                  item.title.isEmpty ? l10n.chatMediaTitle : item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text),
                ),
                if (host.isNotEmpty)
                  SgBidiText(
                    host,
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

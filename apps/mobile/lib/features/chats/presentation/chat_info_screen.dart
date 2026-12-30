// @summary Chat info screen SCR-031 at /chats/{chatId}/info: chat title, counts, many colour labels, assigned persona, burner username and link to the media gallery.
// SG:SCR-031 — chat info screen at /chats/{chatId}/info.
// SG:ORG-08 — many colour labels per chat can be toggled here.
// SG:PER-01 — assign a persona to this chat only.
// SG:STA-06 — persona created in the manager is assigned to a chat here.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';
import 'org_shared.dart';

class SgChatInfoScreen extends ConsumerWidget {
  const SgChatInfoScreen({super.key, required this.chatId, this.controller});

  final String chatId;
  final SgOrganisationController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _ChatInfoBody(chatId: chatId, controller: controller!);
    }
    final tag = 'chatInfo:$chatId';
    final async = ref.watch(sgOrganisationControllerProvider(tag));
    return async.when(
      loading: () => SgOrgScaffold(
        screenKey: const ValueKey('sg-chatinfo-screen'),
        title: l10n.chatInfoTitle,
        child: const SgOrgLoading(),
      ),
      error: (error, stack) => SgOrgScaffold(
        screenKey: const ValueKey('sg-chatinfo-screen'),
        title: l10n.chatInfoTitle,
        child: SgChatStatePanel(
          title: l10n.orgError,
          actionLabel: l10n.chatsRetry,
          onAction: () =>
              ref.invalidate(sgOrganisationControllerProvider(tag)),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return SgOrgScaffold(
            screenKey: const ValueKey('sg-chatinfo-screen'),
            title: l10n.chatInfoTitle,
            child: SgChatStatePanel(
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _ChatInfoBody(chatId: chatId, controller: controller);
      },
    );
  }
}

class _ChatInfoBody extends StatelessWidget {
  const _ChatInfoBody({required this.chatId, required this.controller});

  final String chatId;
  final SgOrganisationController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        final info = controller.chatInfo;
        return SgOrgScaffold(
          screenKey: const ValueKey('sg-chatinfo-screen'),
          title: l10n.chatInfoTitle,
          child: SgOrgStateContent(
            status: status,
            onRetry: () => unawaited(controller.loadChatInfo(chatId)),
            emptyTitle: l10n.chatInfoNotFound,
            emptyBody: l10n.chatInfoNotFoundBody,
            emptyIcon: 'user-circle',
            readyBuilder: (context) {
              if (info == null) {
                return const SgOrgLoading();
              }
              return ListView(
                key: const ValueKey('sg-chatinfo-list'),
                padding: EdgeInsets.all(SgTokens.space[2]),
                children: [
                  Row(
                    children: [
                      Container(
                        width: SgTokens.space[8],
                        height: SgTokens.space[8],
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.s2,
                          border: Border.all(color: theme.accentFill),
                        ),
                        child: SgIcon(
                          'user-circle',
                          size: SgTokens.space[6],
                          color: theme.accentFill,
                        ),
                      ),
                      SizedBox(width: SgTokens.space[2]),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SgBidiText(
                              info.title,
                              key: const ValueKey('sg-chatinfo-title'),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: theme.text),
                            ),
                            SgBidiText(
                              info.lastPreview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: theme.text2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  Row(
                    children: [
                      _stat(
                        context,
                        'sg-chatinfo-messages',
                        l10n.chatInfoMessages,
                        info.messageCount,
                      ),
                      _stat(
                        context,
                        'sg-chatinfo-starred',
                        l10n.chatInfoStarred,
                        info.starredCount,
                      ),
                      _stat(
                        context,
                        'sg-chatinfo-pinned',
                        l10n.chatInfoPinned,
                        info.pinnedCount,
                      ),
                    ],
                  ),
                  if (info.burnerUsername != null)
                    Padding(
                      padding: EdgeInsets.only(top: SgTokens.space[2]),
                      child: SgBidiText(
                        l10n.chatInfoBurner(info.burnerUsername!),
                        key: const ValueKey('sg-chatinfo-burner'),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: theme.text2),
                      ),
                    ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.chatInfoLabelsSection,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: theme.text),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  if (controller.labels.isEmpty)
                    SgBidiText(
                      l10n.chatInfoNoLabels,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: theme.text2),
                    )
                  else
                    Wrap(
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        for (final label in controller.labels)
                          SgChip(
                            key: ValueKey('sg-chatinfo-label-${label.id}'),
                            label: label.name,
                            icon: 'star',
                            variant: SgChipVariant.filter,
                            selected: info.labelIds.contains(label.id),
                            onSelected: (_) => unawaited(
                              controller
                                  .toggleChatLabel(chatId, label.id)
                                  .then((_) => controller.loadChatInfo(chatId)),
                            ),
                          ),
                      ],
                    ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.chatInfoPersonaSection,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: theme.text),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      SgChip(
                        key: const ValueKey('sg-chatinfo-persona-none'),
                        label: l10n.personaNone,
                        variant: SgChipVariant.filter,
                        selected: info.personaId == null,
                        onSelected: (_) => unawaited(
                          controller
                              .assignPersona(chatId, null)
                              .then((_) => controller.loadChatInfo(chatId)),
                        ),
                      ),
                      for (final persona in controller.personas)
                        SgChip(
                          key: ValueKey('sg-chatinfo-persona-${persona.id}'),
                          label: persona.name,
                          icon: 'mask-happy',
                          variant: SgChipVariant.filter,
                          selected: info.personaId == persona.id,
                          onSelected: (_) => unawaited(
                            controller
                                .assignPersona(chatId, persona.id)
                                .then((_) => controller.loadChatInfo(chatId)),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgPressable(
                    key: const ValueKey('sg-chatinfo-media-link'),
                    onTap: () => Navigator.of(
                      context,
                    ).pushNamed('/chats/${Uri.encodeComponent(chatId)}/media'),
                    semanticLabel: l10n.chatMediaTitle,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['card']!,
                    ),
                    builder: (context, state) => Container(
                      constraints: BoxConstraints(
                        minHeight: SgTokens.target.min,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: SgTokens.space[2],
                      ),
                      decoration: BoxDecoration(
                        color: state == SgPressableState.pressed
                            ? theme.s2
                            : theme.s1,
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['card']!,
                        ),
                        border: Border.all(color: theme.line),
                      ),
                      child: Row(
                        children: [
                          SgIcon(
                            'image-square',
                            size: SgTokens.space[5],
                            color: theme.accentFill,
                          ),
                          SizedBox(width: SgTokens.space[2]),
                          Expanded(
                            child: SgBidiText(
                              l10n.chatMediaTitle,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: theme.text),
                            ),
                          ),
                          SgIcon(
                            'arrow-bend-up-right',
                            size: SgTokens.space[4],
                            color: theme.text2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _stat(BuildContext context, String key, String label, int value) {
    final theme = SgTheme.of(context);
    return Expanded(
      child: Container(
        key: ValueKey(key),
        margin: EdgeInsets.symmetric(horizontal: SgTokens.space[0]),
        padding: EdgeInsets.all(SgTokens.space[2]),
        decoration: BoxDecoration(
          color: theme.s1,
          borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
          border: Border.all(color: theme.line),
        ),
        child: Column(
          children: [
            SgBidiText(
              '$value',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            SgBidiText(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
          ],
        ),
      ),
    );
  }
}

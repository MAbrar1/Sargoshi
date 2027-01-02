// @summary Space switcher sheet SCR-187: Spaces with unread dots, lock icon, active marker, reorder and edit, plus preset and custom Space creation.
// SG:SCR-187 — Space switcher sheet opened by the chat list Space chip.
// SG:CMP-33 — Space switcher chip and sheet with unread dots per Space.
// SG:SPC-01 — switch between Personal, Work, Family, School and custom Spaces; locked Spaces show a lock icon.
// SG:STE-32 — Spaces can be created, reordered, edited, locked and given notifications.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_list_controller.dart';
import '../application/sg_spaces_controller.dart';
import 'chat_list_widgets.dart';
import 'spaces_widgets.dart';

/// Loading skeleton for the Space switcher sheet. SG:SCR-187
class _SpaceSwitcherLoading extends StatelessWidget {
  const _SpaceSwitcherLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-space-switcher-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

/// Opens the Space switcher sheet for the chat list. SG:SCR-187 CMP-33
Future<void> showSgSpaceSwitcherSheet(
  BuildContext context, {
  required SgChatListController controller,
}) {
  return showSgBottomSheet<void>(
    context,
    builder: (_) => SgSpaceSwitcherSheet(controller: controller),
  );
}

class SgSpaceSwitcherSheet extends StatelessWidget {
  const SgSpaceSwitcherSheet({super.key, required this.controller});

  final SgChatListController controller;

  Future<void> _createPreset(
    BuildContext context,
    SgSpacesController spaces,
    SgSpacePreset preset,
  ) async {
    final created = await spaces.createSpace(
      id: preset.id,
      name: preset.name,
      icon: preset.icon,
      color: preset.color,
    );
    if (created == null) return;
    await controller.selectSpace(created.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final spaces = controller.spacesController;
    final listenable = spaces == null
        ? controller
        : Listenable.merge(<Listenable>[controller, spaces]);
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final items = controller.spaces;
        final unread = controller.spaceUnread;
        final existingIds = items.map((space) => space.id).toSet();
        final status = spaces?.status;
        Widget content;
        if (spaces != null && status == SgSpacesStatus.loading) {
          content = const _SpaceSwitcherLoading();
        } else if (spaces != null &&
            (status == SgSpacesStatus.error ||
                status == SgSpacesStatus.offline ||
                status == SgSpacesStatus.permissionDenied)) {
          final denied = status == SgSpacesStatus.permissionDenied;
          content = SgChatStatePanel(
            key: const ValueKey('sg-space-switcher-error'),
            title: status == SgSpacesStatus.offline
                ? l10n.spaceOffline
                : denied
                ? l10n.spacePermission
                : l10n.spaceError,
            icon: denied ? 'lock-key' : 'cloud-slash',
            actionLabel: denied ? null : l10n.chatsRetry,
            onAction: denied ? null : () => unawaited(spaces.refresh()),
          );
        } else {
          content = SingleChildScrollView(
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (items.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: SgTokens.space[4]),
                    child: SgBidiText(
                      l10n.spaceEmptyBody,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                      direction: Directionality.of(context),
                    ),
                  )
                else
                  for (var index = 0; index < items.length; index++)
                    _SpaceRow(
                      key: ValueKey('sg-space-row-${items[index].id}'),
                      space: items[index],
                      index: index,
                      total: items.length,
                      unread: unread[items[index].id] ?? 0,
                      selected: items[index].id == controller.spaceId,
                      locked: spaces?.isSpaceLocked(items[index]) ?? false,
                      busy: spaces?.busy ?? false,
                      onSelect: () {
                        Navigator.of(context).pop();
                        unawaited(controller.selectSpace(items[index].id));
                      },
                      onMoveUp: spaces == null || index == 0
                          ? null
                          : () => unawaited(
                              spaces.moveSpace(items[index].id, -1),
                            ),
                      onMoveDown:
                          spaces == null || index == items.length - 1
                          ? null
                          : () => unawaited(
                              spaces.moveSpace(items[index].id, 1),
                            ),
                      onEdit: () {
                        Navigator.of(context).pop();
                        unawaited(
                          Navigator.of(context).pushNamed(
                            '/spaces/${Uri.encodeComponent(items[index].id)}',
                          ),
                        );
                      },
                    ),
                if (spaces != null) ...<Widget>[
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.spaceQuickCreate,
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: <Widget>[
                      for (final preset in sgSpacePresets)
                        if (!existingIds.contains(preset.id))
                          SgChip(
                            key: ValueKey('sg-space-preset-${preset.id}'),
                            label: sgSpacePresetName(l10n, preset),
                            icon: preset.icon,
                            variant: SgChipVariant.assist,
                            enabled: !spaces.busy,
                            onPressed: () => unawaited(
                              _createPreset(context, spaces, preset),
                            ),
                          ),
                      SgChip(
                        key: const ValueKey('sg-space-create-custom'),
                        label: l10n.spaceCustom,
                        icon: 'note-pencil',
                        variant: SgChipVariant.assist,
                        onPressed: () {
                          Navigator.of(context).pop();
                          unawaited(
                            Navigator.of(context).pushNamed('/spaces/new'),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        }
        return SgBottomSheet(
          key: const ValueKey('sg-space-switcher'),
          title: l10n.spaceSwitcherTitle,
          onClose: () => Navigator.of(context).pop(),
          closeLabel: l10n.chatMenuClose,
          semanticLabel: l10n.spaceSwitcherTitle,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (spaces?.offlineBanner ?? false)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-space-switcher-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.spaceOffline,
                    actionLabel: l10n.chatsRetry,
                    onAction: () => unawaited(spaces!.refresh()),
                  ),
                ),
              if (spaces?.permissionBanner ?? false)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-space-switcher-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.spacePermission,
                  ),
                ),
              Flexible(child: content),
            ],
          ),
        );
      },
    );
  }
}

class _SpaceRow extends StatelessWidget {
  const _SpaceRow({
    super.key,
    required this.space,
    required this.index,
    required this.total,
    required this.unread,
    required this.selected,
    required this.locked,
    required this.busy,
    required this.onSelect,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onEdit,
  });

  final SgSpace space;
  final int index;
  final int total;
  final int unread;
  final bool selected;
  final bool locked;
  final bool busy;
  final VoidCallback onSelect;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final name = sgSpaceName(l10n, space);
    final rowLabel = unread > 0
        ? l10n.spaceUnreadSemantic(name, '$unread')
        : name;
    return Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
      child: Container(
        decoration: BoxDecoration(
          color: theme.s1,
          borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
          border: Border.all(
            color: selected ? theme.accentFill : theme.line,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: SgPressable(
                onTap: onSelect,
                minHeight: SgTokens.target.comfortable,
                semanticLabel: rowLabel,
                semanticSelected: selected,
                borderRadius: BorderRadius.circular(
                  SgTokens.radius['card']!,
                ),
                builder: (context, state) => Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[2],
                    vertical: SgTokens.space[1],
                  ),
                  child: Row(
                    children: [
                      SgSpaceAvatar(icon: space.icon, colorId: space.color),
                      SizedBox(width: SgTokens.space[2]),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SgBidiText(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: theme.text),
                              direction: Directionality.of(context),
                            ),
                            if (unread > 0)
                              SgBidiText(
                                l10n.foldersUnreadCount(unread),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: theme.text2),
                                direction: Directionality.of(context),
                              ),
                          ],
                        ),
                      ),
                      if (locked) ...<Widget>[
                        SgIcon(
                          'lock-key',
                          size: SgTokens.space[4],
                          color: theme.text2,
                        ),
                        SizedBox(width: SgTokens.space[1]),
                      ],
                      if (unread > 0) ...<Widget>[
                        SgSpaceUnreadDot(
                          count: unread,
                          semanticLabel: l10n.spaceUnreadSemantic(
                            name,
                            '$unread',
                          ),
                        ),
                        SizedBox(width: SgTokens.space[1]),
                      ],
                      if (selected)
                        SgIcon(
                          'seal-check',
                          size: SgTokens.space[5],
                          color: theme.accentFill,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (onMoveUp != null)
              SgIconButton(
                key: ValueKey('sg-space-up-${space.id}'),
                icon: 'arrow-bend-up-left',
                semanticLabel: l10n.spaceMoveUp,
                enabled: !busy,
                onPressed: onMoveUp!,
              ),
            if (onMoveDown != null)
              SgIconButton(
                key: ValueKey('sg-space-down-${space.id}'),
                icon: 'arrow-bend-up-right',
                semanticLabel: l10n.spaceMoveDown,
                enabled: !busy,
                onPressed: onMoveDown!,
              ),
            SgIconButton(
              key: ValueKey('sg-space-edit-${space.id}'),
              icon: 'pencil-simple',
              semanticLabel: l10n.spaceEdit,
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

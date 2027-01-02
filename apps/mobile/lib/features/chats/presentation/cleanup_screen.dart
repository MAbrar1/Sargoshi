// @summary Clean-up rules screen SCR-210 at /settings/chats/cleanup: auto-archive inactive chats after Off, 30, 90 or 180 days and large media suggestions, always with undo, with loading, empty, error, offline, permission, RTL and 200% states.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_management.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_chat_management_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgCleanupScreen extends ConsumerWidget {
  const SgCleanupScreen({super.key, this.controller});

  final SgChatManagementController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (controller != null) {
      return _CleanupScaffold(child: _CleanupBody(controller: controller!));
    }
    final async = ref.watch(sgChatManagementControllerProvider);
    return async.when(
      loading: () => const _CleanupScaffold(child: _CleanupLoading()),
      error: (error, stack) => _CleanupScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-cleanup-error'),
          title: SgLocalizations.of(context).cleanupError,
          actionLabel: SgLocalizations.of(context).chatsRetry,
          onAction: () => ref.invalidate(sgChatManagementControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _CleanupScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-cleanup-permission'),
              title: SgLocalizations.of(context).chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _CleanupBody(controller: controller);
      },
    );
  }
}

class _CleanupLoading extends StatelessWidget {
  const _CleanupLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-cleanup-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _CleanupScaffold extends StatelessWidget {
  const _CleanupScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-cleanup-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.chatCleanupTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _CleanupBody extends StatefulWidget {
  const _CleanupBody({required this.controller});

  final SgChatManagementController controller;

  @override
  State<_CleanupBody> createState() => _CleanupBodyState();
}

class _CleanupBodyState extends State<_CleanupBody> {
  final Set<String> _selectedMedia = <String>{};
  int? _resultCount;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: theme.text2);
    return _CleanupScaffold(
      child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        if (status == SgManagementStatus.loading) {
          return const _CleanupLoading();
        }
        if (status == SgManagementStatus.error) {
          return SgChatStatePanel(
            key: const ValueKey('sg-cleanup-error'),
            title: l10n.cleanupError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        }
        if (status == SgManagementStatus.offline) {
          return SgChatStatePanel(
            key: const ValueKey('sg-cleanup-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            actionKey: const ValueKey('sg-cleanup-retry'),
            onAction: () => unawaited(controller.refresh()),
          );
        }
        if (status == SgManagementStatus.permissionDenied) {
          return SgChatStatePanel(
            key: const ValueKey('sg-cleanup-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        }
        final suggestions = controller.cleanupSuggestions;
        final chats = suggestions.where((s) => s.kind == 'chat').toList();
        final media = suggestions.where((s) => s.kind == 'media').toList();
        final hasUndo = controller.lastCleanupUndo != null;
        return SingleChildScrollView(
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: Column(
            key: const ValueKey('sg-cleanup-content'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.cleanupAutoArchiveLabel,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgSegmentedControl<int>(
                key: const ValueKey('sg-cleanup-auto-days'),
                semanticLabel: l10n.cleanupAutoArchiveLabel,
                value: controller.autoArchiveDays,
                onChanged: (value) =>
                    unawaited(controller.setAutoArchiveDays(value)),
                options: [
                  for (final days in SgAutoArchiveSetting.options)
                    SgSegment<int>(
                      value: days,
                      label: days == 0
                          ? l10n.cleanupOff
                          : l10n.cleanupDays(days),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              if (controller.autoArchiveDays > 0)
                Wrap(
                  spacing: SgTokens.space[2],
                  runSpacing: SgTokens.space[1],
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SgTonalButton(
                      key: const ValueKey('sg-cleanup-archive'),
                      icon: 'archive',
                      label: l10n.cleanupArchiveNow,
                      onPressed: () async {
                        final count = await controller.runAutoArchive();
                        if (!mounted) return;
                        setState(() => _resultCount = count);
                      },
                    ),
                    SgBidiText(
                      chats.isEmpty
                          ? l10n.cleanupSuggestionsEmpty
                          : l10n.cleanupDays(controller.autoArchiveDays),
                      style: labelStyle,
                      direction: Directionality.of(context),
                    ),
                  ],
                ),
              if (controller.autoArchiveDays > 0 && chats.isNotEmpty) ...[
                SizedBox(height: SgTokens.space[2]),
                for (final item in chats)
                  Padding(
                    key: ValueKey('sg-cleanup-chat-${item.chatId}'),
                    padding: EdgeInsets.symmetric(vertical: SgTokens.space[1]),
                    child: Row(
                      children: [
                        SgIcon(
                          'archive',
                          size: SgTokens.space[5],
                          color: theme.text2,
                        ),
                        SizedBox(width: SgTokens.space[2]),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SgBidiText(
                                item.title,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: theme.text),
                                direction: Directionality.of(context),
                              ),
                              SgBidiText(
                                l10n.cleanupInactiveChat,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: theme.text2),
                                direction: Directionality.of(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              SizedBox(height: SgTokens.space[4]),
              SgBidiText(
                l10n.cleanupMediaTitle,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.cleanupMediaBody,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[2]),
              if (media.isEmpty)
                SgBidiText(
                  l10n.cleanupSuggestionsEmpty,
                  key: const ValueKey('sg-cleanup-empty'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                )
              else ...[
                for (final item in media)
                  Padding(
                    padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                    child: SgChip(
                      key: ValueKey('sg-cleanup-media-${item.id}'),
                      label: '${item.title} · ${sgFormatBytes(item.sizeBytes)}',
                      icon: 'trash',
                      variant: SgChipVariant.filter,
                      selected: _selectedMedia.contains(item.id),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _selectedMedia.add(item.id);
                        } else {
                          _selectedMedia.remove(item.id);
                        }
                      }),
                    ),
                  ),
                SizedBox(height: SgTokens.space[1]),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SgTonalButton(
                    key: const ValueKey('sg-cleanup-clear'),
                    icon: 'trash',
                    label: l10n.cleanupMediaClear,
                    onPressed: _selectedMedia.isEmpty
                        ? null
                        : () async {
                            final count = await controller.clearLargeMedia(
                              _selectedMedia.toList(),
                            );
                            if (!mounted) return;
                            setState(() {
                              _selectedMedia.clear();
                              _resultCount = count;
                            });
                          },
                  ),
                ),
              ],
              if (_resultCount != null || hasUndo) ...[
                SizedBox(height: SgTokens.space[3]),
                Wrap(
                  spacing: SgTokens.space[2],
                  runSpacing: SgTokens.space[1],
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_resultCount != null)
                      SgBidiText(
                        l10n.cleanupArchivedCount(_resultCount!),
                        key: const ValueKey('sg-cleanup-result'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: theme.text2),
                        direction: Directionality.of(context),
                      ),
                    if (hasUndo)
                      SgTonalButton(
                        key: const ValueKey('sg-cleanup-undo'),
                        icon: 'clock-counter-clockwise',
                        label: l10n.cleanupUndo,
                        onPressed: () async {
                          await controller.undoCleanup();
                          if (!mounted) return;
                          setState(() => _resultCount = null);
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
      ),
    );
  }
}

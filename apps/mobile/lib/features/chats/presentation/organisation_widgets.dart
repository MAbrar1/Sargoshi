// @summary Shared P07A-S06 widgets: stacked pinned bar and list sheet, persona strip with speaking-as label, label dots and the many-label picker sheet.
// SG:ORG-06 — stacked pinned bar with count, tap-to-cycle and the full pinned list sheet.
// SG:ORG-08 — small label dots and the many-label picker with inline label creation.
// SG:PER-01 — persona strip in the composer header with colour rings and a speaking-as label.
import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_organisation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_identity.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';
import '../application/sg_chat_list_controller.dart';

/// Theme colour for a persona colour ring id. SG:PER-01
Color sgPersonaColor(SgTokenTheme theme, String? ring) {
  return switch (ring) {
    'info' => theme.info,
    'success' => theme.success,
    'warning' => theme.warning,
    'danger' => theme.danger,
    'vault' => theme.vault,
    _ => theme.accentFill,
  };
}

/// Localised label name for a persona ring id. SG:PER-01
String sgPersonaRingName(SgLocalizations l10n, String ring) =>
    sgColourName(l10n, ring);

/// Localised colour name for a label or persona ring id. SG:ORG-08 PER-01
String sgColourName(SgLocalizations l10n, String id) {
  return switch (id) {
    'info' => l10n.labelColorInfo,
    'success' => l10n.labelColorSuccess,
    'warning' => l10n.labelColorWarning,
    'danger' => l10n.labelColorDanger,
    'vault' => l10n.labelColorVault,
    _ => l10n.labelColorAccent,
  };
}

/// Localised media kind name for the gallery filters. SG:SCR-032
String sgMediaKindName(SgLocalizations l10n, SgMediaKind kind) {
  return switch (kind) {
    SgMediaKind.image => l10n.mediaKindImage,
    SgMediaKind.video => l10n.mediaKindVideo,
    SgMediaKind.voice => l10n.mediaKindVoice,
    SgMediaKind.file => l10n.mediaKindFile,
  };
}

/// Small colour dots for the labels on one chat row. SG:ORG-08
class SgLabelDots extends StatelessWidget {
  const SgLabelDots({super.key, required this.colors, this.maxDots = 4});

  final List<String> colors;
  final int maxDots;

  @override
  Widget build(BuildContext context) {
    if (colors.isEmpty) return const SizedBox.shrink();
    final theme = SgTheme.of(context);
    final shown = colors.take(maxDots).toList(growable: false);
    return Row(
      key: const ValueKey('sg-chat-label-dots'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final color in shown)
          Padding(
            padding: EdgeInsets.only(right: SgTokens.space[0] / 2),
            child: Container(
              width: SgTokens.space[1],
              height: SgTokens.space[1],
              decoration: BoxDecoration(
                color: sgPersonaColor(theme, color),
                shape: BoxShape.circle,
              ),
            ),
          ),
        if (colors.length > maxDots)
          Padding(
            padding: EdgeInsets.only(left: SgTokens.space[0] / 2),
            child: Text(
              '+${colors.length - maxDots}',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
          ),
      ],
    );
  }
}

/// Stacked pinned bar above the message list: count, current pinned text,
/// tap-to-cycle and long-press for the full list. SG:ORG-06
class SgPinnedBar extends StatelessWidget {
  const SgPinnedBar({
    super.key,
    required this.controller,
    required this.onOpenList,
  });

  final SgChatController controller;
  final VoidCallback onOpenList;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final pinned = controller.pinned;
    if (pinned.isEmpty) return const SizedBox.shrink();
    final current = controller.currentPinned!;
    final index = (controller.pinnedIndex % pinned.length) + 1;
    return Semantics(
      label: l10n.pinnedCount(pinned.length),
      button: true,
      child: SgPressable(
        key: const ValueKey('sg-pinned-bar'),
        onTap: controller.cyclePinned,
        onLongPress: onOpenList,
        semanticLabel: l10n.pinnedCount(pinned.length),
        borderRadius: BorderRadius.zero,
        builder: (context, state) => Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[2],
            vertical: SgTokens.space[1],
          ),
          decoration: BoxDecoration(
            color: theme.s1,
            border: Border(bottom: BorderSide(color: theme.line)),
          ),
          child: Row(
            children: [
              SgIcon(
                'push-pin',
                size: SgTokens.space[4],
                color: theme.accentFill,
              ),
              SizedBox(width: SgTokens.space[1]),
              SgBidiText(
                l10n.pinnedCount(pinned.length),
                key: const ValueKey('sg-pinned-count'),
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: theme.accentFill),
              ),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: SgBidiText(
                  current.body,
                  key: const ValueKey('sg-pinned-current'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  direction: Directionality.of(context),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                ),
              ),
              Text(
                '$index/${pinned.length}',
                key: const ValueKey('sg-pinned-position'),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
              SizedBox(width: SgTokens.space[1]),
              SgIconButton(
                key: const ValueKey('sg-pinned-open-list'),
                icon: 'list-checks',
                semanticLabel: l10n.pinnedOpenList,
                onPressed: onOpenList,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full list sheet of pinned messages with unpin actions. SG:ORG-06
Future<void> showSgPinnedSheet(
  BuildContext context,
  SgChatController controller,
) async {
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
          final pinned = controller.pinned;
          final theme = SgTheme.of(context);
          return Column(
            key: const ValueKey('sg-pinned-sheet'),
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
                    child: Container(
                      key: ValueKey('sg-pinned-item-${item.messageId}'),
                      padding: EdgeInsets.all(SgTokens.space[2]),
                      decoration: BoxDecoration(
                        color: theme.s2,
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['button']!,
                        ),
                      ),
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
                            key: ValueKey('sg-pinned-unpin-${item.messageId}'),
                            icon: 'push-pin',
                            variant: SgIconButtonVariant.toggle,
                            selected: true,
                            semanticLabel: l10n.pinnedUnpin,
                            onPressed: () => unawaited(
                              controller.togglePin(
                                SgTimelineEntry(
                                  id: item.messageId,
                                  direction: SgMessageDirection.incoming,
                                  text: item.body,
                                  timeMs: item.createdAtMs,
                                  state: SgMessageState.sent,
                                  edited: false,
                                  isTombstone: false,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    ),
  );
}

/// Persona strip in the composer header with colour rings and the speaking-as
/// label. SG:PER-01 STA-06
class SgPersonaStrip extends StatelessWidget {
  const SgPersonaStrip({super.key, required this.controller});

  final SgChatController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final personas = controller.personas;
    if (personas.isEmpty) return const SizedBox.shrink();
    final active = controller.chatPersona;
    return Semantics(
      label: active == null
          ? l10n.personaSpeakingAsSelf
          : l10n.personaSpeakingAs(active.name),
      container: true,
      child: Container(
        key: const ValueKey('sg-persona-strip'),
        width: double.infinity,
        color: theme.s1,
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[2],
          vertical: SgTokens.space[1],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SgBidiText(
              active == null
                  ? l10n.personaSpeakingAsSelf
                  : l10n.personaSpeakingAs(active.name),
              key: const ValueKey('sg-speaking-as'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              direction: Directionality.of(context),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: active == null ? theme.text2 : theme.accentFill,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: SgTokens.space[0]),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _PersonaChip(
                    key: const ValueKey('sg-persona-me'),
                    label: l10n.personaSelf,
                    ring: 'accent',
                    selected: active == null,
                    onTap: () => unawaited(controller.assignPersona(null)),
                  ),
                  for (final persona in personas)
                    _PersonaChip(
                      key: ValueKey('sg-persona-chip-${persona.id}'),
                      label: persona.name,
                      ring: persona.colorRing,
                      photo: persona.photo,
                      selected: active?.id == persona.id,
                      onTap: () => unawaited(controller.assignPersona(persona)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonaChip extends StatelessWidget {
  const _PersonaChip({
    super.key,
    required this.label,
    required this.ring,
    required this.selected,
    required this.onTap,
    this.photo,
  });

  final String label;
  final String ring;
  final bool selected;
  final VoidCallback onTap;
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final color = sgPersonaColor(theme, ring);
    return Padding(
      padding: EdgeInsets.only(right: SgTokens.space[1]),
      child: SgPressable(
        onTap: onTap,
        semanticLabel: label,
        semanticSelected: selected,
        borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        builder: (context, state) => Container(
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[1],
            vertical: SgTokens.space[0],
          ),
          decoration: BoxDecoration(
            color: selected ? theme.s2 : Colors.transparent,
            borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
            border: Border.all(
              color: selected ? color : theme.line,
              width: selected
                  ? SgTokens.component.controlBorderWidth
                  : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(SgTokens.space[0] / 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: SgAvatar(
                  name: label,
                  size: SgTokens.space[5],
                  image: photo == null ? null : MemoryImage(photo!),
                  semanticLabel: label,
                ),
              ),
              SizedBox(width: SgTokens.space[0]),
              SgBidiText(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? theme.text : theme.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Many-label picker sheet with inline label creation. SG:ORG-08
Future<void> showSgLabelsSheet(
  BuildContext context,
  SgChatListController controller,
  SgChatSummary chat,
) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _LabelsSheet(
      controller: controller,
      chat: chat,
      l10n: l10n,
    ),
  );
}

class _LabelsSheet extends StatefulWidget {
  const _LabelsSheet({
    required this.controller,
    required this.chat,
    required this.l10n,
  });

  final SgChatListController controller;
  final SgChatSummary chat;
  final SgLocalizations l10n;

  @override
  State<_LabelsSheet> createState() => _LabelsSheetState();
}

class _LabelsSheetState extends State<_LabelsSheet> {
  final TextEditingController _name = TextEditingController();
  String _color = sgLabelColorIds.first;
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  SgChatSummary get _current => widget.controller.allChats
      .where((item) => item.chatId == widget.chat.chatId)
      .firstOrNull ??
      widget.chat;

  Future<void> _create() async {
    final name = _name.text.trim();
    if (!sgValidLabelName(name)) {
      setState(() => _showError = true);
      return;
    }
    final label = await widget.controller.createLabel(
      name: name,
      color: _color,
    );
    if (!mounted) return;
    if (label == null) {
      setState(() => _showError = true);
      return;
    }
    _name.clear();
    setState(() => _showError = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final theme = SgTheme.of(context);
    return SgBottomSheet(
      title: l10n.labelsTitle,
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
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final target = _current;
              return Column(
                key: const ValueKey('sg-labels-sheet'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.controller.labels.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(bottom: SgTokens.space[2]),
                      child: SgBidiText(
                        l10n.labelsEmpty,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: theme.text2),
                      ),
                    )
                  else
                    Wrap(
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        for (final label in widget.controller.labels)
                          SgChip(
                            key: ValueKey('sg-label-${label.id}'),
                            label: label.name,
                            icon: 'star',
                            variant: SgChipVariant.filter,
                            selected: target.labelIds.contains(label.id),
                            onSelected: (selected) {
                              final next = Set<String>.of(target.labelIds);
                              if (selected) {
                                next.add(label.id);
                              } else {
                                next.remove(label.id);
                              }
                              unawaited(
                                widget.controller.setChatLabels(target, next),
                              );
                            },
                          ),
                      ],
                    ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.labelCreate,
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium?.copyWith(color: theme.text2),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgTextField(
                    key: const ValueKey('sg-label-name'),
                    controller: _name,
                    hintText: l10n.labelNameHint,
                    semanticLabel: l10n.labelNameHint,
                    errorText: _showError ? l10n.labelNameError : null,
                    onChanged: (_) {
                      if (_showError) setState(() => _showError = false);
                    },
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      for (final colorId in sgLabelColorIds)
                        Semantics(
                          label: sgColourName(l10n, colorId),
                          button: true,
                          selected: _color == colorId,
                          child: SgPressable(
                            key: ValueKey('sg-label-color-$colorId'),
                            onTap: () => setState(() => _color = colorId),
                            minHeight: SgTokens.target.min,
                            minWidth: SgTokens.target.min,
                            semanticLabel: sgColourName(l10n, colorId),
                            semanticSelected: _color == colorId,
                            builder: (context, state) => Center(
                              child: Container(
                                width: SgTokens.space[5],
                                height: SgTokens.space[5],
                                decoration: BoxDecoration(
                                  color: sgPersonaColor(theme, colorId),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _color == colorId
                                        ? theme.text
                                        : theme.line,
                                    width: _color == colorId
                                        ? SgTokens
                                              .component
                                              .controlBorderWidth
                                        : 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgPrimaryButton(
                    key: const ValueKey('sg-label-create'),
                    label: l10n.labelCreate,
                    icon: 'note-pencil',
                    onPressed: () => unawaited(_create()),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Label name text used in the actions sheet and info screen. SG:ORG-08
String sgLabelNamesText(SgLocalizations l10n, List<SgChatLabel> labels) {
  if (labels.isEmpty) return l10n.labelsNone;
  return labels.map((label) => label.name).join(', ');
}

// @summary Personas manager screen SCR-039 at /you/personas: create and edit personas with colour rings, and manage burner usernames with countdown chips, one auto-extend, revoke and expiry.
// SG:SCR-039 — personas and burner usernames manager at /you/personas.
// SG:PER-01 — create, edit, delete personas with name, bio and colour ring.
// SG:PER-02 — burner usernames with countdown chip, auto-extend once, revoke and expiry archive.
// SG:STA-05 — burner username setting: create, set end date, revoke.
// SG:STA-06 — personas setting: create, assign to a chat from chat info.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';
import 'org_shared.dart';

class SgPersonasScreen extends ConsumerWidget {
  const SgPersonasScreen({super.key, this.controller});

  final SgOrganisationController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _PersonasBody(
        controller: controller!,
        onRetry: () => unawaited(controller!.loadPersonas()),
      );
    }
    final async = ref.watch(sgOrganisationControllerProvider('personas'));
    return async.when(
      loading: () => SgOrgScaffold(
        screenKey: const ValueKey('sg-personas-screen'),
        title: l10n.personasTitle,
        child: const SgOrgLoading(),
      ),
      error: (error, stack) => SgOrgScaffold(
        screenKey: const ValueKey('sg-personas-screen'),
        title: l10n.personasTitle,
        child: SgChatStatePanel(
          title: l10n.orgError,
          actionLabel: l10n.chatsRetry,
          onAction: () =>
              ref.invalidate(sgOrganisationControllerProvider('personas')),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return SgOrgScaffold(
            screenKey: const ValueKey('sg-personas-screen'),
            title: l10n.personasTitle,
            child: SgChatStatePanel(
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _PersonasBody(
          controller: controller,
          onRetry: () =>
              ref.invalidate(sgOrganisationControllerProvider('personas')),
        );
      },
    );
  }
}

class _PersonasBody extends StatelessWidget {
  const _PersonasBody({required this.controller, required this.onRetry});

  final SgOrganisationController controller;
  final VoidCallback onRetry;

  String _countdown(SgLocalizations l10n, int remainingMs) {
    final totalMinutes = remainingMs ~/ 60000;
    final days = totalMinutes ~/ 1440;
    final hours = (totalMinutes % 1440) ~/ 60;
    final minutes = totalMinutes % 60;
    if (days > 0) return l10n.burnerCountdownDays(days, hours);
    if (hours > 0) return l10n.burnerCountdownHours(hours, minutes);
    return l10n.burnerCountdownMinutes(minutes);
  }

  Future<void> _addBurner(BuildContext context) async {
    final l10n = SgLocalizations.of(context);
    final username = TextEditingController();
    var days = 7;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SgBottomSheet(
          title: l10n.burnerCreateTitle,
          onClose: () => Navigator.of(sheetContext).pop(),
          closeLabel: l10n.chatMenuClose,
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                SgTokens.space[3],
                0,
                SgTokens.space[3],
                MediaQuery.viewInsetsOf(sheetContext).bottom + SgTokens.space[3],
              ),
              child: Column(
                key: const ValueKey('sg-burner-create-sheet'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgTextField(
                    key: const ValueKey('sg-burner-username'),
                    controller: username,
                    hintText: l10n.burnerUsernameHint,
                    semanticLabel: l10n.burnerUsernameHint,
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.burnerDurationLabel,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    children: [
                      for (final option in <int>[1, 7, 30])
                        SgChip(
                          key: ValueKey('sg-burner-days-$option'),
                          label: l10n.burnerDays(option),
                          variant: SgChipVariant.filter,
                          selected: days == option,
                          onSelected: (_) => setSheetState(() => days = option),
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgPrimaryButton(
                    key: const ValueKey('sg-burner-create'),
                    label: l10n.burnerCreateAction,
                    icon: 'clock-countdown',
                    onPressed: () async {
                      final now = controller.clockMs();
                      await controller.createBurner(
                        username: username.text,
                        endAtMs: now + days * 86400000,
                      );
                      if (!sheetContext.mounted) return;
                      if (controller.errorCode == null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editPersona(BuildContext context, [SgPersona? persona]) async {
    final l10n = SgLocalizations.of(context);
    final name = TextEditingController(text: persona?.name ?? '');
    final bio = TextEditingController(text: persona?.bio ?? '');
    var ring = persona?.ringColor ?? sgOrgLabelColors.first;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SgBottomSheet(
          title: persona == null ? l10n.personaCreateTitle : l10n.personaEditTitle,
          onClose: () => Navigator.of(sheetContext).pop(),
          closeLabel: l10n.chatMenuClose,
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                SgTokens.space[3],
                0,
                SgTokens.space[3],
                MediaQuery.viewInsetsOf(sheetContext).bottom + SgTokens.space[3],
              ),
              child: Column(
                key: const ValueKey('sg-persona-editor'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgTextField(
                    key: const ValueKey('sg-persona-name'),
                    controller: name,
                    hintText: l10n.personaNameHint,
                    semanticLabel: l10n.personaNameHint,
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgTextField(
                    key: const ValueKey('sg-persona-bio'),
                    controller: bio,
                    hintText: l10n.personaBioHint,
                    semanticLabel: l10n.personaBioHint,
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.personaRingLabel,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      for (final color in sgOrgLabelColors)
                        SgPressable(
                          key: ValueKey('sg-persona-ring-$color'),
                          onTap: () => setSheetState(() => ring = color),
                          semanticLabel: sgLabelColorName(l10n, color),
                          semanticSelected: ring == color,
                          minWidth: SgTokens.target.min,
                          minHeight: SgTokens.target.min,
                          builder: (context, state) => Container(
                            width: SgTokens.target.min,
                            height: SgTokens.target.min,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                width: ring == color ? 3 : 1,
                                color: sgLabelColor(
                                  SgTheme.of(context),
                                  color,
                                ),
                              ),
                            ),
                            child: SgIcon(
                              'mask-happy',
                              size: SgTokens.space[5],
                              color: sgLabelColor(SgTheme.of(context), color),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgPrimaryButton(
                    key: const ValueKey('sg-persona-save'),
                    label: l10n.personaSave,
                    icon: 'mask-happy',
                    onPressed: () async {
                      await controller.savePersona(
                        id: persona?.id,
                        name: name.text,
                        bio: bio.text,
                        ringColor: ring,
                      );
                      if (!sheetContext.mounted) return;
                      if (controller.errorCode == null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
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
        final loading = status == SgOrganisationStatus.loading;
        return SgOrgScaffold(
          screenKey: const ValueKey('sg-personas-screen'),
          title: l10n.personasTitle,
          child: loading
              ? const SgOrgLoading()
              : status == SgOrganisationStatus.error ||
                    status == SgOrganisationStatus.offline ||
                    status == SgOrganisationStatus.permissionDenied
              ? SgOrgStateContent(
                  status: status,
                  onRetry: onRetry,
                  emptyTitle: l10n.personasEmptyTitle,
                  emptyBody: l10n.personasEmptyBody,
                  readyBuilder: (_) => const SizedBox.shrink(),
                )
              : ListView(
                  key: const ValueKey('sg-personas-list'),
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  children: [
                    if (controller.errorCode != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                        child: SgBanner(
                          key: const ValueKey('sg-personas-error-banner'),
                          variant: SgBannerVariant.warning,
                          message: controller.errorCode == 'username_taken'
                              ? l10n.burnerUsernameTaken
                              : l10n.burnerCreateError,
                        ),
                      ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        SgBidiText(
                          l10n.personasSection,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(color: theme.text),
                        ),
                        SgChip(
                          key: const ValueKey('sg-persona-add'),
                          label: l10n.personaCreateTitle,
                          icon: 'mask-happy',
                          variant: SgChipVariant.suggestion,
                          onPressed: () => unawaited(_editPersona(context)),
                        ),
                      ],
                    ),
                    if (controller.personas.isEmpty)
                      SgOrgInlineEmpty(
                        key: const ValueKey('sg-personas-empty'),
                        title: l10n.personasEmptyTitle,
                        message: l10n.personasEmptyBody,
                        icon: 'mask-happy',
                      ),
                    for (final persona in controller.personas)
                      _PersonaRow(
                        persona: persona,
                        assignedCount: controller.chatPersonas.values
                            .where((id) => id == persona.id)
                            .length,
                        onEdit: () => unawaited(_editPersona(context, persona)),
                        onDelete: () =>
                            unawaited(controller.deletePersona(persona.id)),
                      ),
                    SizedBox(height: SgTokens.space[3]),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        SgBidiText(
                          l10n.burnersSection,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(color: theme.text),
                        ),
                        SgChip(
                          key: const ValueKey('sg-burner-add'),
                          label: l10n.burnerCreateTitle,
                          icon: 'clock-countdown',
                          variant: SgChipVariant.suggestion,
                          onPressed: () => unawaited(_addBurner(context)),
                        ),
                      ],
                    ),
                    if (controller.burners.isEmpty)
                      SgOrgInlineEmpty(
                        key: const ValueKey('sg-burners-empty'),
                        title: l10n.burnersEmptyTitle,
                        message: l10n.burnersEmptyBody,
                        icon: 'clock-countdown',
                      ),
                    for (final burner in controller.burners)
                      _BurnerRow(
                        burner: burner,
                        countdown: burner.isActiveAt(controller.clockMs())
                            ? _countdown(
                                l10n,
                                burner.remainingMsAt(controller.clockMs()),
                              )
                            : null,
                        onExtend: () => unawaited(
                          controller.autoExtendBurner(burner.username),
                        ),
                        onRevoke: () => unawaited(
                          controller.revokeBurner(burner.username),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _PersonaRow extends StatelessWidget {
  const _PersonaRow({
    required this.persona,
    required this.assignedCount,
    required this.onEdit,
    required this.onDelete,
  });

  final SgPersona persona;
  final int assignedCount;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String get _initial {
    final runes = persona.name.trim().runes;
    return runes.isEmpty ? '?' : String.fromCharCode(runes.first);
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    final ring = sgLabelColor(theme, persona.ringColor);
    return Container(
      key: ValueKey('sg-persona-row-${persona.id}'),
      margin: EdgeInsets.only(top: SgTokens.space[1]),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Row(
        children: [
          Container(
            width: SgTokens.space[7],
            height: SgTokens.space[7],
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.s2,
              border: Border.all(color: ring, width: 3),
            ),
            child: SgBidiText(
              _initial,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: SgTokens.space[2]),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SgBidiText(
                  persona.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: theme.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (persona.bio.isNotEmpty)
                  SgBidiText(
                    persona.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.text2),
                  ),
                SgBidiText(
                  l10n.personaAssignedCount(assignedCount),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: theme.text2),
                ),
              ],
            ),
          ),
          SgPressable(
            key: ValueKey('sg-persona-edit-${persona.id}'),
            onTap: onEdit,
            semanticLabel: l10n.personaEditTitle,
            minWidth: SgTokens.target.min,
            minHeight: SgTokens.target.min,
            builder: (context, state) => SgIcon(
              'pencil-simple',
              size: SgTokens.space[5],
              color: theme.text2,
            ),
          ),
          SgPressable(
            key: ValueKey('sg-persona-delete-${persona.id}'),
            onTap: onDelete,
            semanticLabel: l10n.personaDelete,
            minWidth: SgTokens.target.min,
            minHeight: SgTokens.target.min,
            builder: (context, state) => SgIcon(
              'trash',
              size: SgTokens.space[5],
              color: theme.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _BurnerRow extends StatelessWidget {
  const _BurnerRow({
    required this.burner,
    required this.countdown,
    required this.onExtend,
    required this.onRevoke,
  });

  final SgBurnerName burner;
  final String? countdown;
  final VoidCallback onExtend;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    final active = countdown != null;
    return Container(
      key: ValueKey('sg-burner-row-${burner.username}'),
      margin: EdgeInsets.only(top: SgTokens.space[1]),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SgBidiText(
                '@${burner.username}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: theme.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (active)
                Container(
                  key: ValueKey('sg-burner-chip-${burner.username}'),
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[1],
                    vertical: SgTokens.space[0],
                  ),
                  decoration: BoxDecoration(
                    color: theme.s2,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['chip']!,
                    ),
                    border: Border.all(color: theme.accentFill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SgIcon(
                        'clock-countdown',
                        size: SgTokens.space[4],
                        color: theme.accentFill,
                      ),
                      SizedBox(width: SgTokens.space[0]),
                      Flexible(
                        child: SgBidiText(
                          countdown ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: theme.text),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SgBidiText(
                  burner.isRevoked
                      ? l10n.burnerRevoked
                      : l10n.burnerExpired,
                  key: ValueKey('sg-burner-state-${burner.username}'),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: theme.text2),
                ),
            ],
          ),
          if (burner.autoExtended)
            SgBidiText(
              l10n.burnerExtendedOnce,
              key: ValueKey('sg-burner-extended-${burner.username}'),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
          if (active)
            Wrap(
              spacing: SgTokens.space[1],
              runSpacing: SgTokens.space[1],
              children: [
                if (burner.canAutoExtend)
                  SgTonalButton(
                    key: ValueKey('sg-burner-extend-${burner.username}'),
                    label: l10n.burnerAutoExtend,
                    onPressed: onExtend,
                  ),
                SgTonalButton(
                  key: ValueKey('sg-burner-revoke-${burner.username}'),
                  label: l10n.burnerRevoke,
                  onPressed: onRevoke,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

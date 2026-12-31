// @summary Personas manager screen SCR-039 at /you/personas: persona create, edit, photo, colour ring, delete, and burner usernames with countdown chips, one-time extend and revoke.
// SG:SCR-039 — Personas manager screen at /you/personas.
// SG:PER-01 STA-06 — create and edit personas with name, bio, photo and colour ring.
// SG:PER-02 STA-05 — burner usernames with countdown chip, one-time extend, revoke and expiry archiving.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../platform/sg_identity_platform.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_identity.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_organisation_controller.dart';
import '../application/sg_organisation_providers.dart';
import 'chat_list_widgets.dart';
import 'organisation_widgets.dart';

class SgPersonasScreen extends ConsumerWidget {
  const SgPersonasScreen({super.key, this.controller, this.media});

  final SgPersonasController? controller;
  final SgIdentityPlatform? media;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (controller != null) {
      return _PersonasBody(controller: controller!, media: media);
    }
    final l10n = SgLocalizations.of(context);
    final async = ref.watch(sgPersonasControllerProvider);
    return async.when(
      loading: () => const _PersonasScaffold(child: _PersonasLoading()),
      error: (error, stack) => _PersonasScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-personas-error'),
          title: l10n.personasError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _PersonasScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-personas-permission'),
              title: l10n.personasPermission,
              icon: 'lock-key',
            ),
          );
        }
        return _PersonasBody(
          controller: controller,
          media: media ?? const MethodChannelSgIdentityPlatform(),
        );
      },
    );
  }
}

class _PersonasLoading extends StatelessWidget {
  const _PersonasLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-personas-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.card),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _PersonasScaffold extends StatelessWidget {
  const _PersonasScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-personas-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.personasTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _PersonasBody extends StatefulWidget {
  const _PersonasBody({required this.controller, this.media});

  final SgPersonasController controller;
  final SgIdentityPlatform? media;

  @override
  State<_PersonasBody> createState() => _PersonasBodyState();
}

class _PersonasBodyState extends State<_PersonasBody> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _bio = TextEditingController();
  final TextEditingController _burner = TextEditingController();
  String _ring = sgPersonaColorRings.first;
  Uint8List? _photo;
  bool _clearPhoto = false;
  bool _hasExistingPhoto = false;
  bool _editing = false;
  String? _editingId;
  bool _showNameError = false;
  int _ttl = sgBurnerTtlPresetsSeconds[sgBurnerTtlPresetsSeconds.length - 1];
  bool _burnerInvalid = false;

  SgPersonasController get _controller => widget.controller;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _burner.dispose();
    super.dispose();
  }

  void _resetEditor() {
    _name.clear();
    _bio.clear();
    _ring = sgPersonaColorRings.first;
    _photo = null;
    _clearPhoto = false;
    _hasExistingPhoto = false;
    _editingId = null;
    _editing = false;
    _showNameError = false;
  }

  void _startEdit(SgPersona persona) {
    _name.text = persona.name;
    _bio.text = persona.bio;
    _ring = persona.colorRing;
    _photo = null;
    _clearPhoto = false;
    _hasExistingPhoto = persona.photo != null;
    _editingId = persona.id;
    _editing = true;
    _showNameError = false;
  }

  Future<void> _pickPhoto() async {
    final platform = widget.media;
    if (platform == null) return;
    try {
      final bytes = await platform.pickPhoto();
      if (bytes != null && mounted) {
        setState(() {
          _photo = bytes;
          _clearPhoto = false;
        });
      }
    } on Object {
      // A cancelled or failed picker keeps the current photo.
    }
  }

  Future<void> _savePersona() async {
    if (!sgValidPersonaName(_name.text)) {
      setState(() => _showNameError = true);
      return;
    }
    final saved = await _controller.savePersona(
      id: _editingId,
      name: _name.text,
      bio: _bio.text,
      colorRing: _ring,
      photo: _photo,
      clearPhoto: _clearPhoto,
    );
    if (!mounted) return;
    if (saved == null) {
      setState(() => _showNameError = true);
      return;
    }
    setState(_resetEditor);
  }

  Future<void> _createBurner() async {
    final username = _burner.text.trim().toLowerCase();
    if (!sgValidBurnerUsername(username) || !sgValidBurnerTtl(_ttl)) {
      setState(() => _burnerInvalid = true);
      return;
    }
    setState(() => _burnerInvalid = false);
    final created = await _controller.createBurner(
      username: username,
      ttlSeconds: _ttl,
    );
    if (!mounted) return;
    if (created != null) {
      _burner.clear();
      setState(() {});
    }
  }

  Future<void> _confirmDeletePersona(SgPersona persona) async {
    final l10n = SgLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => SgDialog(
        title: l10n.personaDeleteTitle,
        message: l10n.personaDeleteBody,
        confirmLabel: l10n.personaDelete,
        cancelLabel: l10n.folderCancel,
        onCancel: () => Navigator.of(dialogContext).pop(),
        onConfirm: () {
          Navigator.of(dialogContext).pop();
          unawaited(_controller.deletePersona(persona.id));
        },
      ),
    );
  }

  String _ttlLabel(SgLocalizations l10n, int seconds) {
    if (seconds < 3600) return l10n.burnerTtlMinutes(seconds ~/ 60);
    if (seconds < 86400) return l10n.burnerTtlHours(seconds ~/ 3600);
    return l10n.burnerTtlDays(seconds ~/ 86400);
  }

  String _countdown(SgLocalizations l10n, SgBurnerUsername burner, int nowMs) {
    final parts = sgBurnerCountdown(burner.remainingMs(nowMs));
    return l10n.burnerCountdown(parts.days, parts.hours, parts.minutes);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final status = _controller.status;
        Widget child;
        if (status == SgOrgStatus.loading) {
          child = const _PersonasLoading();
        } else if (status == SgOrgStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-personas-error'),
            title: l10n.personasError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(_controller.refresh()),
          );
        } else if (status == SgOrgStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-personas-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(_controller.refresh()),
          );
        } else if (status == SgOrgStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-personas-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else {
          final nowMs = _controller.clockMs();
          final personas = _controller.personas;
          final burners = _controller.burners;
          final sectionStyle = Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: theme.text2);
          child = ListView(
            key: const ValueKey('sg-personas-list'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            children: [
              if (_controller.offlineBanner)
                Padding(
                  padding: EdgeInsets.only(bottom: SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-personas-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatsOffline,
                    actionLabel: l10n.chatsRetry,
                    onAction: () => unawaited(_controller.refresh()),
                  ),
                ),
              if (_controller.permissionBanner)
                Padding(
                  padding: EdgeInsets.only(bottom: SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-personas-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatsPermissionDenied,
                  ),
                ),
              SgBidiText(l10n.sta06Label, style: sectionStyle),
              SizedBox(height: SgTokens.space[1]),
              if (personas.isEmpty)
                SgBidiText(
                  l10n.personasEmpty,
                  key: const ValueKey('sg-personas-empty'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                )
              else
                for (final persona in personas)
                  Container(
                    key: ValueKey('sg-persona-card-${persona.id}'),
                    margin: EdgeInsets.only(bottom: SgTokens.space[1]),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(SgTokens.space[0] / 2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sgPersonaColor(theme, persona.colorRing),
                              width: 2,
                            ),
                          ),
                          child: SgAvatar(
                            name: persona.name,
                            size: SgTokens.component.avatarSizes[2],
                            image: persona.photo == null
                                ? null
                                : MemoryImage(persona.photo!),
                            semanticLabel: persona.name,
                          ),
                        ),
                        SizedBox(width: SgTokens.space[2]),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SgBidiText(
                                persona.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                direction: Directionality.of(context),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: theme.text,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              if (persona.bio.isNotEmpty)
                                SgBidiText(
                                  persona.bio,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  direction: Directionality.of(context),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: theme.text2),
                                ),
                            ],
                          ),
                        ),
                        SgIconButton(
                          key: ValueKey('sg-persona-edit-${persona.id}'),
                          icon: 'pencil-simple',
                          semanticLabel: l10n.personaEdit,
                          onPressed: () => setState(() => _startEdit(persona)),
                        ),
                        SgIconButton(
                          key: ValueKey('sg-persona-delete-${persona.id}'),
                          icon: 'trash',
                          semanticLabel: l10n.personaDelete,
                          onPressed: () =>
                              unawaited(_confirmDeletePersona(persona)),
                        ),
                      ],
                    ),
                  ),
              SizedBox(height: SgTokens.space[1]),
              SgTonalButton(
                key: const ValueKey('sg-persona-new'),
                label: l10n.personaCreate,
                icon: 'mask-happy',
                onPressed: () {
                  setState(_resetEditor);
                  setState(() => _editing = true);
                },
              ),
              if (_editing) ...[
                SizedBox(height: SgTokens.space[2]),
                Container(
                  key: const ValueKey('sg-persona-editor'),
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  decoration: BoxDecoration(
                    color: theme.s1,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['card']!,
                    ),
                    border: Border.all(color: theme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SgTextField(
                        key: const ValueKey('sg-persona-name'),
                        controller: _name,
                        hintText: l10n.personaNameHint,
                        semanticLabel: l10n.personaNameHint,
                        errorText: _showNameError ? l10n.personaNameError : null,
                        onChanged: (_) {
                          if (_showNameError) {
                            setState(() => _showNameError = false);
                          }
                        },
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      SgTextField(
                        key: const ValueKey('sg-persona-bio'),
                        controller: _bio,
                        hintText: l10n.personaBioHint,
                        semanticLabel: l10n.personaBioHint,
                      ),
                      SizedBox(height: SgTokens.space[2]),
                      SgBidiText(l10n.personaRingLabel, style: sectionStyle),
                      SizedBox(height: SgTokens.space[1]),
                      Wrap(
                        spacing: SgTokens.space[1],
                        children: [
                          for (final ring in sgPersonaColorRings)
                            Semantics(
                              label: sgColourName(l10n, ring),
                              button: true,
                              selected: _ring == ring,
                              child: SgPressable(
                                key: ValueKey('sg-persona-ring-$ring'),
                                minHeight: SgTokens.target.min,
                                minWidth: SgTokens.target.min,
                                semanticLabel: sgColourName(l10n, ring),
                                onTap: () => setState(() => _ring = ring),
                                builder: (context, state) => Center(
                                  child: Container(
                                    width: SgTokens.space[5],
                                    height: SgTokens.space[5],
                                    decoration: BoxDecoration(
                                      color: sgPersonaColor(theme, ring),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _ring == ring
                                            ? theme.text
                                            : theme.line,
                                        width: _ring == ring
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
                      Row(
                        children: [
                          Expanded(
                            child: SgGhostButton(
                              key: const ValueKey('sg-persona-photo'),
                              label: l10n.personaPhotoPick,
                              icon: 'image',
                              onPressed: () => unawaited(_pickPhoto()),
                            ),
                          ),
                          if (_photo != null ||
                              _clearPhoto ||
                              _hasExistingPhoto)
                            SgGhostButton(
                              key: const ValueKey('sg-persona-photo-remove'),
                              label: l10n.personaPhotoRemove,
                              onPressed: () => setState(() {
                                _photo = null;
                                _clearPhoto = true;
                              }),
                            ),
                        ],
                      ),
                      SizedBox(height: SgTokens.space[2]),
                      Row(
                        children: [
                          Expanded(
                            child: SgGhostButton(
                              key: const ValueKey('sg-persona-cancel'),
                              label: l10n.folderCancel,
                              onPressed: () => setState(_resetEditor),
                            ),
                          ),
                          SizedBox(width: SgTokens.space[2]),
                          Expanded(
                            child: SgPrimaryButton(
                              key: const ValueKey('sg-persona-save'),
                              label: l10n.personaSave,
                              onPressed: () => unawaited(_savePersona()),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: SgTokens.space[4]),
              SgBidiText(l10n.sta05Label, style: sectionStyle),
              SizedBox(height: SgTokens.space[1]),
              if (burners.isEmpty)
                SgBidiText(
                  l10n.burnersEmpty,
                  key: const ValueKey('sg-burners-empty'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                )
              else
                for (final burner in burners)
                  Builder(
                    builder: (context) {
                      final state = burner.stateAt(nowMs);
                      final active = state == SgBurnerState.active;
                      final countdown = active
                          ? _countdown(l10n, burner, nowMs)
                          : '';
                      return Container(
                    key: ValueKey('sg-burner-card-${burner.username}'),
                    margin: EdgeInsets.only(bottom: SgTokens.space[1]),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SgBidiText(
                          '@${burner.username}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          direction: Directionality.of(context),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: theme.text,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        SizedBox(height: SgTokens.space[0]),
                        if (active)
                          SgChip(
                            key: ValueKey(
                              'sg-burner-countdown-${burner.username}',
                            ),
                            label: countdown,
                            icon: 'hourglass',
                            variant: SgChipVariant.suggestion,
                            semanticLabel: l10n.burnerCountdownLabel(
                              countdown,
                            ),
                          )
                        else
                          SgBidiText(
                            state == SgBurnerState.revoked
                                ? l10n.burnerRevoked
                                : l10n.burnerExpired,
                            key: ValueKey(
                              'sg-burner-state-${burner.username}',
                            ),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: theme.text2),
                          ),
                        if (active) ...[
                          SizedBox(height: SgTokens.space[1]),
                          Row(
                            children: [
                              if (burner.canExtendAt(nowMs))
                                Expanded(
                                  child: SgGhostButton(
                                    key: ValueKey(
                                      'sg-burner-extend-${burner.username}',
                                    ),
                                    label: l10n.burnerExtend,
                                    icon: 'clock-counter-clockwise',
                                    onPressed: _controller.busy
                                        ? null
                                        : () => unawaited(
                                            _controller.extendBurner(
                                              burner.username,
                                            ),
                                          ),
                                  ),
                                ),
                              if (burner.canExtendAt(nowMs))
                                SizedBox(width: SgTokens.space[1]),
                              Expanded(
                                child: SgGhostButton(
                                  key: ValueKey(
                                    'sg-burner-revoke-${burner.username}',
                                  ),
                                  label: l10n.burnerRevoke,
                                  icon: 'trash',
                                  onPressed: _controller.busy
                                      ? null
                                      : () => unawaited(
                                          _controller.revokeBurner(
                                            burner.username,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                    },
                  ),
              SizedBox(height: SgTokens.space[2]),
              SgTextField(
                key: const ValueKey('sg-burner-username'),
                controller: _burner,
                hintText: l10n.burnerUsernameHint,
                semanticLabel: l10n.burnerUsernameHint,
                errorText: _burnerInvalid ? l10n.burnerUsernameError : null,
                onChanged: (_) {
                  if (_burnerInvalid) setState(() => _burnerInvalid = false);
                },
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final ttl in sgBurnerTtlPresetsSeconds)
                    SgChip(
                      key: ValueKey('sg-burner-ttl-$ttl'),
                      label: _ttlLabel(l10n, ttl),
                      variant: SgChipVariant.filter,
                      selected: _ttl == ttl,
                      onSelected: (_) => setState(() => _ttl = ttl),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-burner-create'),
                label: l10n.burnerCreate,
                icon: 'hourglass',
                onPressed: _controller.busy || _controller.api == null
                    ? null
                    : () => unawaited(_createBurner()),
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.burnerAutoExtendNote,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            ],
          );
        }
        return _PersonasScaffold(child: child);
      },
    );
  }
}

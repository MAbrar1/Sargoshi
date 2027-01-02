// @summary Space editor screen SCR-188 at /spaces/{id}: name, icon, accent colour, notification profile, per-Space lock, folders link, save and delete with loading, error, offline and permission states.
// SG:SCR-188 — Space editor screen at /spaces/{id}.
// SG:SPC-01 — edit Space name, icon, colour, notification profile and lock.
// SG:STE-32 — create, reorder, per-Space lock and notifications settings.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_spaces_controller.dart';
import 'chat_list_widgets.dart';
import 'spaces_widgets.dart';

class SgSpaceEditorScreen extends ConsumerWidget {
  const SgSpaceEditorScreen({
    super.key,
    required this.spaceId,
    this.controller,
  });

  final String spaceId;
  final SgSpacesController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _SpaceEditorBody(controller: controller!, spaceId: spaceId);
    }
    final async = ref.watch(sgSpacesControllerProvider);
    return async.when(
      loading: () => _SpaceEditorScaffold(
        title: l10n.spaceEditTitle,
        child: const _SpaceEditorLoading(),
      ),
      error: (error, stack) => _SpaceEditorScaffold(
        title: l10n.spaceEditTitle,
        child: SgChatStatePanel(
          key: const ValueKey('sg-space-editor-error'),
          title: l10n.spaceError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgSpacesControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _SpaceEditorScaffold(
            title: l10n.spaceEditTitle,
            child: SgChatStatePanel(
              key: const ValueKey('sg-space-editor-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _SpaceEditorBody(controller: controller, spaceId: spaceId);
      },
    );
  }
}

class _SpaceEditorLoading extends StatelessWidget {
  const _SpaceEditorLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-space-editor-loading'),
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

class _SpaceEditorScaffold extends StatelessWidget {
  const _SpaceEditorScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-space-editor'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(title),
      ),
      body: SafeArea(child: child),
    );
  }
}

/// Localized name of a Space icon choice. SG:SPC-01
String sgSpaceIconChoiceName(SgLocalizations l10n, String icon) =>
    switch (icon) {
      'star' => l10n.spaceIconStar,
      'users-three' => l10n.spaceIconUsers,
      'heartbeat' => l10n.spaceIconHealth,
      _ => l10n.spaceIconPerson,
    };

class _SpaceEditorBody extends StatefulWidget {
  const _SpaceEditorBody({required this.controller, required this.spaceId});

  final SgSpacesController controller;
  final String spaceId;

  @override
  State<_SpaceEditorBody> createState() => _SpaceEditorBodyState();
}

class _SpaceEditorBodyState extends State<_SpaceEditorBody> {
  late final TextEditingController _name;
  String _icon = sgSpaceIconIds.first;
  String _color = sgSpaceColorIds.first;
  SgSpaceNotifyProfile _notify = SgSpaceNotifyProfile.all;
  bool _locked = false;
  bool _builtin = false;
  String? _nameError;
  bool _notice = false;
  bool _offlineNotice = false;
  bool _permissionNotice = false;
  bool _saving = false;

  bool get _isNew => widget.spaceId == 'new';

  @override
  void initState() {
    super.initState();
    final existing = _isNew ? null : widget.controller.spaceById(widget.spaceId);
    _name = TextEditingController(text: existing?.name ?? '');
    if (existing != null) {
      _icon = existing.icon;
      _color = existing.color;
      _notify = existing.notifyProfile;
      _locked = existing.locked;
      _builtin = existing.builtin;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(SgLocalizations l10n) async {
    if (_saving) return;
    final trimmed = _name.text.trim();
    if (!_builtin && !sgValidSpaceName(trimmed)) {
      setState(() {
        _nameError = l10n.spaceNameError;
      });
      return;
    }
    setState(() {
      _saving = true;
      _notice = false;
      _offlineNotice = false;
      _permissionNotice = false;
      _nameError = null;
    });
    if (_isNew) {
      final created = await widget.controller.createSpace(
        name: trimmed,
        icon: _icon,
        color: _color,
        notifyProfile: _notify,
        locked: _locked,
      );
      if (!mounted) return;
      if (created == null) {
        _markFailed();
        return;
      }
      widget.controller.selectSpace(created.id);
      Navigator.of(context).pop(created.id);
      return;
    }
    final existing = widget.controller.spaceById(widget.spaceId);
    if (existing == null) {
      _markFailed();
      return;
    }
    final updated = existing.copyWith(
      name: _builtin ? existing.name : trimmed,
      icon: _icon,
      color: _color,
      notifyProfile: _notify,
      locked: _locked,
    );
    final ok = await widget.controller.saveSpace(updated);
    if (!mounted) return;
    if (!ok) {
      _markFailed();
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _markFailed() {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _notice = true;
      _offlineNotice = widget.controller.offlineBanner;
      _permissionNotice = widget.controller.permissionBanner;
    });
  }

  Future<void> _delete(SgLocalizations l10n) async {
    final existing = widget.controller.spaceById(widget.spaceId);
    if (existing == null || existing.builtin) return;
    final confirmed = await showSgDialog(
      context,
      title: l10n.spaceDeleteTitle,
      message: l10n.spaceDeleteBody,
      confirmLabel: l10n.spaceDelete,
      cancelLabel: l10n.spaceCancel,
    );
    if (!confirmed || !mounted) return;
    final deleted = await widget.controller.deleteSpace(existing.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop(true);
    } else {
      _markFailed();
    }
  }

  void _openFolders() {
    widget.controller.selectSpace(widget.spaceId);
    unawaited(Navigator.of(context).pushNamed('/chats/folders'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final sectionStyle = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: theme.text2);
    if (!_isNew && widget.controller.spaceById(widget.spaceId) == null) {
      return _SpaceEditorScaffold(
        title: l10n.spaceEditTitle,
        child: SgChatStatePanel(
          key: const ValueKey('sg-space-not-found'),
          title: l10n.spaceNotFoundTitle,
          body: l10n.spaceNotFoundBody,
          icon: 'squares-four',
        ),
      );
    }
    final title = _isNew ? l10n.spaceCreate : l10n.spaceEditTitle;
    return _SpaceEditorScaffold(
      title: title,
      child: ListView(
        key: const ValueKey('sg-space-editor-list'),
        padding: EdgeInsets.all(SgTokens.space[3]),
        children: [
          Row(
            children: [
              SgSpaceAvatar(icon: _icon, colorId: _color, size: 56),
              SizedBox(width: SgTokens.space[3]),
              Expanded(
                child: SgBidiText(
                  _isNew
                      ? (sgValidSpaceName(_name.text)
                            ? _name.text.trim()
                            : l10n.spaceCustom)
                      : sgSpaceName(
                          l10n,
                          widget.controller.spaceById(widget.spaceId)!,
                        ),
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: theme.text),
                  direction: Directionality.of(context),
                ),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
          SgTextField(
            key: const ValueKey('sg-space-name'),
            controller: _name,
            hintText: l10n.spaceNameLabel,
            semanticLabel: l10n.spaceNameLabel,
            errorText: _nameError,
            enabled: !_builtin,
            maxLength: sgSpaceNameMax,
            onChanged: (_) => setState(() {
              _nameError = null;
            }),
          ),
          if (_builtin)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[1]),
              child: SgBidiText(
                l10n.spaceBuiltinNameNote,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            ),
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(l10n.spaceIconLabel, style: sectionStyle),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              for (final icon in sgSpaceIconIds)
                SgChip(
                  key: ValueKey('sg-space-icon-$icon'),
                  label: sgSpaceIconChoiceName(l10n, icon),
                  icon: icon,
                  selected: _icon == icon,
                  onSelected: (_) => setState(() {
                    _icon = icon;
                  }),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(l10n.spaceColorLabel, style: sectionStyle),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              for (final color in sgSpaceColorIds)
                SgChip(
                  key: ValueKey('sg-space-color-$color'),
                  label: sgLabelColorName(l10n, color),
                  selected: _color == color,
                  onSelected: (_) => setState(() {
                    _color = color;
                  }),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
          SgBidiText(l10n.spaceNotifyLabel, style: sectionStyle),
          SizedBox(height: SgTokens.space[1]),
          SgSegmentedControl<SgSpaceNotifyProfile>(
            key: const ValueKey('sg-space-notify'),
            semanticLabel: l10n.spaceNotifyLabel,
            value: _notify,
            onChanged: (value) => setState(() {
              _notify = value;
            }),
            options: <SgSegment<SgSpaceNotifyProfile>>[
              for (final profile in SgSpaceNotifyProfile.values)
                SgSegment<SgSpaceNotifyProfile>(
                  value: profile,
                  label: sgSpaceNotifyName(l10n, profile),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            sgSpaceNotifyBody(l10n, _notify),
            key: const ValueKey('sg-space-notify-body'),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
            direction: Directionality.of(context),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgToggle(
            key: const ValueKey('sg-space-lock'),
            semanticLabel: l10n.spaceLockLabel,
            explanation: l10n.spaceLockBody,
            value: _locked,
            onChanged: (value) => setState(() {
              _locked = value;
            }),
          ),
          if (_notice) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                _offlineNotice
                    ? l10n.spaceOffline
                    : _permissionNotice
                    ? l10n.spacePermission
                    : l10n.spaceError,
                key: const ValueKey('sg-space-editor-notice'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.danger),
                direction: Directionality.of(context),
              ),
            ),
          ],
          SizedBox(height: SgTokens.space[3]),
          SgPrimaryButton(
            key: const ValueKey('sg-space-save'),
            label: l10n.spaceSave,
            icon: 'seal-check',
            loading: _saving,
            onPressed: () => unawaited(_save(l10n)),
          ),
          if (!_isNew) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const ValueKey('sg-space-folders'),
              label: l10n.spaceFoldersButton,
              icon: 'squares-four',
              onPressed: _openFolders,
            ),
          ],
          if (!_isNew && !_builtin) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const ValueKey('sg-space-delete'),
              label: l10n.spaceDelete,
              icon: 'trash',
              variant: SgTonalButtonVariant.danger,
              onPressed: () => unawaited(_delete(l10n)),
            ),
          ],
        ],
      ),
    );
  }
}
